# InsuranceAssessor

A Clarity smart contract for Stacks blockchain that provides an address reputation system for insurance claim assessor credibility scoring. This contract manages and tracks the performance of insurance assessors based on their assessment accuracy, company feedback, and overall track record.

## Overview

InsuranceAssessor creates a transparent and decentralized system for tracking insurance assessor credibility. Insurance companies can register, rate assessors, and record assessment outcomes, while the contract automatically calculates and maintains credibility scores based on performance metrics.

## Features

- **Assessor Registration**: Assessors can register with their specialization areas
- **Company Authorization**: Admin-controlled registration of authorized insurance companies
- **Credibility Scoring**: Automated credibility score calculation (0-100 scale) based on success rate and experience
- **Performance Tracking**: Complete assessment history and success rate monitoring
- **Company Ratings**: Individual company ratings for assessors based on their experience
- **Assessment Recording**: Transparent recording of assessment outcomes and results
- **Admin Controls**: Contract administration functions for managing the ecosystem
- **Reputation Transparency**: Public access to assessor profiles and statistics

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity 2.0
- **Epoch**: 2.5
- **Score Range**: 0-100 (Initial score: 50)
- **Contract Version**: 1.0.0

## Project Structure

```
InsuranceAssessor/
├── README.md
└── InsuranceAssessor_contract/
    ├── contracts/
    │   └── InsuranceAssessor.clar          # Main contract
    ├── tests/
    │   └── InsuranceAssessor.test.ts       # Unit tests
    ├── settings/
    │   ├── Devnet.toml                     # Development network config
    │   ├── Testnet.toml                    # Testnet configuration
    │   └── Mainnet.toml                    # Mainnet configuration
    ├── Clarinet.toml                       # Clarinet project config
    ├── package.json                        # Node.js dependencies
    ├── tsconfig.json                       # TypeScript configuration
    └── vitest.config.js                    # Test configuration
```

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Stacks development environment
- [Node.js](https://nodejs.org/) (v16 or higher)
- [npm](https://www.npmjs.com/) or [yarn](https://yarnpkg.com/)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd InsuranceAssessor
```

2. Navigate to the contract directory:
```bash
cd InsuranceAssessor_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run tests:
```bash
npm test
```

## Usage Examples

### For Assessors

#### Register as an Assessor
```clarity
(contract-call? .InsuranceAssessor register-assessor "Property Damage Assessment")
```

#### Check Your Profile
```clarity
(contract-call? .InsuranceAssessor get-assessor 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### For Insurance Companies

#### Rate an Assessor
```clarity
(contract-call? .InsuranceAssessor rate-assessor
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; assessor address
  u85                                           ;; rating (0-100)
  u25)                                          ;; total claims handled
```

#### Record Assessment Outcome
```clarity
(contract-call? .InsuranceAssessor record-assessment
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; assessor address
  u50000                                        ;; claim amount
  "approved"                                    ;; assessment result
  true)                                         ;; was successful
```

### For Contract Administrators

#### Register Insurance Company
```clarity
(contract-call? .InsuranceAssessor register-company 'SP1B2C3D4E5F6G7H8I9J0K1L2M3N4O5P6Q7R8S9T)
```

## Contract Functions Documentation

### Public Functions

#### `register-assessor (specialization (string-ascii 50))`
- Registers a new assessor with their specialization
- Sets initial credibility score to 50
- **Parameters**: specialization area (e.g., "Property Damage", "Auto Claims")
- **Returns**: `(ok true)` on success

#### `register-company (company principal)`
- Registers an authorized insurance company (admin only)
- **Parameters**: company principal address
- **Returns**: `(ok true)` on success

#### `rate-assessor (assessor principal) (rating uint) (claims-handled uint)`
- Allows authorized companies to rate assessors
- Automatically updates credibility score
- **Parameters**: assessor address, rating (0-100), total claims handled
- **Returns**: `(ok true)` on success

#### `record-assessment (assessor principal) (claim-amount uint) (assessment-result (string-ascii 20)) (was-successful bool)`
- Records assessment outcome and updates statistics
- **Parameters**: assessor address, claim amount, result description, success flag
- **Returns**: `(ok assessment-id)` with unique assessment ID

#### `deactivate-assessor (assessor principal)`
- Deactivates an assessor account (admin only)
- **Parameters**: assessor address
- **Returns**: `(ok true)` on success

#### `update-admin (new-admin principal)`
- Updates contract administrator (current admin only)
- **Parameters**: new admin address
- **Returns**: `(ok true)` on success

### Read-Only Functions

#### `get-assessor (assessor principal)`
- Returns complete assessor profile
- **Returns**: assessor data map or `none`

#### `get-company-rating (assessor principal) (company principal)`
- Gets specific company's rating for an assessor
- **Returns**: rating data or `none`

#### `is-authorized-company (company principal)`
- Checks if company is authorized
- **Returns**: boolean

#### `get-assessment (assessment-id uint)`
- Retrieves assessment details by ID
- **Returns**: assessment data or `none`

#### `get-success-rate (assessor principal)`
- Calculates assessor success rate percentage
- **Returns**: success rate (0-100) or `none`

#### `get-total-assessors ()`
- Returns total number of registered assessors
- **Returns**: uint

#### `get-admin ()`
- Returns current contract administrator
- **Returns**: principal

### Credibility Score Calculation

The credibility score is automatically calculated based on:

1. **Base Score**: Success rate percentage (0-100)
2. **Experience Bonus**:
   - 100+ assessments: +20 points
   - 50+ assessments: +15 points
   - 20+ assessments: +10 points
   - 10+ assessments: +5 points
   - <10 assessments: +0 points

Maximum possible score: 100

## Deployment Guide

### Development (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy contract:
```clarity
::deploy_contracts
```

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`
2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`
2. Thoroughly test on testnet first
3. Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

## Testing

Run the complete test suite:

```bash
# Run all tests
npm test

# Run tests with coverage report
npm run test:report

# Watch mode for development
npm run test:watch
```

## Security Considerations

### Access Controls
- Only contract admin can register insurance companies
- Only authorized companies can rate assessors and record assessments
- Only contract admin can deactivate assessors and update admin privileges

### Data Validation
- Score validation (0-100 range)
- Input parameter validation for all functions
- Duplicate registration prevention
- Authorization checks for all sensitive operations

### Transparency Features
- Complete assessment history is recorded on-chain
- Public access to assessor profiles and statistics
- Immutable record of all ratings and outcomes

### Best Practices
- Always verify company authorization before accepting ratings
- Regularly monitor assessor performance metrics
- Implement additional off-chain verification for critical assessments
- Consider implementing time-based score decay for inactive assessors

## Error Codes

- `u401`: Unauthorized access
- `u404`: Resource not found
- `u400`: Invalid score value
- `u409`: Resource already exists
- `u422`: Invalid parameters

## Contributing

1. Fork the repository
2. Create a feature branch
3. Add comprehensive tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## License

This project is open source. Please refer to the license file for specific terms and conditions.

## Support

For technical support or questions about the InsuranceAssessor contract, please create an issue in the project repository.