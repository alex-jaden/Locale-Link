# Locale Link - Cultural Exchange Smart Contract

A decentralized platform for cultural exchange and native speaker matching built on the Stacks blockchain using Clarity smart contracts.

## Overview

Locale Link connects language learners with native speakers for cultural exchange sessions. The platform features an on-chain reputation system that builds trust and incentivizes quality interactions between participants.

## Features

### 🌍 User Management
- **Multi-language Profiles**: Users register with their native language and up to 5 learning languages
- **Verification System**: Admin verification for trusted users with reputation bonuses
- **Profile Updates**: Flexible profile management for learning preferences

### 🤝 Exchange Sessions
- **Session Creation**: Teachers can create exchange sessions for specific languages
- **Duration Tracking**: Sessions include duration and status management
- **Completion System**: Both participants can mark sessions as completed

### ⭐ Reputation System
- **5-Star Rating**: Rate session participants on a 1-5 scale
- **On-Chain Scores**: Reputation scores stored permanently on blockchain (0-100 points)
- **Experience Weighting**: More experienced users have more stable reputation changes
- **Premium Status**: Users with 80+ reputation unlock advanced features

## Smart Contract Functions

### Public Functions

#### User Registration & Management

```clarity
(register-user (native-lang (string-ascii 50)) (learning-langs (list 5 (string-ascii 50))))
```
Register a new user with native and learning languages. Starting reputation: 50 points.

```clarity
(update-profile (learning-langs (list 5 (string-ascii 50))))
```
Update learning language preferences.

```clarity
(verify-user (user-id principal))
```
*Admin only* - Verify a user and boost their reputation by 10 points.

#### Session Management

```clarity
(create-session (learner principal) (language (string-ascii 50)) (duration uint))
```
Create a new exchange session between teacher (caller) and learner.

```clarity
(complete-session (session-id uint))
```
Mark a session as completed (callable by either participant).

```clarity
(rate-session (session-id uint) (rated-user principal) (rating uint) (feedback (string-ascii 500)))
```
Rate a session participant (1-5 stars) with optional feedback.

### Read-Only Functions

#### User Information

```clarity
(get-user (user-id principal))
```
Retrieve complete user profile information.

```clarity
(get-reputation (user-id principal))
```
Get user's current reputation score.

```clarity
(get-average-rating (user-id principal))
```
Calculate user's average rating from all sessions.

```clarity
(is-premium-user (user-id principal))
```
Check if user has premium status (reputation ≥ 80).

#### Session Information

```clarity
(get-session (session-id uint))
```
Retrieve session details and status.

```clarity
(get-session-rating (session-id uint) (rater principal))
```
Get specific rating for a session.

## Data Structures

### User Profile
```clarity
{
  native-language: (string-ascii 50),
  learning-languages: (list 5 (string-ascii 50)),
  reputation-score: uint,           ;; 0-100 scale
  total-sessions: uint,
  total-ratings: uint,
  rating-sum: uint,
  is-verified: bool,
  join-date: uint
}
```

### Exchange Session
```clarity
{
  teacher: principal,
  learner: principal,
  language: (string-ascii 50),
  duration: uint,
  status: (string-ascii 20),        ;; "pending" or "completed"
  created-at: uint,
  completed-at: (optional uint),
  teacher-rated: bool,
  learner-rated: bool
}
```

### Session Rating
```clarity
{
  rating: uint,                     ;; 1-5 scale
  feedback: (string-ascii 500),
  rated-at: uint
}
```

## Reputation Algorithm

The reputation system encourages quality interactions and builds trust:

### Starting Reputation
- New users: **50 points**
- Verified users: **+10 bonus points**

### Rating Impact
- **5 stars**: +2 reputation points
- **4 stars**: +2 reputation points  
- **3 stars**: +1 reputation point
- **1-2 stars**: No reputation gain

### Experience Factor
- **New users** (≤10 sessions): +1 bonus point for engagement
- **Experienced users** (>10 sessions): Standard reputation changes

### Caps
- **Maximum reputation**: 100 points
- **Premium threshold**: 80+ points

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 100 | ERR-NOT-AUTHORIZED | Unauthorized action |
| 101 | ERR-USER-NOT-FOUND | User does not exist |
| 102 | ERR-INVALID-RATING | Rating must be 1-5 |
| 103 | ERR-SESSION-NOT-FOUND | Session does not exist |
| 104 | ERR-ALREADY-RATED | User already rated this session |
| 105 | ERR-CANNOT-RATE-SELF | Cannot rate yourself |
| 106 | ERR-INSUFFICIENT-REPUTATION | Not enough reputation |

## Security Features

### Access Control
- Only session participants can complete sessions
- Only session participants can rate each other
- Admin-only verification function
- Self-rating prevention

### Rating Integrity
- One rating per user per session
- Ratings only allowed after session completion
- Cross-validation of session participants

### Reputation Protection
- Experience-weighted changes prevent gaming
- Maximum reputation caps prevent inflation
- Verification required for trust indicators

## Deployment

### Prerequisites
- [Clarinet](https://docs.hiro.so/stacks/clarinet) installed
- Stacks wallet for deployment
- STX tokens for transaction fees

### Local Testing
```bash
# Check contract syntax
clarinet check

# Run tests
clarinet test

# Deploy to local testnet
clarinet integrate
```

### Mainnet Deployment
```bash
# Deploy to mainnet (requires wallet setup)
clarinet deploy --network mainnet
```

## Usage Examples

### Basic User Flow

1. **Register as a user**:
```clarity
(contract-call? .locale-link register-user "English" (list "Spanish" "French"))
```

2. **Create a teaching session**:
```clarity
(contract-call? .locale-link create-session 'SP1234... "English" u60)
```

3. **Complete the session**:
```clarity
(contract-call? .locale-link complete-session u1)
```

4. **Rate your partner**:
```clarity
(contract-call? .locale-link rate-session u1 'SP1234... u5 "Great conversation!")
```

### Querying Information

```clarity
;; Check reputation
(contract-call? .locale-link get-reputation 'SP1234...)

;; View session details
(contract-call? .locale-link get-session u1)

;; Check premium status
(contract-call? .locale-link is-premium-user 'SP1234...)
```

## Future Enhancements

### Planned Features
- **Dispute Resolution**: Mechanism for handling rating disputes
- **Session Scheduling**: Time-based session booking system  
- **Skill Certifications**: On-chain language proficiency certificates
- **Reward Tokens**: Native token rewards for active participants
- **Group Sessions**: Multi-participant cultural exchange sessions

### Integration Opportunities
- **DeFi Integration**: Stake tokens for premium features
- **NFT Badges**: Achievement NFTs for milestones
- **Cross-Chain**: Bridge to other blockchain networks

## Contributing

We welcome contributions! Please see our contributing guidelines for:
- Bug reports and feature requests
- Code contributions and testing
- Documentation improvements
- Community feedback

## License

This smart contract is open source and available under the MIT License.
