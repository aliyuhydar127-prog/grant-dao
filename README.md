## Overview

Grant DAO is a decentralized autonomous organization built on the Stacks blockchain that enables transparent and democratic funding of student scholarships. The system allows donors to contribute funds, students to apply for scholarships, and community members to vote on applications through a secure and transparent process.

## Features

### For Students
- **Apply for Scholarships**: Submit applications with academic information and funding requests
- **Track Application Status**: Monitor the progress of scholarship applications
- **Receive Transparent Funding**: Get direct payments through blockchain transactions

### For Donors/Sponsors  
- **Contribute Funds**: Add STX tokens to the scholarship fund pool
- **Participate in Governance**: Vote on scholarship applications and DAO proposals
- **Track Impact**: View transparent records of how funds are distributed

### For the Community
- **Democratic Voting**: Community members can vote on scholarship applications
- **Transparent Operations**: All transactions and decisions are recorded on-chain
- **Fair Distribution**: Automated distribution based on community consensus

## Smart Contract Architecture

### Core Components

1. **Scholarship Applications**: Students can submit applications with required documentation
2. **Voting System**: Token-based voting mechanism for community decision making  
3. **Fund Management**: Secure handling of scholarship fund deposits and distributions
4. **Administrative Controls**: DAO governance for system parameters and emergency functions

### Key Data Structures

- **Applications**: Store student information, requested amounts, and voting results
- **Donors**: Track contributor information and voting power
- **Funds**: Manage the scholarship treasury and distribution tracking

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm
- Stacks wallet for testing

### Installation

```bash
git clone <repository-url>
cd grant-dao
npm install
```

### Development

```bash
# Check contract syntax
clarinet check

# Run tests
npm test

# Start local development network
clarinet integrate
```

### Contract Deployment

```bash
# Deploy to devnet
clarinet deploy --devnet

# Deploy to testnet  
clarinet deploy --testnet
```

## Usage Examples

### Student Application Process
1. Student calls `apply-for-scholarship` with their details
2. Community reviews application and votes using `vote-on-application`
3. If approved, funds are automatically distributed via `distribute-scholarship`

### Donor Participation
1. Donor calls `contribute-funds` to add STX to the treasury
2. Donor can participate in voting on applications
3. Donor can view impact through transparent fund tracking

## Security Features

- **Access Controls**: Role-based permissions for different user types
- **Voting Safeguards**: Prevents double voting and manipulation
- **Fund Security**: Multi-signature-like approval process for large distributions
- **Emergency Controls**: Admin functions for system maintenance

## DAO Governance

The Grant DAO operates under decentralized governance principles:
- Community voting on scholarship applications
- Democratic decision making for system parameters
- Transparent fund management and distribution
- Open participation for all stakeholders

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity Smart Contracts
- **Token Standard**: STX for funding and governance
- **Testing**: Comprehensive test suite with Clarinet

## Contributing

We welcome contributions to improve the Grant DAO system. Please see our contribution guidelines and submit pull requests for review.

## License

This project is open source and available under the MIT License.