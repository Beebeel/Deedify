# Deedify: Tokenized Deed Registry Contract

A blockchain-based property registry smart contract built on Stacks/Clarity that enables secure property registration, listing, purchasing, and escrow transactions with notary approval.

## Overview

Deedify provides a decentralized platform for managing property deeds on the blockchain. It supports direct purchases and escrow-based transactions that require notary approval, ensuring secure and transparent property transfers.

## Features

- **Property Registration**: Register properties with unique IDs, descriptions, and valuations
- **Marketplace**: List properties for sale and delist them as needed
- **Direct Purchase**: Buy properties instantly with STX tokens
- **Escrow System**: Secure escrow transactions requiring notary approval
- **Notary Management**: Admin-controlled notary authorization system
- **Read-Only Queries**: Public access to property, escrow, and notary information

## Contract Functions

### Public Functions

#### Property Management

**`register`**
```clarity
(register (id (string-ascii 36)) (details (string-utf8 200)) (value uint))
```
Register a new property with a unique ID, details, and initial value.

**`list-for-sale`**
```clarity
(list-for-sale (id (string-ascii 36)) (price uint))
```
List your property for sale at a specified price. Only the owner can list their property.

**`delist`**
```clarity
(delist (id (string-ascii 36)))
```
Remove your property from sale listings. Only the owner can delist their property.

#### Purchase Functions

**`buy`**
```clarity
(buy (id (string-ascii 36)))
```
Purchase a property directly. Transfers STX from buyer to seller and updates ownership immediately.

**`escrow-buy`**
```clarity
(escrow-buy (id (string-ascii 36)))
```
Initiate an escrow purchase. Transfers STX to contract and awaits notary approval before completing the transfer.

**`cancel-escrow`**
```clarity
(cancel-escrow (id (string-ascii 36)))
```
Cancel an escrow transaction. Can be called by either buyer or seller. Refunds the buyer.

**`approve-transfer`**
```clarity
(approve-transfer (id (string-ascii 36)))
```
Complete an escrow transaction (notary only). Transfers funds to seller and updates property ownership.

#### Admin Functions

**`add-notary`**
```clarity
(add-notary (notary-address principal))
```
Add a new notary (admin only).

**`deactivate-notary`**
```clarity
(deactivate-notary (notary-address principal))
```
Deactivate an existing notary (admin only).

**`transfer-admin`**
```clarity
(transfer-admin (new-admin principal))
```
Transfer admin role to a new address (admin only).

### Read-Only Functions

**`get-property`**
```clarity
(get-property (id (string-ascii 36)))
```
Returns property information: owner, details, value, for-sale status, and price.

**`get-escrow`**
```clarity
(get-escrow (id (string-ascii 36)))
```
Returns escrow information: buyer, seller, amount, and approval status.

**`is-notary`**
```clarity
(is-notary (address principal))
```
Check if an address is an active notary.

**`get-admin`**
```clarity
(get-admin)
```
Returns the current admin address.

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u101 | ERR-NOT-FOUND | Resource not found |
| u102 | ERR-NOT-OWNER | Caller is not the owner |
| u103 | ERR-NOT-AUTHORIZED | Caller is not authorized |
| u104 | ERR-NOT-FOR-SALE | Property is not listed for sale |
| u105 | ERR-ALREADY-EXISTS | Property ID already exists |
| u106 | ERR-INVALID-PRICE | Price must be greater than zero |
| u107 | - | Invalid property ID |
| u108 | - | Invalid property details |
| u109 | - | Invalid property value |
| u110 | - | Escrow already exists |
| u111 | - | Invalid principal address |

## Usage Example

### Register a Property
```clarity
(contract-call? .deedify register "550e8400-e29b-41d4-a716-446655440000" u"123 Main St, 3BR/2BA" u1000000)
```

### List for Sale
```clarity
(contract-call? .deedify list-for-sale "550e8400-e29b-41d4-a716-446655440000" u1200000)
```

### Direct Purchase
```clarity
(contract-call? .deedify buy "550e8400-e29b-41d4-a716-446655440000")
```

### Escrow Purchase
```clarity
;; Buyer initiates escrow
(contract-call? .deedify escrow-buy "550e8400-e29b-41d4-a716-446655440000")

;; Notary approves transfer
(contract-call? .deedify approve-transfer "550e8400-e29b-41d4-a716-446655440000")
```

## Security Considerations

- Property IDs must be unique and non-empty
- Only property owners can list/delist their properties
- Buyers cannot purchase their own properties
- Escrow transactions require notary approval for completion
- Only the admin can manage notaries
- Both buyers and sellers can cancel escrow transactions
- All STX transfers are atomic and secure

## Data Structures

### Properties Map
```clarity
{
  owner: principal,
  details: (string-utf8 200),
  value: uint,
  for-sale: bool,
  price: uint
}
```

### Escrows Map
```clarity
{
  buyer: principal,
  seller: principal,
  amount: uint,
  approved: bool
}
```

### Notaries Map
```clarity
{
  active: bool
}
```
