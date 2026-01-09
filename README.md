A blockchain-based solution that puts patients in complete control of their medical records. This platform allows individuals to securely own, manage, and selectively share their healthcare data through smart contracts on the Stacks blockchain.

## Overview

The Healthcare Data Ownership Platform empowers patients by giving them true ownership of their medical information. Healthcare providers can only access patient records with explicit, cryptographically-verified consent. Patients can grant or revoke access at any time, maintain a complete audit trail of who accessed their data, and even monetize their anonymized health information for research purposes.

## Core Features

### Patient Record Management
- Create and store encrypted medical record references on-chain
- Update record metadata and access policies
- Maintain complete ownership and control over personal health data

### Access Control System
- Grant temporary or permanent access to healthcare providers
- Revoke access instantly when needed
- Set expiration dates for time-limited data sharing
- Track all access requests and permissions

### Audit Trail
- Immutable log of all data access events
- Timestamp and provider information for every access
- Transparency for patients to see exactly who viewed their records

### Provider Registration
- Healthcare providers register with verified credentials
- Patients can verify provider legitimacy before sharing data
- Reputation system based on access history

### Data Monetization (Optional)
- Patients can opt-in to share anonymized data for research
- Receive compensation for contributing to medical studies
- Full control over what data types are shared

## Smart Contract Architecture

The system uses a single comprehensive smart contract that handles:
- Patient record registration and management
- Healthcare provider registration and verification
- Access permission management (grant/revoke)
- Audit logging for all data interactions
- Consent tracking and validation

## Security Model

- Patients are the only principals who can grant access to their records
- All access requires explicit on-chain permission
- Access can be revoked at any time by the patient
- Complete transparency through public audit trails
- No actual medical data stored on-chain (only encrypted references and metadata)

## Use Cases

1. **Emergency Access**: Pre-authorize emergency contacts or specific hospitals for critical situations
2. **Second Opinions**: Temporarily share records with specialists for consultations
3. **Research Participation**: Contribute anonymized data to medical studies while maintaining privacy
4. **Provider Switching**: Seamlessly transfer records when changing healthcare providers
5. **Family Health History**: Share relevant health information with family members

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm

### Installation

```bash
npm install
```

### Running Tests

```bash
clarinet test
```

### Checking Contracts

```bash
clarinet check
```

## Technical Details

### Data Structure
- Patient records contain: record-id, patient-principal, metadata hash, creation timestamp
- Access permissions contain: patient, provider, expiration, access-type
- Audit logs contain: record-id, accessor, timestamp, action-type

### Access Types
- `read-only`: View medical records
- `read-write`: View and add notes/updates
- `emergency`: Unlimited access for critical care

## Privacy Considerations

This platform stores only cryptographic hashes and references on-chain. Actual medical data remains encrypted off-chain in secure storage systems (IPFS, secure databases, etc.). The blockchain serves as the access control and audit layer, not the data storage layer.

## License

MIT

## Contributing

This is a demonstration project showcasing blockchain-based healthcare data management concepts.
