# BiodiversityProtocol

A decentralized biodiversity protection voting contract built on the Stacks blockchain, enabling community-driven species management decisions and preservation priority setting through token-weighted governance mechanics.

## Overview

BiodiversityProtocol empowers communities to collectively make decisions about species protection, habitat preservation, funding allocation, and policy changes through a transparent, blockchain-based governance system. Token holders can create proposals, vote on conservation initiatives, and track protected species status on-chain.

## Features

- **Token-Weighted Governance**: Democratic decision-making where voting power is proportional to governance token holdings
- **Multiple Proposal Types**: Support for species protection, habitat preservation, funding allocation, and policy change proposals
- **Species Protection Registry**: On-chain tracking of protected species with protection levels, voting history, and location data
- **Time-Bound Voting**: Configurable voting periods (default 7 days) to ensure fair participation
- **Transparent Execution**: Automatic proposal execution after voting period ends based on majority vote
- **Vote Tracking**: Comprehensive tracking of individual votes and proposal outcomes
- **Transfer Mechanism**: Governance tokens can be transferred between participants

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Token Standard**: Fungible Token (governance-token)
- **Contract Version**: 1.0.0
- **Default Voting Period**: 1008 blocks (approximately 7 days at 10 minutes per block)

### Proposal Types

1. **Species Protection** (Type 1): Proposals to add species to the protected registry
2. **Habitat Preservation** (Type 2): Proposals for habitat conservation initiatives
3. **Funding Allocation** (Type 3): Proposals for budget distribution and resource allocation
4. **Policy Change** (Type 4): Proposals for governance rule modifications

### Protection Levels

Species can have different protection levels (uint values) indicating the intensity of conservation measures required.

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- [Node.js](https://nodejs.org/) (v16 or higher)
- [npm](https://www.npmjs.com/) or [yarn](https://yarnpkg.com/)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd BiodiversityProtocol
```

2. Install dependencies:
```bash
cd BiodiversityProtocol_contract
npm install
```

3. Run tests:
```bash
npm test
```

4. Run tests with coverage:
```bash
npm run test:report
```

5. Watch mode for development:
```bash
npm run test:watch
```

## Usage Examples

### Minting Governance Tokens

Only the contract owner can mint initial governance tokens for distribution:

```clarity
(contract-call? .BiodiversityProtocol mint-governance-tokens 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u1000)
```

### Creating a Species Protection Proposal

Any token holder can create a proposal:

```clarity
(contract-call? .BiodiversityProtocol create-proposal
    "Protect the Amur Leopard"
    "Critical endangered species requiring immediate protection measures in Far East Russia"
    u1  ;; proposal-type-species-protection
    (some "Panthera pardus orientalis")
    (some "Primorye region, Russia"))
```

### Voting on a Proposal

Token holders can vote with their governance tokens:

```clarity
;; Vote FOR proposal #1 with 100 tokens
(contract-call? .BiodiversityProtocol vote u1 true u100)

;; Vote AGAINST proposal #1 with 50 tokens
(contract-call? .BiodiversityProtocol vote u1 false u50)
```

### Executing a Proposal

After the voting period ends, anyone can execute the proposal:

```clarity
(contract-call? .BiodiversityProtocol execute-proposal u1)
```

### Transferring Governance Tokens

Token holders can transfer their tokens:

```clarity
(contract-call? .BiodiversityProtocol transfer-tokens
    u100
    'ST1SENDER...
    'ST1RECIPIENT...)
```

### Querying Proposal Information

```clarity
;; Get proposal details
(contract-call? .BiodiversityProtocol get-proposal u1)

;; Check if proposal is active
(contract-call? .BiodiversityProtocol is-proposal-active u1)

;; Get total proposals created
(contract-call? .BiodiversityProtocol get-proposal-count)
```

### Querying Protected Species

```clarity
(contract-call? .BiodiversityProtocol get-protected-species "Panthera pardus orientalis")
```

### Checking Token Balances and Voting Power

```clarity
;; Get token balance
(contract-call? .BiodiversityProtocol get-token-balance 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get voting power (same as balance)
(contract-call? .BiodiversityProtocol get-voting-power 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get total supply
(contract-call? .BiodiversityProtocol get-total-supply)
```

## Contract Functions Documentation

### Public Functions

#### mint-governance-tokens
```clarity
(mint-governance-tokens (recipient principal) (amount uint))
```
Mints new governance tokens to a recipient address. Owner-only function.

**Parameters:**
- `recipient`: Principal address to receive tokens
- `amount`: Number of tokens to mint

**Returns:** `(ok true)` on success

**Errors:**
- `err-owner-only (u100)`: Caller is not contract owner
- `err-invalid-parameters (u106)`: Amount is zero

#### transfer-tokens
```clarity
(transfer-tokens (amount uint) (sender principal) (recipient principal))
```
Transfers governance tokens between addresses.

**Parameters:**
- `amount`: Number of tokens to transfer
- `sender`: Principal sending tokens (must be tx-sender)
- `recipient`: Principal receiving tokens

**Returns:** `(ok true)` on success

**Errors:**
- `err-unauthorized (u107)`: Sender is not tx-sender
- `err-insufficient-tokens (u105)`: Insufficient balance

#### create-proposal
```clarity
(create-proposal (title (string-ascii 100)) (description (string-ascii 500))
                 (proposal-type uint) (species-name (optional (string-ascii 100)))
                 (location (optional (string-ascii 100))))
```
Creates a new biodiversity proposal.

**Parameters:**
- `title`: Proposal title (max 100 characters)
- `description`: Detailed description (max 500 characters)
- `proposal-type`: Type of proposal (1-4)
- `species-name`: Optional species scientific name
- `location`: Optional geographic location

**Returns:** `(ok proposal-id)` with the new proposal ID

**Errors:**
- `err-insufficient-tokens (u105)`: Caller has no governance tokens
- `err-invalid-parameters (u106)`: Invalid proposal type

#### vote
```clarity
(vote (proposal-id uint) (vote-for bool) (vote-amount uint))
```
Casts a token-weighted vote on a proposal.

**Parameters:**
- `proposal-id`: ID of the proposal to vote on
- `vote-for`: true for yes, false for no
- `vote-amount`: Number of tokens to use for voting

**Returns:** `(ok true)` on success

**Errors:**
- `err-not-found (u101)`: Proposal does not exist
- `err-already-voted (u102)`: Voter already voted on this proposal
- `err-proposal-ended (u103)`: Voting period has ended
- `err-insufficient-tokens (u105)`: Vote amount exceeds balance
- `err-invalid-parameters (u106)`: Vote amount is zero

#### execute-proposal
```clarity
(execute-proposal (proposal-id uint))
```
Executes a proposal after the voting period ends. If passed and is a species protection proposal, adds species to protected registry.

**Parameters:**
- `proposal-id`: ID of the proposal to execute

**Returns:** `(ok {executed: bool, passed: bool, protected: bool})`

**Errors:**
- `err-not-found (u101)`: Proposal does not exist
- `err-proposal-active (u104)`: Voting period still active
- `err-invalid-parameters (u106)`: Proposal already executed

#### update-protection-level
```clarity
(update-protection-level (species-name (string-ascii 100)) (new-level uint))
```
Updates the protection level of a protected species. Owner-only function.

**Parameters:**
- `species-name`: Scientific name of the species
- `new-level`: New protection level (uint)

**Returns:** `(ok true)` on success

**Errors:**
- `err-owner-only (u100)`: Caller is not contract owner
- `err-not-found (u101)`: Species not in protected registry

### Read-Only Functions

#### get-proposal
```clarity
(get-proposal (proposal-id uint))
```
Returns full proposal details including votes, status, and metadata.

#### get-vote
```clarity
(get-vote (proposal-id uint) (voter principal))
```
Returns vote details for a specific voter on a specific proposal.

#### get-token-balance
```clarity
(get-token-balance (account principal))
```
Returns the governance token balance of an account.

#### get-total-supply
```clarity
(get-total-supply)
```
Returns the total supply of governance tokens.

#### get-proposal-count
```clarity
(get-proposal-count)
```
Returns the total number of proposals created.

#### get-protected-species
```clarity
(get-protected-species (species-name (string-ascii 100)))
```
Returns protection information for a species.

#### is-proposal-active
```clarity
(is-proposal-active (proposal-id uint))
```
Checks if a proposal is currently in the voting period and not executed.

#### get-voting-power
```clarity
(get-voting-power (account principal))
```
Returns the voting power (token balance) of an account.

## Deployment Guide

### Local Development (Clarinet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
(contract-call? .BiodiversityProtocol mint-governance-tokens tx-sender u10000)
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Devnet.toml` and `settings/Testnet.toml`

2. Check the contract:
```bash
clarinet check
```

3. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Thoroughly test on testnet first

2. Update `settings/Mainnet.toml` with production parameters

3. Generate deployment plan:
```bash
clarinet deployments generate --mainnet
```

4. Review the deployment plan carefully

5. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

## Security Notes

### Access Controls

- **Owner-Only Functions**: `mint-governance-tokens` and `update-protection-level` are restricted to the contract owner (deployer)
- **Token Requirements**: Only token holders can create proposals
- **Vote Authorization**: Voters must own sufficient tokens and can only vote once per proposal

### Voting Mechanics

- **One Vote Per User**: Each address can only vote once on each proposal to prevent double-voting
- **Token Locking**: Votes are token-weighted but tokens are not locked during voting period
- **Time Constraints**: Voting is only allowed during the active voting period (default 7 days)

### Proposal Execution

- **Post-Vote Execution**: Proposals can only be executed after the voting period ends
- **Idempotency**: Proposals can only be executed once
- **Majority Rule**: Proposals pass if votes-for exceed votes-against

### Considerations

- **Token Transfer During Voting**: Users can transfer tokens after voting without affecting their already-cast votes
- **No Vote Withdrawal**: Once cast, votes cannot be changed or withdrawn
- **Contract Owner Privileges**: The contract owner has special privileges for token minting and protection level updates
- **Front-Running**: Consider using commit-reveal schemes for high-stakes votes in future versions
- **Sybil Resistance**: Token-weighted voting provides some Sybil resistance but may lead to plutocracy

### Audit Recommendations

Before production deployment:

1. Conduct a comprehensive security audit by a reputable auditing firm
2. Test extensively on testnet with realistic scenarios
3. Implement a bug bounty program
4. Consider adding timelocks for critical parameter changes
5. Implement emergency pause functionality if needed
6. Review token distribution strategy to ensure fair governance

## Data Structures

### Proposals Map
Stores all proposal data:
- `proposer`: Address that created the proposal
- `title`: Proposal title
- `description`: Detailed description
- `proposal-type`: Category (1-4)
- `species-name`: Optional species identifier
- `location`: Optional geographic data
- `votes-for`: Total tokens voted in favor
- `votes-against`: Total tokens voted against
- `start-block`: Block height when voting started
- `end-block`: Block height when voting ends
- `executed`: Whether proposal has been executed
- `passed`: Whether proposal passed (set on execution)

### Protected Species Map
Tracks species added through successful proposals:
- `protection-level`: Intensity of protection measures
- `votes-received`: Number of votes that led to protection
- `added-at-block`: When species was added to registry
- `location`: Geographic location of the species

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request with a clear description

## License

ISC

## Support

For questions, issues, or feature requests, please open an issue on the project repository.

## Acknowledgments

Built with Clarity on the Stacks blockchain to support global biodiversity conservation efforts through decentralized governance.
