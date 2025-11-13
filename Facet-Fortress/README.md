# Certified Diamond Registry Contract

## Overview

The Certified Diamond Registry is a blockchain-based smart contract system for managing authenticated diamonds backed by digital certificates. This contract provides a secure framework for diamond certification, ownership tracking, and registry management on the Stacks blockchain.

## Features

- Certificate-based diamond ownership representation
- Secure transfer and delegation mechanisms
- Verified appraiser system for diamond authentication
- Physical diamond vault registration and tracking
- Administrative controls for registry management
- Emergency recovery procedures

## Contract Information

- **Certificate Name**: Certified Diamond
- **Certificate Code**: CDIAM
- **Precision**: 8 decimal places
- **Language**: Clarity (Stacks blockchain)

## Core Functionality

### Certificate Management

#### Issue Certificates
Creates new diamond certificates and assigns them to a receiver. Only verified appraisers can issue certificates.

```clarity
(issue-certificates (receiver principal) (quantity uint) (vault-id uint))
```

#### Redeem Certificates
Burns certificates from the caller's holdings, reducing total supply.

```clarity
(redeem-certificates (quantity uint))
```

### Transfer Operations

#### Send Certificates
Direct transfer of certificates from sender to receiver.

```clarity
(send-certificates (quantity uint) (receiver principal) (note (optional (buff 34))))
```

#### Delegate Transfer
Allows an authorized delegate to transfer certificates on behalf of the holder.

```clarity
(delegate-transfer (holder principal) (receiver principal) (quantity uint))
```

#### Grant Permission
Authorize another principal to transfer certificates on your behalf.

```clarity
(grant-permission (delegate principal) (quantity uint))
```

### Diamond Vault Management

#### Register Diamond
Records physical diamond details in the blockchain vault system. Only verified appraisers can register diamonds.

```clarity
(register-diamond 
  (carat uint) 
  (clarity uint) 
  (vault-location (string-ascii 100))
  (appraiser principal)
  (authenticity-proof (buff 32))
)
```

## Read-Only Functions

### Certificate Information
- `get-certificate-name`: Returns the certificate name
- `get-certificate-code`: Returns the certificate code
- `get-certificate-precision`: Returns decimal precision
- `get-total-certificates`: Returns total certificates in circulation

### Holdings and Permissions
- `get-holdings (owner principal)`: Returns certificate balance for an address
- `get-permission (holder principal) (delegate principal)`: Returns delegation allowance

### Vault Information
- `get-diamond-details (vault-id uint)`: Returns diamond specifications for a vault ID
- `get-vault-count`: Returns total number of registered diamond vaults

### Registry Status
- `is-registry-locked`: Returns whether the registry is locked

## Administrative Functions

### Access Control
- `authorize-appraiser (appraiser principal)`: Grants appraiser privileges
- `revoke-appraiser (appraiser principal)`: Removes appraiser privileges

### Registry Control
- `set-registry-lock (locked bool)`: Locks or unlocks the registry
- `set-issuance-status (active bool)`: Enables or disables certificate issuance
- `set-redemption-status (active bool)`: Enables or disables certificate redemption

### Emergency Operations
- `emergency-recovery (source principal) (destination principal) (quantity uint)`: Allows admin to move certificates during emergency (requires registry to be locked)

## Error Codes

- `u200`: Admin-only function
- `u201`: Not certificate holder
- `u202`: Insufficient certificates
- `u203`: Certificate not found
- `u204`: Invalid quantity
- `u205`: Registry locked
- `u206`: Unauthorized access
- `u207`: Invalid receiver
- `u208`: Invalid parameter

## Security Features

### Protected Addresses
The contract prevents transfers to:
- Contract address itself
- Burn address (SP000000000000000000002Q6VF78)

### Quantity Validation
All quantities must be:
- Greater than zero
- Less than or equal to maximum value (u340282366920938463463374607431768211455)

### Role-Based Access
- **Registry Admin**: Full control over registry settings and emergency functions
- **Verified Appraisers**: Can issue certificates and register diamonds
- **Certificate Holders**: Can transfer and delegate their certificates

## Data Structures

### Diamond Vault Record
```clarity
{
  carat: uint,
  clarity: uint,
  vault-location: (string-ascii 100),
  appraiser: principal,
  authenticity-proof: (buff 32)
}
```

## Usage Guidelines

### For Certificate Holders
1. Check your holdings using `get-holdings`
2. Transfer certificates using `send-certificates`
3. Grant transfer permissions using `grant-permission`
4. Redeem certificates when redemption is active

### For Appraisers
1. Must be authorized by registry admin
2. Register diamonds using `register-diamond`
3. Issue certificates tied to vault IDs
4. Maintain 32-byte authenticity proofs

### For Administrators
1. Manage appraiser authorization
2. Control registry lock status
3. Toggle issuance and redemption
4. Execute emergency recovery when necessary

## Deployment Notes

- The contract deployer becomes the registry admin
- Registry starts unlocked with issuance and redemption active
- No certificates exist at deployment
- Appraiser list starts empty (admin has implicit appraiser rights)

## Best Practices

1. Always verify registry status before operations
2. Maintain off-chain records of authenticity proofs
3. Use detailed vault location descriptions
4. Implement multi-signature controls for admin operations
5. Regular audits of certificate holdings and vault records
6. Emergency procedures should be documented and tested.