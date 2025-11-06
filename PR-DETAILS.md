## Overview

This PR introduces two fully functional Clarity smart contracts that form the core of the Chore-Chart-Blockchain system: a trustless verification platform for household tasks built on the Stacks blockchain.

## Changes

### New Contracts

#### 1. `proof-of-sweep.clar` (289 lines)
A consensus protocol for verifying broom-based contributions and household cleaning tasks.

**Key Features:**
- **Task Creation & Management**: Users can create tasks with cryptographic proof requirements
- **Validator System**: Multi-validator consensus mechanism (3 validators required)
- **Reward Distribution**: Automatic reward allocation upon task validation
- **Reputation Tracking**: Validators earn reputation points for accurate validations
- **Task Expiry**: Time-based task expiration (~24 hours)
- **Pause Mechanism**: Emergency pause functionality for contract owner

**Core Functions:**
- `create-task`: Create a new task with proof hash
- `complete-task`: Submit proof of task completion
- `validate-task`: Validators verify completed tasks
- `register-validator`: Owner can register new validators
- `deactivate-validator`: Owner can deactivate validators

#### 2. `laundry-smart-contract.clar` (409 lines)
Automated management system for laundry items with sock pair tracking and liquidation protocol.

**Key Features:**
- **Sock Pair Management**: Register, pair, and unpair socks with color/size matching
- **Auto-Liquidation**: Automatically liquidates orphaned socks after 30 days
- **Laundry Cycle Tracking**: Complete workflow for washing cycles
- **Inventory Management**: User-level statistics and item tracking
- **Status Management**: Track item states (paired, orphaned, liquidated, washing)

**Core Functions:**
- `register-sock`: Register individual socks (start as orphaned)
- `pair-socks`: Match two socks into a pair with validation
- `unpair-socks`: Break apart sock pairs
- `liquidate-orphaned-sock`: Liquidate socks orphaned for 30+ days
- `start-laundry-cycle`: Initialize new washing cycle
- `add-item-to-cycle`: Add items to active cycle
- `complete-laundry-cycle`: Mark cycle as completed

## Technical Implementation

### Data Structures

**proof-of-sweep:**
- Tasks map with comprehensive metadata
- Validator registry with reputation scoring
- Task-validator relationship tracking
- User statistics aggregation

**laundry-smart-contract:**
- Laundry items map with status tracking
- Sock pairs map for relationship management
- Laundry cycles with item counting
- User inventory with lifecycle metrics

### Security Considerations

- Owner-only administrative functions
- Authorization checks on all state-changing operations
- Validation of item ownership before operations
- Prevention of duplicate validations
- Task expiry enforcement
- Pause mechanism for emergency stops

### Code Quality

- Clean, readable Clarity syntax
- Comprehensive error handling with descriptive error codes
- Modular private helper functions
- Extensive read-only query functions
- ~700 total lines of production code

## Testing

Both contracts pass `clarinet check` validation:
- ✔ 2 contracts checked
- Zero syntax errors
- Minor warnings about potentially unchecked data (standard for user inputs)

## Configuration Updates

- Updated `Clarinet.toml` with both contract definitions
- Generated test scaffolding files
- Maintained project structure integrity

## Future Enhancements

- **Integration**: Cross-contract calls between proof-of-sweep and laundry contracts
- **NFT Rewards**: Mint NFTs for consistent task completion
- **Advanced Liquidation**: Dutch auction for liquidated items
- **IoT Integration**: Automatic verification through sensor data
- **Governance**: DAO-style validator voting system

## Breaking Changes

None - this is the initial implementation.

## Documentation

- Comprehensive inline comments
- Detailed README.md on main branch
- Function-level documentation for all public interfaces

---

**Lines Changed:** +698 lines
**Files Modified:** 2 contract files, 2 test files, 1 config file
**Contracts:** proof-of-sweep.clar, laundry-smart-contract.clar
