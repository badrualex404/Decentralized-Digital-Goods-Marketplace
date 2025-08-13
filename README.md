# 🎨 Decentralized Digital Goods Marketplace

A comprehensive smart contract for selling digital goods as NFTs with built-in royalty distribution and licensing capabilities.

## 🌟 Features

- 🎵 **Digital Asset Creation**: Mint music, art, documents, and other digital content as NFTs
- 💰 **Royalty Distribution**: Automatic royalty splits to multiple recipients
- 📜 **Licensing System**: Grant usage licenses with customizable terms and expiration
- 🏪 **Marketplace Functions**: List, purchase, and transfer digital goods
- 💎 **Collection Management**: Track user collections and ownership history
- 🔧 **Platform Fees**: Configurable platform fees for marketplace operations
- ⭐ **Rating & Reputation System**: Verified buyer ratings and reviews for digital goods

## 🚀 Getting Started

### Prerequisites
- Clarinet installed
- Stacks wallet for testing

### Installation

```bash
clarinet new digital-goods-marketplace
cd digital-goods-marketplace
```

Copy the contract code into `contracts/Decentralized-Digital-Goods.clar`

## 📖 Usage

### Creating Digital Goods

```clarity
(contract-call? .Decentralized-Digital-Goods create-digital-good
  "My Digital Art"           ;; title
  "image/png"               ;; content-type
  "abc123hash..."           ;; content-hash
  u500                      ;; 5% royalty
  "Personal use only"       ;; license terms
  u1000000                  ;; price in microSTX
  (list {recipient: 'SP123..., percentage: u500}) ;; royalty splits
)
```

### Purchasing Digital Goods

```clarity
(contract-call? .Decentralized-Digital-Goods purchase-digital-good u1)
```

### Setting Items for Sale

```clarity
(contract-call? .Decentralized-Digital-Goods set-for-sale u1 u2000000)
```

### Granting Licenses

```clarity
(contract-call? .Decentralized-Digital-Goods grant-license
  u1                        ;; token-id
  'SP456...                 ;; license holder
  "commercial"              ;; license type
  (some u1000)             ;; expires at block
  "Commercial usage allowed" ;; terms
)
```

### Rating Digital Goods

```clarity
;; Only verified purchasers can rate
(contract-call? .Rating-System rate-digital-good
  u1                        ;; token-id
  u5                        ;; rating (1-5 stars)
  "Amazing digital art!"    ;; review text
)
```

### Checking Ratings

```clarity
;; Get overall rating for a digital good
(contract-call? .Rating-System get-token-rating u1)

;; Check if user has purchased (required for rating)
(contract-call? .Rating-System has-purchased u1 'SP123...)
```

## 🔍 Read-Only Functions

- `get-good-metadata`: Get digital good information
- `get-good-pricing`: Get pricing and sale status
- `get-user-collection`: Get user's owned tokens
- `get-royalty-recipients`: Get royalty distribution info
- `get-license-info`: Check license details
- `get-owner`: Get current owner of a token

## 🛡️ Security Features

- Owner-only functions for sensitive operations
- Royalty percentage limits (max 50%)
- Platform fee limits (max 10%)
- Transfer validation and authorization checks

## 💡 Smart Contract Architecture

The contract uses several key data structures:
- **NFT Storage**: Core digital good tokens
- **Metadata Maps**: Store content information and creator details
- **Pricing Maps**: Handle marketplace pricing and sale status
- **Royalty Maps**: Manage automatic royalty distribution
- **License Maps**: Track usage rights and permissions

## 🎯 Use Cases

- 🎨 **Digital Art Marketplace**: Sell artwork with artist royalties
- 🎵 **Music Distribution**: Distribute music with automatic splits
- 📚 **Document Licensing**: License documents with usage terms
- 🎮 **Game Asset Trading**: Trade in-game items and assets
- 📸 **Photography Sales**: Sell photos with licensing options

## 🔧 Configuration

Platform fees start at 2.5% and can be adjusted by the contract owner. Royalty percentages are capped at 50% to ensure fair pricing.

## 🤝 Contributing

Feel free to submit issues and enhancement requests!

## 📄 License

This project is open source and available under the MIT License.
```

**Git Commit Message:**
```
feat: implement decentralized digital goods marketplace with NFT minting, royalty distribution, and licensing system
```

**GitHub Pull Request Title:**
```
🎨 Add Decentralized Digital Goods Marketplace Smart Contract
```

**GitHub Pull Request Description:**
```
## 🎯 Summary
This PR introduces a comprehensive smart contract for a decentralized digital goods marketplace that enables users to mint, sell, and license digital content as NFTs.

## ✨ Features Added
- **NFT Minting System**: Create digital goods (music, art, documents) as unique tokens
- **Marketplace Functions**: List items for sale, purchase, and transfer ownership
- **Royalty Distribution**: Automatic royalty splits to multiple recipients on each sale
- **Licensing System**: Grant usage licenses with customizable terms and expiration dates
