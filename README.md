
## 🏘️ Overview

BlockDAO empowers local communities to:
- **Propose** community improvement projects
- **Vote** democratically on funding proposals
- **Manage** community treasury transparently
- **Execute** approved projects with automatic fund distribution
- **Build** reputation through active participation

## 🚀 Features

### Core Functionality
- **Member Management**: Join the DAO, contribute funds, track reputation
- **Proposal System**: Create funding proposals with detailed descriptions
- **Democratic Voting**: Weighted voting based on contributions and reputation
- **Treasury Management**: Secure fund storage and automatic distribution
- **Reputation System**: Build credibility through participation and contributions

### Smart Contract Features
- **Quorum Requirements**: 30% member participation needed for valid votes
- **Approval Threshold**: 51% approval needed to pass proposals
- **Voting Power**: Based on base membership + contributions + reputation
- **Time-bound Voting**: 144-block voting periods (~24 hours)
- **Emergency Controls**: Admin pause/unpause functionality

## 📋 Contract Specifications

### Constants
- **Voting Period**: 144 blocks (~1 day)
- **Min Proposal**: 1 STX
- **Max Proposal**: 100,000 STX
- **Quorum**: 30% of members
- **Approval**: 51% threshold

### Data Structures

#### Proposals
```clarity
{
  title: string-ascii 100,
  description: string-ascii 500,
  proposer: principal,
  amount: uint,
  recipient: principal,
  start-block: uint,
  end-block: uint,
  yes-votes: uint,
  no-votes: uint,
  executed: bool,
  approved: bool
}
```

#### Members
```clarity
{
  joined-at: uint,
  reputation-score: uint,
  proposals-created: uint,
  votes-cast: uint,
  active: bool
}
```

#### Member Contributions
```clarity
{
  total-contributed: uint,
  available-balance: uint
}
```

## 🔧 Usage

### For Community Members

#### Join the DAO
```clarity
(contract-call? .neighborhood-dao join-dao)
```

#### Contribute to Treasury
```clarity
(contract-call? .neighborhood-dao contribute u5000000) ;; 5 STX
```

#### Create a Proposal
```clarity
(contract-call? .neighborhood-dao create-proposal 
  "Community Garden"
  "Fund seeds and tools for neighborhood garden project"
  u10000000  ;; 10 STX
  'SP1ABC123...recipient-address)
```

#### Vote on Proposals
```clarity
(contract-call? .neighborhood-dao vote-on-proposal u1 true) ;; Vote YES on proposal #1
```

#### Execute Approved Proposals
```clarity
(contract-call? .neighborhood-dao execute-proposal u1)
```

### Read-Only Functions

#### Check DAO Statistics
```clarity
(contract-call? .neighborhood-dao get-dao-stats)
```

#### Get Proposal Information
```clarity
(contract-call? .neighborhood-dao get-proposal-info u1)
```

#### Check Member Status
```clarity
(contract-call? .neighborhood-dao get-member-info 'SP1ABC123...)
```

#### Get Voting Power
```clarity
(contract-call? .neighborhood-dao get-voting-power 'SP1ABC123...)
```

## 🗳️ Voting System

### Voting Power Calculation
Your voting power is calculated as:
- **Base Vote**: 1 vote for being a member
- **Contribution Votes**: 1 vote per 10 STX contributed
- **Reputation Votes**: reputation-score ÷ 100

### Example
- Member with 100 reputation + 50 STX contributed = 1 + 5 + 1 = 7 votes

## 💰 Treasury Management

- All member contributions go to the shared treasury
- Funds can only be released through approved proposals
- Automatic execution transfers funds to proposal recipients
- Emergency pause functionality for security

## 🏗️ Development

### Prerequisites
- Clarinet CLI
- Node.js (for testing)

### Setup
```bash
# Clone or navigate to project
cd BlockDAO

# Check contract syntax
clarinet check

# Run tests
npm install
npm test
```

### Project Structure
```
BlockDAO/
├── contracts/
│   └── neighborhood-dao.clar     # Main DAO contract
├── tests/
│   └── neighborhood-dao.test.ts  # Contract tests
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── docs/                         # Project documentation
├── Clarinet.toml                 # Project configuration
├── package.json                  # Node.js dependencies
└── README.md                     # This file
```

## 🔐 Security Features

- **Access Control**: Member-only proposal creation and voting
- **Time Locks**: Voting periods prevent rushed decisions
- **Quorum Requirements**: Ensure community participation
- **Emergency Pause**: Admin can halt operations if needed
- **Validation**: Input validation on all parameters

## 🌟 Use Cases

### Community Projects
- **Infrastructure**: Street lighting, benches, signage
- **Green Spaces**: Community gardens, tree planting, park improvements
- **Events**: Block parties, festivals, educational workshops
- **Safety**: Security cameras, neighborhood watch equipment
- **Technology**: WiFi hotspots, community bulletin boards

### Governance Examples
1. **Proposal**: Install new playground equipment ($5,000)
2. **Discussion**: Community reviews proposal details
3. **Voting**: Members vote over 24-hour period
4. **Execution**: If approved, funds automatically sent to vendor
5. **Impact**: Community enjoys new playground

## 📊 Error Codes

- `u1000`: Not authorized
- `u1001`: Proposal not found
- `u1002`: Voting period ended
- `u1003`: Voting period still active
- `u1004`: Already voted
- `u1005`: Insufficient funds
- `u1006`: Proposal not approved
- `u1007`: Funding already released
- `u1008`: Invalid amount
- `u1009`: Member not found
- `u1010`: Already a member
- `u1011`: Invalid voting period

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Test your changes with `clarinet check`
4. Submit a pull request

## 📄 License

This project is open source and available under the MIT License.

## 🌐 Community

Join our community of local blockchain enthusiasts building better neighborhoods through decentralized governance and transparent funding.

---

**BlockDAO**: *Empowering neighborhoods, one block at a time* 🏘️⛓️