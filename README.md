
## Overview

This smart contract provides an immutable ledger for recording and verifying the movement of critical medical supplies. Each shipment is tracked from origin to destination, with timestamps, handler verification, and status updates recorded on-chain.

## Core Functionality

### Supply Registration
- Register new medical supplies with batch numbers, expiration dates, and quantities
- Record manufacturer details and certification information
- Track inventory levels across multiple warehouse locations

### Shipment Tracking
- Create shipment records when supplies leave warehouse facilities
- Update shipment status at each checkpoint in the delivery chain
- Record temperature and handling conditions for sensitive medications
- Capture delivery confirmation with recipient signatures

### Warehouse Management
- Register authorized warehouse locations
- Track inbound and outbound inventory movements
- Monitor storage conditions and compliance requirements
- Generate audit trails for regulatory reporting

### Clinic Verification
- Register authorized clinic endpoints
- Confirm receipt of supplies with timestamp verification
- Report discrepancies in quantity or condition
- Maintain historical delivery records for compliance

## Data Structures

The contract maintains several key data maps:
- **supplies**: Medical supply details including batch info and expiration
- **warehouses**: Authorized storage facilities with location data
- **clinics**: Registered healthcare delivery endpoints
- **shipments**: Active and historical delivery records
- **handlers**: Authorized personnel who can update shipment status

## Security Features

- Role-based access control for supply registration
- Multi-signature verification for high-value shipments
- Immutable audit trail for regulatory compliance
- Temperature breach alerts for sensitive medications

## Usage

### Registering a Supply
Authorized warehouse managers can register new medical supplies by providing batch number, quantity, expiration date, and manufacturer details.

### Creating a Shipment
When supplies are dispatched, a shipment record is created linking the supply batch to the destination clinic with expected delivery timeframe.

### Updating Shipment Status
Authorized handlers update shipment status at checkpoints: in-transit, at-depot, out-for-delivery, delivered.

### Confirming Delivery
Clinic staff confirm receipt of supplies, validating quantities and recording any discrepancies.

## Technical Requirements

- Clarinet CLI for development and testing
- Clarity smart contract language
- Stacks blockchain for deployment

## Project Structure

```
medical-supply-chain/
├── contracts/
│   └── supply-chain.clar
├── tests/
├── settings/
├── docs/
├── Clarinet.toml
├── package.json
└── README.md
```

## Compliance

This system supports regulatory compliance requirements including:
- Drug Supply Chain Security Act (DSCSA)
- Good Distribution Practice (GDP)
- Chain of custody documentation
- Temperature monitoring for cold chain medications

## Benefits

- **Transparency**: All stakeholders can verify supply chain integrity
- **Accountability**: Immutable records prevent tampering or fraud
- **Efficiency**: Real-time tracking reduces delays and lost shipments
- **Compliance**: Automated audit trails simplify regulatory reporting
- **Trust**: Blockchain verification builds confidence across the network
