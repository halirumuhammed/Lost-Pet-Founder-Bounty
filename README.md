# Lost Pet Founder Bounty Smart Contract

A robust Clarity smart contract for the Stacks blockchain that enables users to post lost pets with bounties and allows finders to claim rewards for locating them.

## Overview

This smart contract implements a decentralized lost pet bounty system where:
- **Pet Owners** can post lost pets with reward amounts
- **Finders** can report discovered pets
- **Verified Finders** can claim bounties and withdraw rewards
- All transactions are transparent and immutable on the blockchain

## Features

✅ **Post Lost Pets** - Register lost pets with bounty amounts  
✅ **Report Findings** - Finders can report discovering lost pets  
✅ **Claim Bounties** - Verified finders receive rewards  
✅ **Withdraw Funds** - Claim and withdraw bounty rewards  
✅ **Status Tracking** - Pets progress through lost → found → claimed states  
✅ **Balance Management** - Track user balances and transactions  
✅ **Error Handling** - Comprehensive validation and error codes  
✅ **Access Control** - Only authorized users can perform actions  

## Contract Functions

### Public Functions

#### `post-lost-pet(name: (string-ascii 50), description: (string-ascii 256), bounty: uint)`
Posts a new lost pet with a bounty reward.

**Parameters:**
- `name`: Pet name (max 50 characters)
- `description`: Pet description (max 256 characters)
- `bounty`: Reward amount in microSTX

**Returns:** Pet ID (uint)

**Errors:**
- `ERR_INVALID_BOUNTY` (101): Bounty must be greater than 0

---

#### `report-found-pet(pet-id: uint, location: (string-ascii 100))`
Reports finding a lost pet.

**Parameters:**
- `pet-id`: ID of the lost pet
- `location`: Location where pet was found (max 100 characters)

**Returns:** Boolean (true on success)

**Errors:**
- `ERR_PET_NOT_FOUND` (102): Pet ID doesn't exist
- `ERR_PET_ALREADY_FOUND` (103): Pet already reported as found
- `ERR_INVALID_LOCATION` (104): Location string is empty

---

#### `claim-bounty(pet-id: uint)`
Claims the bounty for a found pet.

**Parameters:**
- `pet-id`: ID of the found pet

**Returns:** Boolean (true on success)

**Errors:**
- `ERR_PET_NOT_FOUND` (102): Pet ID doesn't exist
- `ERR_PET_NOT_FOUND_STATUS` (105): Pet hasn't been reported as found
- `ERR_BOUNTY_ALREADY_CLAIMED` (106): Bounty already claimed
- `ERR_UNAUTHORIZED` (107): Only the finder can claim

---

#### `withdraw-bounty(amount: uint)`
Withdraws claimed bounty rewards to user's wallet.

**Parameters:**
- `amount`: Amount to withdraw in microSTX

**Returns:** Boolean (true on success)

**Errors:**
- `ERR_INSUFFICIENT_BALANCE` (108): User doesn't have enough balance
- `ERR_INVALID_AMOUNT` (109): Amount must be greater than 0

---

### Read-Only Functions

#### `get-pet(pet-id: uint)`
Retrieves pet details.

**Returns:** 
\`\`\`
{
  owner: principal,
  name: (string-ascii 50),
  description: (string-ascii 256),
  bounty: uint,
  status: (string-ascii 10),
  finder: (optional principal),
  found-location: (optional (string-ascii 100))
}
\`\`\`

---

#### `get-user-balance(user: principal)`
Gets the user's claimable bounty balance.

**Returns:** uint (balance in microSTX)

---

#### `get-claim-info(pet-id: uint)`
Retrieves claim information for a pet.

**Returns:**
\`\`\`
{
  claimed: bool,
  claimer: (optional principal),
  claim-timestamp: (optional uint)
}
\`\`\`

---

#### `get-pet-count()`
Gets the total number of pets posted.

**Returns:** uint

---

## Data Structures

### Pets Map
\`\`\`
{
  owner: principal,
  name: (string-ascii 50),
  description: (string-ascii 256),
  bounty: uint,
  status: (string-ascii 10),
  finder: (optional principal),
  found-location: (optional (string-ascii 100))
}
\`\`\`

**Status Values:**
- `"lost"` - Pet is lost
- `"found"` - Pet has been reported as found
- `"claimed"` - Bounty has been claimed

### Balances Map
Tracks user balances: `{ user-principal: balance-in-microSTX }`

### Claims Map
Tracks claim information: `{ pet-id: { claimed: bool, claimer: principal, timestamp: uint } }`

## Error Codes

| Code | Error | Description |
|------|-------|-------------|
| 101 | `ERR_INVALID_BOUNTY` | Bounty amount must be greater than 0 |
| 102 | `ERR_PET_NOT_FOUND` | Pet ID doesn't exist in contract |
| 103 | `ERR_PET_ALREADY_FOUND` | Pet already reported as found |
| 104 | `ERR_INVALID_LOCATION` | Location string is empty or invalid |
| 105 | `ERR_PET_NOT_FOUND_STATUS` | Pet hasn't been reported as found yet |
| 106 | `ERR_BOUNTY_ALREADY_CLAIMED` | Bounty for this pet already claimed |
| 107 | `ERR_UNAUTHORIZED` | Only the finder can claim this bounty |
| 108 | `ERR_INSUFFICIENT_BALANCE` | User doesn't have enough balance to withdraw |
| 109 | `ERR_INVALID_AMOUNT` | Withdrawal amount must be greater than 0 |

## Usage Example

### Step 1: Post a Lost Pet
```clarity
(contract-call? .lost-pet-bounty post-lost-pet
  "Fluffy"
  "Golden Retriever, 2 years old, last seen near Central Park"
  u1000000)  ;; 1 STX in microSTX
