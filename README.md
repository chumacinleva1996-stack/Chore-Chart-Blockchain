# Chore-Chart-Blockchain

**Trustless verification that the dishwasher was actually emptied**

## Overview

Chore-Chart-Blockchain is a decentralized chore management system built on the Stacks blockchain using Clarity smart contracts. This project brings blockchain's trustless verification to household chores, ensuring accountability and transparency in domestic task completion.

## Problem Statement

Traditional chore charts rely on trust and manual verification. Family members can claim they completed tasks without proof, leading to disputes and inefficiency. Chore-Chart-Blockchain solves this by providing cryptographic proof of task completion on an immutable ledger.

## Features

### Proof-of-Sweep Protocol
- **Consensus-based verification**: Broom-based contributions are verified through a consensus mechanism
- **Immutable task records**: All completed chores are recorded on-chain
- **Reward distribution**: Automatic token rewards for verified task completion
- **Dispute resolution**: Built-in mechanisms to handle conflicting claims

### Laundry Smart Contract
- **Automated sock management**: Track sock pairs and their lifecycle
- **Auto-liquidation protocol**: Automatically liquidates socks that lose their pair after a specified timeframe
- **Laundry cycle tracking**: Monitor washing cycles and completion status
- **Inventory management**: Keep track of all laundry items with unique identifiers

## Architecture

The system consists of two main smart contracts:

1. **proof-of-sweep.clar**: Handles the verification of cleaning tasks through a proof-of-work style consensus
2. **laundry-smart-contract.clar**: Manages laundry-related tasks with automated liquidation logic

## Technology Stack

- **Blockchain**: Stacks (Bitcoin Layer 2)
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Vitest

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js (v16 or higher)
- A Stacks wallet (for testnet/mainnet deployment)

### Installation

```bash
# Clone the repository
git clone https://github.com/chumacinleva1996-stack/Chore-Chart-Blockchain.git

# Navigate to the project directory
cd Chore-Chart-Blockchain

# Install dependencies
npm install
```

### Development

```bash
# Check contract syntax
clarinet check

# Run tests
clarinet test

# Start local devnet
clarinet integrate
```

## Smart Contract Details

### Proof-of-Sweep

The proof-of-sweep contract implements a consensus protocol for household cleaning tasks:

- Users register tasks they plan to complete
- Task completion requires cryptographic proof
- Validators verify the proof before rewards are distributed
- Penalties apply for false claims

### Laundry Smart Contract

The laundry contract automates sock pair management:

- Register sock pairs with unique identifiers
- Track laundry cycles and item status
- Automatic liquidation after configurable timeout period
- Transfer orphaned socks to a community pool

## Configuration

Contract configurations can be modified in `Clarinet.toml`:

```toml
[project]
name = "Chore-Chart-Blockchain"
description = "Trustless verification that the dishwasher was actually emptied"
```

## Testing

Run the test suite:

```bash
npm test
```

## Deployment

### Testnet Deployment

```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

## Use Cases

- **Family chore management**: Ensure kids actually complete their assigned tasks
- **Roommate accountability**: Verify shared responsibility completion
- **Property management**: Track cleaning services in rental properties
- **Workplace cleaning**: Verify janitorial service completion

## Roadmap

- [ ] Mobile app integration
- [ ] IoT sensor integration for automatic verification
- [ ] Multi-signature approval for high-value tasks
- [ ] NFT rewards for consistent task completion
- [ ] Cross-chain bridge for other blockchain networks

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/AmazingFeature`)
3. Commit your changes (`git commit -m 'Add some AmazingFeature'`)
4. Push to the branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

## Security

This project is for educational and experimental purposes. Do not use in production without thorough security audits.

## License

MIT License - see LICENSE file for details

## Contact

Project Link: [https://github.com/chumacinleva1996-stack/Chore-Chart-Blockchain](https://github.com/chumacinleva1996-stack/Chore-Chart-Blockchain)

## Acknowledgments

- Stacks Foundation for the Clarity language
- Hiro Systems for Clarinet development tools
- The blockchain community for inspiration

---

*Built with ❤️ and blockchain technology to make household chores transparent and verifiable*
