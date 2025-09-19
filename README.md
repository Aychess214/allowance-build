# Allowance Build

A decentralized allowance management solution built on the Stacks blockchain that enables transparent and secure digital asset allocation.

## Overview

Allowance Build provides a comprehensive platform for managing digital asset allowances with granular control and multi-party authorization. The system offers:

- Flexible allowance creation
- Role-based authorization
- Detailed transaction tracking
- Transparent withdrawal mechanisms
- Fine-grained access control
- Immutable transaction logging

## Architecture

The system is built around a core smart contract that manages allowance-related data and operations. Here's how the main components interact:

```mermaid
graph TD
    A[Allowance] --> B[Beneficiary]
    A --> C[Authorizers]
    A --> D[Transactions]
    A --> E[Status Management]
```

## Contract Documentation

### Core Contract (allowance-manager.clar)

The main contract that handles all allowance management functionality.

#### Key Features:
- Allowance lifecycle management
- Multi-party authorization
- Flexible asset type support
- Detailed transaction logging
- Role-based access control

#### Role Hierarchy:
1. Admin (highest permissions)
2. Manager
3. Viewer (lowest permissions)

## Getting Started

### Prerequisites
- Clarinet
- Stacks wallet
- Node.js environment

### Installation

1. Clone the repository
2. Install dependencies
```bash
clarinet install
```
3. Run tests
```bash
clarinet test
```

## Function Reference

### Allowance Management

```clarity
(create-allowance (beneficiary principal)
                  (asset-type (string-utf8 50))
                  (total-amount uint)
                  (start-date uint)
                  (end-date uint))
```

```clarity
(update-allowance (allowance-id uint)
                  (total-amount uint)
                  (start-date uint)
                  (end-date uint)
                  (status uint))
```

### Transaction Management

```clarity
(withdraw (allowance-id uint)
           (amount uint)
           (description (string-utf8 200)))
```

### Authorization Management

```clarity
(add-allowance-authorizer (allowance-id uint)
                          (authorizer principal)
                          (role uint))
```

## Development

### Testing

Run the test suite:
```bash
clarinet test
```

### Local Development

1. Start local chain:
```bash
clarinet integrate
```

2. Deploy contracts:
```bash
clarinet deploy
```

## Security Considerations

1. Role-based access control
    - All sensitive operations require appropriate permissions
    - Admin role has full control of allowance settings

2. Data Validation
    - All inputs are validated before processing
    - Withdrawal amounts are checked against remaining balance

3. Authorization Management
    - Multi-level authorization prevents unauthorized access
    - Roles can be precisely controlled

4. State Management
    - Critical state changes are atomic
    - Transaction logging provides complete audit trail

5. Known Limitations
    - Single asset type per allowance
    - No cross-chain transfers
    - External asset verification required off-chain