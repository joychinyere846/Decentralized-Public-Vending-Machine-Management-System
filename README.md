# Decentralized Public Vending Machine Management System

A comprehensive blockchain-based system for managing public vending machines using Clarity smart contracts on the Stacks blockchain.

## System Overview

This system provides decentralized management of public vending machines through five interconnected smart contracts:

### 1. Vending Machine Permit Tracking Contract (`vending-permits.clar`)
- Issues and manages permits for food, beverage, and product vending machines
- Tracks permit status, expiration dates, and operator information
- Handles permit renewals and revocations

### 2. Product Safety Compliance Contract (`product-safety.clar`)
- Ensures vended food items meet health department standards
- Tracks expiration dates and safety certifications
- Manages compliance violations and corrective actions

### 3. Revenue Collection Coordination Contract (`revenue-collection.clar`)
- Manages tax collection and permit fees from vending machine operators
- Tracks payment history and outstanding balances
- Handles automated fee calculations

### 4. Location Approval and Zoning Contract (`location-zoning.clar`)
- Coordinates placement of vending machines in appropriate public locations
- Manages zoning compliance and location restrictions
- Tracks approved locations and capacity limits

### 5. Maintenance and Restocking Contract (`maintenance-tracking.clar`)
- Tracks cleaning schedules and inventory management
- Manages maintenance requests and completion records
- Monitors restocking activities and inventory levels

## Key Features

- **Decentralized Governance**: No single point of failure or control
- **Transparent Operations**: All transactions and records on-chain
- **Automated Compliance**: Smart contract enforcement of regulations
- **Efficient Revenue Collection**: Automated tax and fee processing
- **Comprehensive Tracking**: Complete audit trail for all activities

## Contract Architecture

Each contract operates independently while maintaining data consistency through standardized data structures and validation rules.

### Data Types

- **Permit Records**: Unique identifiers, operator details, machine types, status
- **Safety Records**: Product information, expiration tracking, compliance status
- **Revenue Records**: Payment history, tax calculations, fee structures
- **Location Records**: Coordinates, zoning information, capacity limits
- **Maintenance Records**: Schedule tracking, completion status, inventory levels

## Getting Started

### Prerequisites

- Clarinet CLI installed
- Node.js and npm for testing
- Basic understanding of Clarity smart contracts

### Installation

1. Clone the repository
2. Install dependencies: `npm install`
3. Run tests: `npm test`
4. Deploy contracts: `clarinet deploy`

### Testing

The system includes comprehensive tests using Vitest:

\`\`\`bash
npm test
\`\`\`

Tests cover:
- Contract deployment and initialization
- Permit issuance and management
- Safety compliance tracking
- Revenue collection and calculations
- Location approval workflows
- Maintenance scheduling and tracking

## Usage Examples

### Issuing a Vending Machine Permit

\`\`\`clarity
(contract-call? .vending-permits issue-permit
"OPERATOR123"
"beverage"
u1000
u365)
\`\`\`

### Recording Safety Compliance

\`\`\`clarity
(contract-call? .product-safety record-compliance
u1
"PROD001"
u1735689600
"health-dept-cert-123")
\`\`\`

### Processing Revenue Collection

\`\`\`clarity
(contract-call? .revenue-collection process-payment
u1
u500
"monthly-permit-fee")
\`\`\`

## Security Considerations

- All contracts include proper access controls
- Input validation prevents malicious data entry
- State changes are atomic and reversible where appropriate
- Emergency pause functionality for critical situations

## Contributing

Please read the PR-DETAILS.md file for contribution guidelines and development workflow.

## License

This project is licensed under the MIT License.

