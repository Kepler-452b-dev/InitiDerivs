# InitiDerivs

Decentralized voting protocol for citizen-initiated legislation and policy proposals with stake-weighted voting and treasury-funded initiative execution mechanics.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Installation](#installation)
- [Usage](#usage)
- [Contract Functions](#contract-functions)
- [Deployment](#deployment)
- [Security Considerations](#security-considerations)
- [License](#license)

## Overview

InitiDerivs is a Clarity smart contract built on the Stacks blockchain that enables decentralized governance through citizen-initiated proposals. The protocol implements stake-weighted voting mechanics where token holders can propose, vote on, and fund community initiatives. Passed proposals can request treasury funds for execution, creating a complete end-to-end governance system.

## Features

### Governance Token System
- Native fungible token (`governance-token`) for stake-weighted voting
- Token staking mechanism for governance participation
- Admin-controlled initial token distribution

### Stake-Weighted Voting
- Voting power proportional to staked tokens
- Minimum stake requirements for proposals (1M micro-tokens) and voting (100K micro-tokens)
- Prevention of double voting on initiatives

### Vote Delegation
- Delegate voting power to trusted representatives
- Accumulated delegated power tracking
- Ability to undelegate and reclaim voting rights

### Initiative Lifecycle Management
- Create proposals with title, description, and funding requests
- Time-bound voting periods (~10 days / 1440 blocks)
- Quorum requirements (20% of total supply)
- Pass threshold (51% approval)
- Automatic status tracking (active, passed, failed)

### Treasury System
- Community-funded treasury via STX contributions
- Automatic fund disbursement for passed initiatives
- Balance tracking and insufficient funds protection

### Administrative Controls
- Emergency pause functionality
- Protocol status management
- Owner-restricted administrative functions

## Technical Specifications

| Parameter | Value | Description |
|-----------|-------|-------------|
| Blockchain | Stacks | Bitcoin L2 with Clarity smart contracts |
| Language | Clarity | Decidable smart contract language |
| Version | 1.0.0 | Contract version |
| Min Stake to Propose | 1,000,000 | Minimum tokens required to create a proposal |
| Min Stake to Vote | 100,000 | Minimum tokens required to cast a vote |
| Voting Period | 1,440 blocks | Approximately 10 days (assuming ~10 min blocks) |
| Quorum Percentage | 20% | Minimum participation required |
| Pass Threshold | 51% | Approval percentage needed to pass |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks required permissions |
| u101 | ERR-INITIATIVE-NOT-FOUND | Initiative ID does not exist |
| u102 | ERR-INITIATIVE-NOT-ACTIVE | Initiative is not in active status |
| u103 | ERR-ALREADY-VOTED | User has already voted on this initiative |
| u104 | ERR-INSUFFICIENT-STAKE | User lacks minimum required stake |
| u105 | ERR-VOTING-ENDED | Voting period has concluded |
| u106 | ERR-VOTING-NOT-ENDED | Voting period is still ongoing |
| u107 | ERR-INITIATIVE-NOT-PASSED | Initiative did not pass voting |
| u108 | ERR-ALREADY-EXECUTED | Initiative has already been executed |
| u109 | ERR-INSUFFICIENT-TREASURY | Treasury lacks requested funds |
| u110 | ERR-INVALID-AMOUNT | Invalid amount specified (zero or negative) |
| u111 | ERR-TRANSFER-FAILED | Token transfer operation failed |
| u112 | ERR-INITIATIVE-EXISTS | Initiative already exists |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v1.0.0 or higher
- [Node.js](https://nodejs.org/) v16 or higher
- [npm](https://www.npmjs.com/) or [yarn](https://yarnpkg.com/)

### Setup

1. Clone the repository:

```bash
git clone https://github.com/your-org/InitiDerivs.git
cd InitiDerivs
```

2. Install dependencies:

```bash
cd InitiDerivs_contract
npm install
```

3. Check contract syntax:

```bash
clarinet check
```

4. Run tests:

```bash
clarinet test
```

Or using Vitest:

```bash
npm test
```

## Usage

### Basic Workflow

1. **Obtain Governance Tokens**: Tokens are minted by the contract owner for initial distribution.

2. **Stake Tokens**: Stake your governance tokens to participate in governance.

3. **Create or Vote on Initiatives**: Propose new initiatives or vote on existing ones.

4. **Finalize Voting**: After the voting period ends, finalize the initiative to determine the outcome.

5. **Execute Passed Initiatives**: Transfer treasury funds to approved initiative recipients.

### Example Interactions

#### Staking Tokens

```clarity
;; Stake 1,000,000 governance tokens
(contract-call? .InitiDerivs stake-tokens u1000000)
```

#### Creating an Initiative

```clarity
;; Create a new initiative requesting treasury funds
(contract-call? .InitiDerivs create-initiative
  "Community Development Fund"
  "Proposal to allocate funds for community development activities including hackathons and educational workshops."
  u5000000000  ;; 5000 STX requested
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; Recipient address
)
```

#### Voting on an Initiative

```clarity
;; Vote in favor of initiative #1
(contract-call? .InitiDerivs vote u1 true)

;; Vote against initiative #1
(contract-call? .InitiDerivs vote u1 false)
```

#### Delegating Voting Power

```clarity
;; Delegate your voting power to another address
(contract-call? .InitiDerivs delegate-vote 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)

;; Remove delegation
(contract-call? .InitiDerivs undelegate-vote)
```

#### Finalizing and Executing

```clarity
;; Finalize voting after the period ends
(contract-call? .InitiDerivs finalize-initiative u1)

;; Execute a passed initiative to transfer treasury funds
(contract-call? .InitiDerivs execute-initiative u1)
```

#### Contributing to Treasury

```clarity
;; Fund the treasury with 1000 STX (1000000000 micro-STX)
(contract-call? .InitiDerivs fund-treasury u1000000000)
```

## Contract Functions

### Public Functions

#### Token Management

| Function | Parameters | Description |
|----------|------------|-------------|
| `stake-tokens` | `amount: uint` | Stake governance tokens to gain voting power |
| `unstake-tokens` | `amount: uint` | Withdraw staked governance tokens |
| `mint-tokens` | `recipient: principal, amount: uint` | Mint new governance tokens (admin only) |

#### Delegation

| Function | Parameters | Description |
|----------|------------|-------------|
| `delegate-vote` | `delegate: principal` | Delegate voting power to another address |
| `undelegate-vote` | None | Remove existing delegation |

#### Initiative Management

| Function | Parameters | Description |
|----------|------------|-------------|
| `create-initiative` | `title: string-ascii, description: string-ascii, requested-amount: uint, recipient: principal` | Create a new funding initiative |
| `vote` | `initiative-id: uint, vote-for: bool` | Cast a vote on an initiative |
| `finalize-initiative` | `initiative-id: uint` | Close voting and determine outcome |
| `execute-initiative` | `initiative-id: uint` | Execute passed initiative and transfer funds |

#### Treasury

| Function | Parameters | Description |
|----------|------------|-------------|
| `fund-treasury` | `amount: uint` | Contribute STX to the treasury |

#### Administration

| Function | Parameters | Description |
|----------|------------|-------------|
| `toggle-protocol-status` | None | Pause/unpause the protocol (admin only) |

### Read-Only Functions

| Function | Parameters | Returns | Description |
|----------|------------|---------|-------------|
| `get-initiative` | `initiative-id: uint` | `optional tuple` | Get initiative details |
| `get-vote` | `initiative-id: uint, voter: principal` | `optional tuple` | Get user's vote on initiative |
| `get-user-stake` | `user: principal` | `tuple` | Get user's staked amount |
| `get-user-voting-power` | `user: principal` | `uint` | Get total voting power including delegations |
| `get-delegation` | `user: principal` | `optional tuple` | Get user's delegation info |
| `get-initiative-count` | None | `uint` | Get total number of initiatives |
| `get-treasury-balance` | None | `uint` | Get current treasury balance |
| `get-total-staked` | None | `uint` | Get total staked tokens |
| `get-protocol-status` | None | `bool` | Check if protocol is active |
| `is-voting-active` | `initiative-id: uint` | `bool` | Check if voting is ongoing |
| `get-token-balance` | `user: principal` | `uint` | Get user's token balance |
| `get-total-supply` | None | `uint` | Get total token supply |

## Deployment

### Local Development (Devnet)

1. Start the Clarinet console:

```bash
cd InitiDerivs_contract
clarinet console
```

2. Deploy and interact with the contract in the REPL.

### Testnet Deployment

1. Configure your deployment settings in `settings/Testnet.toml`

2. Generate deployment plan:

```bash
clarinet deployments generate --testnet
```

3. Apply the deployment:

```bash
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`

2. Ensure you have sufficient STX for deployment fees

3. Generate and apply deployment:

```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

### Post-Deployment Setup

After deployment, the contract owner should:

1. **Mint initial token supply**: Distribute governance tokens to initial stakeholders

```clarity
(contract-call? .InitiDerivs mint-tokens 'SP... u100000000000)
```

2. **Fund the treasury**: Seed the treasury with initial STX

```clarity
(contract-call? .InitiDerivs fund-treasury u10000000000)
```

3. **Verify protocol status**: Ensure the protocol is active

```clarity
(contract-call? .InitiDerivs get-protocol-status)
```

## Security Considerations

### Access Control

- **Contract Owner**: Only the deploying address can mint tokens and toggle protocol status
- **Stake Requirements**: Minimum stake thresholds prevent spam proposals and votes
- **Delegation Restrictions**: Users who have delegated cannot vote or propose directly

### Voting Integrity

- **Double Vote Prevention**: Each address can only vote once per initiative
- **Time-Bound Voting**: Voting periods are enforced at the block level
- **Quorum Requirements**: Initiatives must meet participation thresholds

### Treasury Protection

- **Balance Checks**: Execution fails if treasury lacks sufficient funds
- **Single Execution**: Passed initiatives can only be executed once
- **Status Verification**: Only initiatives with "passed" status can be executed

### Known Limitations

1. **No Vote Changing**: Once cast, votes cannot be modified or withdrawn
2. **Fixed Parameters**: Voting period, quorum, and thresholds are immutable constants
3. **Single Token**: The protocol uses a single governance token without support for multiple token types
4. **No Proposal Cancellation**: Initiatives cannot be cancelled after creation

### Recommended Practices

- **Audit Before Mainnet**: Conduct thorough security audits before mainnet deployment
- **Gradual Token Distribution**: Avoid concentration of voting power
- **Treasury Monitoring**: Regularly monitor treasury balance and initiative requests
- **Emergency Procedures**: Establish off-chain processes for emergency pause decisions

### Potential Risks

- **Governance Attacks**: Large token holders could potentially manipulate voting outcomes
- **Flash Loan Attacks**: Consider implementing time-locks for staking before voting
- **Front-Running**: Vote intentions may be visible in the mempool before confirmation

## Project Structure

```
InitiDerivs/
├── README.md
├── InitiDerivs_contract/
│   ├── Clarinet.toml          # Clarinet configuration
│   ├── contracts/
│   │   └── InitiDerivs.clar   # Main contract
│   ├── tests/                  # Test files
│   ├── settings/               # Deployment configurations
│   ├── package.json           # Node.js dependencies
│   ├── tsconfig.json          # TypeScript configuration
│   └── vitest.config.js       # Test runner configuration
└── .gitignore
```

## License

This project is open source. Please review the repository for specific license terms.

---

For questions, issues, or contributions, please open an issue or pull request on the project repository.
