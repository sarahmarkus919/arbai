
## 🚀 Overview

ArbAI provides a decentralized platform for resolving disputes related to AI system liability. The system enables plaintiffs to file disputes against AI systems or their operators, with qualified arbitrators voting on resolutions through a stake-based governance model.

## 🎯 Key Features

- **Decentralized Dispute Resolution**: File and resolve AI liability disputes without centralized authorities
- **Stake-Based Governance**: Arbitrators must stake STX tokens to participate in dispute resolution
- **Transparent Voting Process**: All votes and reasoning are recorded on-chain
- **AI System Reputation Tracking**: Maintains liability records and reputation scores for AI systems
- **Economic Incentives**: Winners receive disputed stakes, creating economic alignment
- **Structured Process**: Clear phases from filing to resolution with defined timeframes

## 📋 System Components

### Dispute Lifecycle

1. **Filing Phase**: Plaintiff files dispute with evidence and stakes STX
2. **Response Phase**: Defendant responds to move dispute to voting
3. **Voting Phase**: Qualified arbitrators vote with reasoning (24-hour window)
4. **Resolution Phase**: Dispute resolved based on majority vote, stakes transferred

### Core Functions

#### For Users
- `deposit-stake`: Add STX tokens for dispute filing or arbitrator registration
- `withdraw-stake`: Remove unused stake funds
- `file-dispute`: File a new AI liability dispute
- `respond-to-dispute`: Defendant response to initiate voting

#### For Arbitrators
- `register-arbitrator`: Register as an arbitrator with minimum 5 STX stake
- `deregister-arbitrator`: Leave arbitrator pool and reclaim stake
- `vote-on-dispute`: Cast vote on active disputes with reasoning

#### Administrative
- `resolve-dispute`: Finalize dispute resolution after voting period

## 🔧 Technical Specifications

### Minimum Requirements
- **Dispute Stake**: 1 STX minimum per dispute
- **Arbitrator Stake**: 5 STX minimum registration
- **Voting Period**: 144 blocks (~24 hours)

### Data Structures

#### Disputes
```clarity
{
    plaintiff: principal,
    defendant: principal,
    ai-system: (string-ascii 100),
    description: (string-ascii 500),
    evidence-hash: (string-ascii 64),
    stake-amount: uint,
    status: uint, // 0=Open, 1=Voting, 2=Resolved, 3=Appealed
    created-at: uint,
    voting-end: uint,
    votes-for: uint,
    votes-against: uint,
    resolution: (optional (string-ascii 200)),
    winner: (optional principal),
    resolved-at: (optional uint)
}
```

#### Arbitrators
```clarity
{
    stake: uint,
    reputation: uint,
    cases-handled: uint,
    active: bool,
    registered-at: uint
}
```

#### AI System Records
```clarity
{
    total-disputes: uint,
    resolved-against: uint,
    total-liability: uint,
    reputation-score: uint
}
```

## 💰 Economic Model

### Stake Mechanism
- Users deposit STX tokens into the contract
- Dispute filing requires minimum stake as "skin in the game"
- Arbitrators must maintain minimum stake to vote
- Winners receive disputed stakes as compensation

### Reputation System
- Arbitrators build reputation through case participation
- AI systems tracked for dispute frequency and outcomes
- Reputation scores calculated based on dispute resolution history

## 🛠️ Development Setup

### Prerequisites
- [Clarinet CLI](https://github.com/hirosystems/clarinet)
- Node.js and npm (for testing)

### Installation
```bash
# Clone the repository
git clone <repository-url>
cd arbai

# Install dependencies
npm install

# Check contract syntax
clarinet check

# Run tests
npm test
```

### Project Structure
```
arbai/
├── contracts/
│   └── ai-arbitration.clar     # Main arbitration contract
├── tests/
│   └── ai-arbitration.test.ts  # Contract tests
├── docs/                       # Documentation
├── settings/                   # Network configurations
├── Clarinet.toml              # Project configuration
├── package.json               # Node.js dependencies
└── README.md                  # This file
```

## 📊 Usage Examples

### Filing a Dispute
```clarity
;; Deposit stake first
(contract-call? .ai-arbitration deposit-stake u2000000) ;; 2 STX

;; File dispute
(contract-call? .ai-arbitration file-dispute
    'SP1DEFENDANT...
    "ChatGPT-4"
    "AI system provided incorrect financial advice causing $10k loss"
    "ipfs-hash-of-evidence-documents"
    u1000000) ;; 1 STX stake
```

### Registering as Arbitrator
```clarity
;; Deposit stake
(contract-call? .ai-arbitration deposit-stake u10000000) ;; 10 STX

;; Register as arbitrator
(contract-call? .ai-arbitration register-arbitrator u5000000) ;; 5 STX stake
```

### Voting on Disputes
```clarity
;; Vote in favor of plaintiff
(contract-call? .ai-arbitration vote-on-dispute
    u1 ;; dispute-id
    true ;; vote for plaintiff
    "Evidence clearly shows AI negligence")
```

## 🔍 Read-Only Functions

- `get-dispute`: Retrieve dispute details
- `get-arbitrator`: Get arbitrator information
- `get-user-stake`: Check user's stake balance
- `get-ai-system-record`: View AI system liability history
- `get-contract-stats`: Overall system statistics
- `is-authorized-arbitrator`: Check if user is active arbitrator

## 🚨 Security Considerations

- **Stake Slashing**: Future versions may implement stake slashing for malicious behavior
- **Sybil Resistance**: Stake requirements provide basic Sybil resistance
- **Evidence Integrity**: Evidence hashes ensure tamper-evident documentation
- **Time-locked Voting**: Prevents last-minute vote manipulation

## 🔮 Future Enhancements

- **Appeal System**: Multi-tier dispute resolution
- **Reputation Staking**: Variable stake requirements based on arbitrator reputation
- **Automated Evidence**: Integration with AI audit tools
- **Insurance Integration**: Connect with DeFi insurance protocols
- **Cross-Chain Support**: Expand to other blockchains

## 📜 Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 100 | ERR_NOT_AUTHORIZED | User not authorized for action |
| 101 | ERR_INVALID_DISPUTE | Invalid dispute parameters |
| 102 | ERR_DISPUTE_NOT_FOUND | Dispute ID does not exist |
| 103 | ERR_DISPUTE_ALREADY_RESOLVED | Dispute already resolved |
| 104 | ERR_INSUFFICIENT_STAKE | Below minimum stake requirement |
| 105 | ERR_INVALID_VOTE | Invalid voting parameters |
| 106 | ERR_VOTING_ENDED | Voting period has ended |
| 107 | ERR_VOTING_NOT_ENDED | Voting period still active |
| 108 | ERR_ALREADY_VOTED | Arbitrator already voted |
| 109 | ERR_NOT_ARBITRATOR | User not registered arbitrator |
| 110 | ERR_INSUFFICIENT_FUNDS | Insufficient balance |
| 111 | ERR_INVALID_AMOUNT | Invalid amount specified |

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Make changes and add tests
4. Ensure `clarinet check` passes
5. Submit a pull request

## 📄 License

This project is licensed under the MIT License - see the LICENSE file for details.

## 🆘 Support

For support and questions:
- Open an issue on GitHub
- Join our Discord community
- Check the documentation in the `/docs` folder

---

**Disclaimer**: This is experimental software. Use at your own risk. Always audit smart contracts before deploying with significant funds.