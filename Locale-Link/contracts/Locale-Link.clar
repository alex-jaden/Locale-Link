;; Locale Link - Cultural Exchange with Native Speaker Matching
;; Built on Stacks blockchain using Clarity

;; Contract constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-USER-NOT-FOUND (err u101))
(define-constant ERR-INVALID-RATING (err u102))
(define-constant ERR-SESSION-NOT-FOUND (err u103))
(define-constant ERR-ALREADY-RATED (err u104))
(define-constant ERR-CANNOT-RATE-SELF (err u105))
(define-constant ERR-INSUFFICIENT-REPUTATION (err u106))

;; Data structures
(define-map users
  { user-id: principal }
  {
    native-language: (string-ascii 50),
    learning-languages: (list 5 (string-ascii 50)),
    reputation-score: uint,
    total-sessions: uint,
    total-ratings: uint,
    rating-sum: uint,
    is-verified: bool,
    join-date: uint
  }
)

(define-map exchange-sessions
  { session-id: uint }
  {
    teacher: principal,
    learner: principal,
    language: (string-ascii 50),
    duration: uint,
    status: (string-ascii 20),
    created-at: uint,
    completed-at: (optional uint),
    teacher-rated: bool,
    learner-rated: bool
  }
)

(define-map session-ratings
  { session-id: uint, rater: principal }
  {
    rating: uint,
    feedback: (string-ascii 500),
    rated-at: uint
  }
)

;; Data variables
(define-data-var session-counter uint u0)
(define-data-var platform-fee uint u50) ;; 0.5% fee in basis points

;; Read-only functions

;; Get user profile
(define-read-only (get-user (user-id principal))
  (map-get? users { user-id: user-id })
)

;; Get user reputation score
(define-read-only (get-reputation (user-id principal))
  (match (map-get? users { user-id: user-id })
    user-data (ok (get reputation-score user-data))
    ERR-USER-NOT-FOUND
  )
)

;; Get session details
(define-read-only (get-session (session-id uint))
  (map-get? exchange-sessions { session-id: session-id })
)

;; Get session rating
(define-read-only (get-session-rating (session-id uint) (rater principal))
  (map-get? session-ratings { session-id: session-id, rater: rater })
)

;; Calculate average rating for a user
(define-read-only (get-average-rating (user-id principal))
  (match (map-get? users { user-id: user-id })
    user-data 
    (if (> (get total-ratings user-data) u0)
      (ok (/ (get rating-sum user-data) (get total-ratings user-data)))
      (ok u0)
    )
    ERR-USER-NOT-FOUND
  )
)

;; Check if user is eligible for advanced features (reputation > 80)
(define-read-only (is-premium-user (user-id principal))
  (match (map-get? users { user-id: user-id })
    user-data (ok (>= (get reputation-score user-data) u80))
    ERR-USER-NOT-FOUND
  )
)

;; Public functions

;; Register a new user
(define-public (register-user (native-lang (string-ascii 50)) (learning-langs (list 5 (string-ascii 50))))
  (let ((user-id tx-sender))
    (if (is-none (map-get? users { user-id: user-id }))
      (begin
        (map-set users 
          { user-id: user-id }
          {
            native-language: native-lang,
            learning-languages: learning-langs,
            reputation-score: u50, ;; Starting reputation
            total-sessions: u0,
            total-ratings: u0,
            rating-sum: u0,
            is-verified: false,
            join-date: stacks-block-height
          }
        )
        (ok "User registered successfully")
      )
      (ok "User already exists")
    )
  )
)

;; Update user profile
(define-public (update-profile (learning-langs (list 5 (string-ascii 50))))
  (let ((user-id tx-sender))
    (match (map-get? users { user-id: user-id })
      user-data
      (begin
        (map-set users 
          { user-id: user-id }
          (merge user-data { learning-languages: learning-langs })
        )
        (ok "Profile updated successfully")
      )
      ERR-USER-NOT-FOUND
    )
  )
)

;; Create an exchange session
(define-public (create-session (learner principal) (language (string-ascii 50)) (duration uint))
  (let 
    (
      (teacher tx-sender)
      (session-id (+ (var-get session-counter) u1))
    )
    ;; Check if both users exist
    (asserts! (is-some (map-get? users { user-id: teacher })) ERR-USER-NOT-FOUND)
    (asserts! (is-some (map-get? users { user-id: learner })) ERR-USER-NOT-FOUND)
    
    ;; Create the session
    (map-set exchange-sessions
      { session-id: session-id }
      {
        teacher: teacher,
        learner: learner,
        language: language,
        duration: duration,
        status: "pending",
        created-at: stacks-block-height,
        completed-at: none,
        teacher-rated: false,
        learner-rated: false
      }
    )
    
    ;; Increment session counter
    (var-set session-counter session-id)
    
    (ok session-id)
  )
)

;; Complete a session (can be called by either participant)
(define-public (complete-session (session-id uint))
  (match (map-get? exchange-sessions { session-id: session-id })
    session-data
    (if (or (is-eq tx-sender (get teacher session-data))
            (is-eq tx-sender (get learner session-data)))
      (begin
        (map-set exchange-sessions
          { session-id: session-id }
          (merge session-data 
            { 
              status: "completed",
              completed-at: (some stacks-block-height)
            }
          )
        )
        
        ;; Update session counts for both participants
        (update-session-count (get teacher session-data))
        (update-session-count (get learner session-data))
        
        (ok "Session completed successfully")
      )
      ERR-NOT-AUTHORIZED
    )
    ERR-SESSION-NOT-FOUND
  )
)

;; Rate a session participant
(define-public (rate-session (session-id uint) (rated-user principal) (rating uint) (feedback (string-ascii 500)))
  (let ((rater tx-sender))
    ;; Validate rating (1-5 scale)
    (asserts! (and (>= rating u1) (<= rating u5)) ERR-INVALID-RATING)
    
    ;; Check if session exists and is completed
    (match (map-get? exchange-sessions { session-id: session-id })
      session-data
      (begin
        ;; Ensure session is completed
        (asserts! (is-eq (get status session-data) "completed") ERR-SESSION-NOT-FOUND)
        
        ;; Ensure rater is a participant
        (asserts! (or (is-eq rater (get teacher session-data))
                     (is-eq rater (get learner session-data))) ERR-NOT-AUTHORIZED)
        
        ;; Ensure not rating themselves
        (asserts! (not (is-eq rater rated-user)) ERR-CANNOT-RATE-SELF)
        
        ;; Ensure the rated user is the other participant
        (asserts! (or (and (is-eq rater (get teacher session-data)) (is-eq rated-user (get learner session-data)))
                     (and (is-eq rater (get learner session-data)) (is-eq rated-user (get teacher session-data))))
                 ERR-NOT-AUTHORIZED)
        
        ;; Check if already rated
        (asserts! (is-none (map-get? session-ratings { session-id: session-id, rater: rater })) ERR-ALREADY-RATED)
        
        ;; Add the rating
        (map-set session-ratings
          { session-id: session-id, rater: rater }
          {
            rating: rating,
            feedback: feedback,
            rated-at: stacks-block-height
          }
        )
        
        ;; Update session rating status
        (if (is-eq rater (get teacher session-data))
          (map-set exchange-sessions { session-id: session-id }
            (merge session-data { teacher-rated: true }))
          (map-set exchange-sessions { session-id: session-id }
            (merge session-data { learner-rated: true }))
        )
        
        ;; Update rated user's reputation
        (update-user-rating rated-user rating)
        
        (ok "Rating submitted successfully")
      )
      ERR-SESSION-NOT-FOUND
    )
  )
)

;; Verify user (admin function)
(define-public (verify-user (user-id principal))
  (if (is-eq tx-sender CONTRACT-OWNER)
    (match (map-get? users { user-id: user-id })
      user-data
      (begin
        (map-set users 
          { user-id: user-id }
          (merge user-data { is-verified: true })
        )
        ;; Boost reputation for verified users
        (update-reputation user-id u10)
        (ok "User verified successfully")
      )
      ERR-USER-NOT-FOUND
    )
    ERR-NOT-AUTHORIZED
  )
)

;; Private helper functions

;; Update session count for a user
(define-private (update-session-count (user-id principal))
  (match (map-get? users { user-id: user-id })
    user-data
    (map-set users 
      { user-id: user-id }
      (merge user-data { total-sessions: (+ (get total-sessions user-data) u1) })
    )
    false
  )
)

;; Update user rating and reputation
(define-private (update-user-rating (user-id principal) (rating uint))
  (match (map-get? users { user-id: user-id })
    user-data
    (let 
      (
        (new-total-ratings (+ (get total-ratings user-data) u1))
        (new-rating-sum (+ (get rating-sum user-data) rating))
        (new-avg-rating (/ new-rating-sum new-total-ratings))
        (reputation-adjustment (calculate-reputation-change new-avg-rating (get total-sessions user-data)))
      )
      (map-set users 
        { user-id: user-id }
        (merge user-data 
          {
            total-ratings: new-total-ratings,
            rating-sum: new-rating-sum,
            reputation-score: (if (> (+ (get reputation-score user-data) reputation-adjustment) u100) 
                             u100 
                             (+ (get reputation-score user-data) reputation-adjustment))
          }
        )
      )
    )
    false
  )
)

;; Calculate reputation change based on rating and experience
(define-private (calculate-reputation-change (avg-rating uint) (total-sessions uint))
  (let ((base-change (if (>= avg-rating u4) u2 (if (>= avg-rating u3) u1 u0))))
    ;; Experience bonus: more sessions = more stable reputation changes
    (if (> total-sessions u10)
      base-change
      (+ base-change u1)
    )
  )
)

;; Update reputation directly (for special events)
(define-private (update-reputation (user-id principal) (points uint))
  (match (map-get? users { user-id: user-id })
    user-data
    (map-set users 
      { user-id: user-id }
      (merge user-data 
        { reputation-score: (if (> (+ (get reputation-score user-data) points) u100) 
                               u100 
                               (+ (get reputation-score user-data) points)) }
      )
    )
    false
  )
)