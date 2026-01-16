# ClimatDAO

A decentralized autonomous organization (DAO) built on the Stacks blockchain for climate-focused voting and environmental project prioritization. ClimatDAO enables transparent fund distribution with on-chain impact assessment oracles, allowing community members to collectively fund and verify environmental initiatives.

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

ClimatDAO provides a complete governance infrastructure for climate action funding. Members can submit environmental project proposals, vote on funding allocation, and track the verified impact of funded initiatives through authorized oracle assessments. The platform uses a fungible governance token (climate-token) to determine voting power.

### Key Workflow

1. Users join the DAO and receive governance tokens
2. Members submit environmental project proposals with funding goals
3. Authorized oracles or admins initiate voting periods
4. DAO members cast weighted votes on proposals
5. Approved projects receive funding from the treasury
6. Impact assessment oracles verify project completion and carbon offset

## Features

### Governance Token System
- Native fungible token (climate-token) for voting power
- New members receive 100 tokens upon joining
- Admin can mint additional tokens to reward active participants

### Project Proposal Management
- Submit environmental projects with titles, descriptions, and funding goals
- Include estimated carbon offset metrics
- Track project lifecycle through multiple status stages:
  - Pending: Initial submission
  - Voting: Active community voting
  - Approved/Rejected: Post-voting outcome
  - Funded: Treasury funds distributed
  - Completed: Oracle-verified completion

### Democratic Voting System
- Configurable voting period (~24 hours / 144 blocks)
- Token-weighted voting mechanism
- 60% approval threshold for project funding
- One vote per member per project
- Transparent on-chain vote recording

### Treasury Management
- Community members can contribute STX to the treasury
- Transparent fund distribution to approved projects
- Complete audit trail of all distributions
- Real-time treasury balance tracking

### Impact Assessment Oracles
- Authorized third-party verifiers for environmental impact
- Oracle-submitted impact scores (0-100 scale)
- Carbon offset verification
- Project completion attestation

## Technical Specifications

| Parameter | Value |
|-----------|-------|
| Blockchain | Stacks |
| Language | Clarity |
| Version | 1.0.0 |
| Voting Period | 144 blocks (~24 hours) |
| Approval Threshold | 60% |
| Initial Token Grant | 100 tokens per member |

### Data Structures

**Project Record:**
- Creator principal
- Title (100 characters max)
- Description (500 characters max)
- Funding goal (uint)
- Votes for/against
- Impact score and carbon offset estimate
- Status and distribution flags

**Member Record:**
- Voting power
- Projects created count
- Total votes cast
- Join block height

### Error Codes

| Code | Name | Description |
|------|------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks permission |
| u101 | ERR-PROJECT-NOT-FOUND | Invalid project ID |
| u102 | ERR-ALREADY-VOTED | Member already voted on project |
| u103 | ERR-VOTING-CLOSED | Voting period inactive |
| u104 | ERR-INSUFFICIENT-FUNDS | Treasury lacks required funds |
| u105 | ERR-INVALID-AMOUNT | Invalid amount specified |
| u106 | ERR-PROJECT-NOT-APPROVED | Project not in approved state |
| u107 | ERR-FUNDS-ALREADY-DISTRIBUTED | Funds already sent |
| u108 | ERR-ORACLE-NOT-AUTHORIZED | Oracle not authorized |
| u109 | ERR-INVALID-IMPACT-SCORE | Score exceeds 100 |
| u110 | ERR-VOTING-NOT-ENDED | Voting period still active |
| u111 | ERR-ALREADY-MEMBER | User already joined DAO |
| u112 | ERR-NOT-MEMBER | User not a DAO member |
| u113 | ERR-INVALID-PROJECT-ID | Invalid project identifier |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (v1.0.0 or higher)
- [Node.js](https://nodejs.org/) (v16 or higher)
- Stacks wallet for deployment

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-org/ClimatDAO.git
cd ClimatDAO
```

2. Install dependencies:
```bash
cd ClimatDAO_contract
npm install
```

3. Verify the contract compiles:
```bash
clarinet check
```

4. Run tests:
```bash
clarinet test
# or
npm test
```

## Usage

### Joining the DAO

```clarity
(contract-call? .ClimatDAO join-dao)
```

Members receive 100 governance tokens upon joining.

### Submitting a Project Proposal

```clarity
(contract-call? .ClimatDAO submit-project
    "Reforestation Initiative"
    "Plant 10,000 trees in deforested regions of the Amazon rainforest to restore biodiversity and capture carbon."
    u5000000000  ;; 5000 STX funding goal
    u50000       ;; Estimated carbon offset in kg
)
```

### Starting a Voting Period (Admin/Oracle)

```clarity
(contract-call? .ClimatDAO start-voting u1)  ;; project-id
```

### Casting a Vote

```clarity
;; Vote in favor
(contract-call? .ClimatDAO cast-vote u1 true)

;; Vote against
(contract-call? .ClimatDAO cast-vote u1 false)
```

### Finalizing Voting

```clarity
(contract-call? .ClimatDAO finalize-voting u1)
```

### Contributing to Treasury

```clarity
(contract-call? .ClimatDAO contribute-to-treasury u1000000000)  ;; 1000 STX
```

### Distributing Funds (Admin Only)

```clarity
(contract-call? .ClimatDAO distribute-funds u1 u5000000000)
```

### Querying Project Status

```clarity
(contract-call? .ClimatDAO get-project u1)
(contract-call? .ClimatDAO get-approval-percentage u1)
(contract-call? .ClimatDAO is-voting-active u1)
```

### Oracle Operations

```clarity
;; Authorize an oracle (admin only)
(contract-call? .ClimatDAO authorize-oracle 'SP2ORACLE...)

;; Submit impact assessment (oracle only)
(contract-call? .ClimatDAO submit-impact-assessment
    u1          ;; project-id
    u85         ;; impact score (0-100)
    u48000      ;; verified carbon offset
    "Successfully planted 9,800 trees with 98% survival rate"
)

;; Mark project completed (oracle only)
(contract-call? .ClimatDAO mark-project-completed u1)
```

## Contract Functions

### Public Functions

| Function | Description | Access |
|----------|-------------|--------|
| `join-dao` | Register as a DAO member and receive tokens | Anyone |
| `submit-project` | Create a new project proposal | Members |
| `start-voting` | Initiate voting period for a project | Admin/Oracle |
| `cast-vote` | Vote on an active proposal | Members |
| `finalize-voting` | Close voting and determine outcome | Anyone |
| `contribute-to-treasury` | Donate STX to the DAO treasury | Anyone |
| `distribute-funds` | Send approved funds to project | Admin |
| `authorize-oracle` | Grant oracle permissions | Admin |
| `revoke-oracle` | Remove oracle permissions | Admin |
| `submit-impact-assessment` | Record environmental impact data | Oracles |
| `mark-project-completed` | Verify project completion | Oracles |
| `transfer-admin` | Transfer admin role | Admin |
| `mint-tokens` | Issue additional governance tokens | Admin |

### Read-Only Functions

| Function | Description |
|----------|-------------|
| `get-project` | Retrieve project details by ID |
| `get-member` | Get member information |
| `get-member-vote` | Check a member's vote on a project |
| `get-oracle-status` | Check oracle authorization status |
| `get-impact-assessment` | Get assessment for project/oracle pair |
| `get-fund-distribution` | Get distribution record for project |
| `get-treasury-balance` | Current treasury balance |
| `get-project-count` | Total number of projects submitted |
| `get-total-distributed` | Total STX distributed to projects |
| `get-admin` | Current contract administrator |
| `is-voting-active` | Check if voting is open for a project |
| `get-approval-percentage` | Calculate current approval rate |
| `get-token-balance` | Get climate-token balance for account |
| `get-voting-power` | Get member's voting power |

## Deployment

### Local Development (Devnet)

1. Start the Clarinet console:
```bash
cd ClimatDAO_contract
clarinet console
```

2. Deploy and interact with the contract in the REPL.

### Testnet Deployment

1. Configure your deployment settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Configure `settings/Mainnet.toml` with your deployment wallet

2. Review the deployment plan:
```bash
clarinet deployments generate --mainnet
```

3. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

### Post-Deployment Setup

1. Transfer admin role to a multisig wallet if desired:
```clarity
(contract-call? .ClimatDAO transfer-admin 'SP_MULTISIG_ADDRESS)
```

2. Authorize trusted impact assessment oracles:
```clarity
(contract-call? .ClimatDAO authorize-oracle 'SP_ORACLE_1)
(contract-call? .ClimatDAO authorize-oracle 'SP_ORACLE_2)
```

3. Seed the treasury with initial funds for project funding.

## Security Considerations

### Access Control
- Admin functions are protected by principal verification
- Oracle operations require explicit authorization
- Members can only vote once per project
- Fund distribution requires admin approval and project approval status

### Voting Security
- Votes are permanently recorded on-chain
- Voting power is snapshot at vote time
- Cannot vote after voting period ends
- Minimum 60% approval required for funding

### Treasury Protection
- Funds can only be distributed to approved projects
- Distribution amount cannot exceed funding goal
- Double-distribution prevention via flag check
- All distributions recorded with block height

### Oracle Trust Model
- Oracles must be explicitly authorized by admin
- Authorization can be revoked at any time
- Impact scores capped at 100 to prevent manipulation
- Assessment records include oracle identity for accountability

### Recommended Practices
- Deploy with a multisig admin wallet for decentralization
- Authorize multiple independent oracles to prevent single points of failure
- Monitor treasury balance and distribution patterns
- Consider implementing time-locks for admin operations in future versions
- Audit oracle assessments for consistency

### Known Limitations
- Single oracle assessment per project (last assessment overwrites)
- No delegation of voting power
- Fixed voting period (144 blocks)
- No partial fund distribution milestones in current version

## Project Structure

```
ClimatDAO/
├── README.md
├── ClimatDAO_contract/
│   ├── Clarinet.toml
│   ├── contracts/
│   │   └── ClimatDAO.clar
│   ├── settings/
│   ├── tests/
│   ├── package.json
│   ├── tsconfig.json
│   └── vitest.config.js
└── .gitignore
```

## License

This project is open source. See the LICENSE file for details.

## Contributing

Contributions are welcome. Please submit pull requests with clear descriptions of changes and ensure all tests pass before submitting.

---

Built with Clarity on Stacks for a sustainable future.
