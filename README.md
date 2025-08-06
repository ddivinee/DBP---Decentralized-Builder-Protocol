# DBP - Decentralized Builder Protocol

A revolutionary blockchain protocol built on Stacks that enables decentralized recognition and reward distribution for open-source contributors and builders in the ecosystem.

## 🌟 Overview

The Decentralized Builder Protocol (DBP) creates a transparent, community-driven system for recognizing valuable contributions to open-source projects. By leveraging blockchain technology, DBP ensures fair, immutable, and decentralized reward distribution while building a reputation system for contributors.

## ✨ Key Features

### 🎯 **Decentralized Reward System**
- Create and manage reward rounds with customizable allocations
- Transparent distribution mechanisms with built-in validation
- Automatic fee processing and contributor statistics tracking

### 👥 **Community Validation**
- Multi-validator approval system for contribution verification
- Reputation-based contributor profiles
- Batch processing capabilities for efficiency

### 💰 **Fair Economics**
- Configurable protocol fees (default: 2.5%)
- Minimum reward thresholds to prevent spam
- Emergency treasury management for protocol security

### 📊 **Contributor Profiles**
- Lifetime earnings tracking
- Reputation scoring system
- Historical contribution records
- Participation metrics across rounds

## 🏗️ Architecture

### Core Components

1. **Reward Rounds**: Time-bounded periods for contribution submissions and distributions
2. **Contributor System**: Profiles and reward management for builders
3. **Validation Framework**: Multi-signature approval process for contributions
4. **Treasury Management**: Secure fund handling with emergency controls

### Smart Contract Structure

```
DBP Contract
├── Reward Rounds Management
│   ├── Round Creation & Lifecycle
│   ├── Submission Handling
│   └── Distribution Management
├── Contributor System
│   ├── Profile Management
│   ├── Reputation Tracking
│   └── Reward Claims
├── Validation Framework
│   ├── Validator Authorization
│   ├── Batch Processing
│   └── Approval/Rejection Logic
└── Treasury & Admin
    ├── Fund Management
    ├── Fee Configuration
    └── Emergency Controls
```

## 🚀 Getting Started

### Prerequisites

- Stacks blockchain development environment
- Clarinet CLI tool for testing
- Understanding of Clarity smart contracts

### Installation

1. Clone the repository:
```bash
git clone https://github.com/ddivinee/DBP---Decentralized-Builder-Protocol.git
cd dbp-protocol
```

2. Install dependencies:
```bash
clarinet install
```

3. Run tests:
```bash
clarinet test
```

4. Deploy to testnet:
```bash
clarinet deploy --testnet
```

## 📋 Usage Guide

### For Protocol Administrators

#### 1. Initialize a New Reward Round
```clarity
(contract-call? .dbp-protocol initialize-reward-round 
  "Q3 2024 Open Source Contributions" 
  u10000000000  ;; 10,000 STX allocation
  u4320         ;; 30 days duration
  u1440)        ;; 10 days for submissions
```

#### 2. Authorize Validators
```clarity
(contract-call? .dbp-protocol authorize-validator 
  u1 
  'SP1234...VALIDATOR)
```

#### 3. Activate Reward Distribution
```clarity
(contract-call? .dbp-protocol activate-reward-distribution u1)
```

### For Contributors

#### 1. Submit a Contribution Proposal
```clarity
(contract-call? .dbp-protocol submit-contribution-proposal
  u1                          ;; Round ID
  u1000000                    ;; 1 STX reward request
  "DeFi Protocol Development" ;; Category
  "Built a new AMM feature with 95% test coverage and comprehensive documentation")
```

#### 2. Claim Your Reward
```clarity
(contract-call? .dbp-protocol claim-reward u1)
```

### For Validators

#### 1. Validate a Contribution
```clarity
(contract-call? .dbp-protocol validate-contribution
  u1                    ;; Round ID
  'SP5678...CONTRIBUTOR ;; Contributor address
  "Excellent work with solid documentation and testing")
```

#### 2. Batch Validate Multiple Contributions
```clarity
(contract-call? .dbp-protocol batch-validate-contributions
  u1
  (list 
    {contributor: 'SP1234...', comments: "Great work!"}
    {contributor: 'SP5678...', comments: "Solid contribution"}))
```

## 🔧 Configuration

### Protocol Parameters

| Parameter | Default Value | Description |
|-----------|---------------|-------------|
| Protocol Fee Rate | 2.5% | Fee taken from each reward distribution |
| Minimum Reward | 0.05 STX | Smallest reward amount allowed |
| Maximum Reward | 75 STX | Largest single reward allowed |
| Maximum Fee Rate | 5% | Upper limit for protocol fees |

### Round States

- **open**: Accepting contribution submissions
- **distributing**: Rewards can be claimed by validated contributors
- **completed**: Round is finalized, no more actions allowed

### Contribution States

- **submitted**: Awaiting validator review
- **validated**: Approved by validator, ready for claiming
- **distributed**: Reward has been claimed
- **rejected**: Contribution rejected by validator

## 📊 Data Models

### Reward Round
```clarity
{
  round-title: (string-ascii 80),
  total-allocation: uint,
  amount-awarded: uint,
  round-start-height: uint,
  round-end-height: uint,
  round-status: (string-ascii 20),
  submission-deadline: uint
}
```

### Contributor Profile
```clarity
{
  lifetime-earnings: uint,
  rounds-participated: uint,
  last-interaction-height: uint,
  reputation-score: uint,
  total-contributions: uint
}
```

## 🔒 Security Features

- **Multi-signature validation** for contribution approvals
- **Emergency treasury controls** for fund protection
- **Rate limiting** through minimum reward thresholds
- **Access control** for administrative functions
- **Immutable contribution records** on blockchain

## 🧪 Testing

Run the comprehensive test suite:

```bash
# Unit tests
clarinet test tests/unit/

# Integration tests
clarinet test tests/integration/

# Load tests
clarinet test tests/load/
```

## 🚀 Deployment

### Testnet Deployment
```bash
clarinet deploy --testnet
```

### Mainnet Deployment
```bash
clarinet deploy --mainnet
```

## 📖 API Reference

### Read-Only Functions

- `get-protocol-admin()` - Returns current protocol administrator
- `get-current-round()` - Returns current active round ID
- `get-round-details(round-id)` - Returns round information
- `get-contributor-profile(contributor)` - Returns contributor statistics
- `is-round-accepting-submissions(round-id)` - Check if round accepts submissions

### Public Functions

- `initialize-reward-round()` - Create new reward round
- `submit-contribution-proposal()` - Submit work for rewards
- `validate-contribution()` - Approve contributor work
- `claim-reward()` - Claim validated rewards
- `fund-protocol-treasury()` - Add funds to contract

## 🤝 Contributing

We welcome contributions to the DBP protocol! Please read our contributing guidelines and submit pull requests for any improvements.

1. Fork the repository
2. Create a feature branch
3. Make your changes with tests
4. Submit a pull request

## 📄 License

This project is licensed under the MIT License

## 🙋‍♂️ Support

For questions and support:
- Create an issue in this repository
