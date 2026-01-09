A blockchain-based smart contract system that automates royalty distribution for music and video content creators. This platform ensures transparent, instant, and fair compensation for all contributors involved in content creation.

## Overview

The Content Streaming Royalty Splitter enables content creators to establish predefined revenue-sharing agreements that execute automatically whenever their content generates income. Artists, producers, songwriters, and other collaborators receive their designated shares immediately without intermediaries.

## Core Features

### Content Registration
- Register music tracks, videos, and other streaming content on-chain
- Assign unique identifiers to each piece of content
- Store metadata including title, content type, and creation timestamp
- Track total streams and revenue generated per content

### Royalty Configuration
- Define multiple beneficiaries per content piece
- Set percentage-based revenue splits for each collaborator
- Flexible split ratios that sum to 100%
- Support for unlimited number of collaborators

### Automated Distribution
- Instant payment processing when royalties are deposited
- Proportional distribution based on predefined splits
- Real-time balance tracking for all beneficiaries
- Transparent transaction history

### Withdrawal System
- Beneficiaries can withdraw accumulated earnings anytime
- Secure withdrawal mechanism with balance verification
- Gas-efficient batch processing
- Full audit trail of all withdrawals

### Administrative Controls
- Content owner can update revenue splits
- Pause/unpause distribution for specific content
- Transfer content ownership
- Emergency controls for contract management

## Technical Architecture

### Data Structures
- **Content Registry**: Maps content IDs to metadata and configuration
- **Royalty Splits**: Stores beneficiary addresses and their percentage shares
- **Balance Ledger**: Tracks accumulated earnings per beneficiary per content
- **Stream Counter**: Records total streams and revenue metrics

### Security Features
- Owner-only modifications to royalty splits
- Balance verification before withdrawals
- Protection against reentrancy attacks
- Integer overflow/underflow prevention

## Use Cases

1. **Music Producers**: Split streaming revenue between artists, producers, and songwriters
2. **Video Creators**: Distribute ad revenue among directors, editors, and actors
3. **Podcast Teams**: Share sponsorship income across hosts and production crew
4. **Collaborative Content**: Fair compensation for multi-creator projects

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts

### Installation
```bash
clarinet check
clarinet test
```

### Deployment
Deploy to testnet or mainnet using Clarinet deployment plans

## Contract Functions

### Public Functions
- `register-content`: Create new content entry with royalty splits
- `deposit-royalties`: Add revenue to be distributed
- `withdraw-earnings`: Beneficiaries claim their accumulated shares
- `update-royalty-splits`: Modify distribution percentages
- `transfer-content-ownership`: Change content owner

### Read-Only Functions
- `get-content-info`: Retrieve content metadata
- `get-beneficiary-balance`: Check accumulated earnings
- `get-royalty-split`: View distribution configuration
- `get-total-streams`: Get streaming metrics

## License

MIT License - Open source and free to use

## Contributing

Contributions welcome. Please ensure all contracts pass `clarinet check` before submitting.
