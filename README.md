# 📦 Decentralized Warehouse Inventory Tracker

A Clarity smart contract for tracking inventory across multiple warehouses with decentralized ownership and transfer capabilities.

## 🌟 Features

- **📋 Item Management**: Create and track items with detailed metadata
- **🏭 Multi-Warehouse Support**: Manage inventory across different warehouse locations
- **🔄 Inventory Operations**: Add, remove, and transfer inventory between warehouses
- **👥 Operator Authorization**: Authorize operators to manage warehouse inventory
- **📊 Complete History**: Track all inventory movements with timestamps and notes
- **🔐 Secure Transfers**: Safe item transfers between warehouses with validation

## 🚀 Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Stacks wallet for deployment

### Installation

1. Clone the repository
2. Navigate to the project directory
3. Run `clarinet check` to verify the contract

## 📖 Usage

### Core Functions

#### 🎯 Create Item
```clarity
(create-item "Laptop" "Dell XPS 13" u10)
```
Creates a new item with initial quantity in your warehouse.

#### ➕ Add Inventory
```clarity
(add-inventory u1 u5 (some "Restocked from supplier"))
```
Adds quantity to existing item inventory.

#### ➖ Remove Inventory
```clarity
(remove-inventory u1 u3 (some "Sold to customer"))
```
Removes quantity from warehouse inventory.

#### 🔄 Transfer Inventory
```clarity
(transfer-inventory u1 u2 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 (some "Transfer to partner warehouse"))
```
Transfers inventory between warehouses.

#### 👤 Authorize Operator
```clarity
(authorize-operator 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```
Authorizes an operator to manage your warehouse inventory.

#### 🚫 Revoke Operator
```clarity
(revoke-operator 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```
Revokes operator authorization.

### 🔍 Read Functions

#### 📋 Get Item Details
```clarity
(get-item u1)
```
Returns complete item information including name, description, total quantity, and timestamps.

#### 📊 Get Warehouse Inventory
```clarity
(get-warehouse-inventory 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 u1)
```
Returns inventory quantity for specific item at specific warehouse.

#### 📈 Get Item History
```clarity
(get-item-history u1 u3)
```
Returns specific history entry for an item.

#### 📝 Get History Count
```clarity
(get-item-history-count u1)
```
Returns total number of history entries for an item.

#### ✅ Check Authorization
```clarity
(is-authorized-operator 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 'SP3FBR2AGK5H9QBDH3EEN6DF8EK8JY7RX8QJ5SVTE)
```
Checks if an operator is authorized for a warehouse.

### 🛠️ Operator Functions

Authorized operators can perform inventory operations on behalf of warehouses:

- `operator-add-inventory` - Add inventory to authorized warehouse
- `operator-remove-inventory` - Remove inventory from authorized warehouse

## 🔧 Contract Details

### 📊 Data Structures

- **Items**: Core item information with metadata and quantities
- **Warehouse Inventory**: Tracks quantity per warehouse per item
- **Item History**: Complete audit trail of all inventory movements
- **Operator Authorization**: Manages warehouse operator permissions

### 🛡️ Security Features

- Ownership validation for all operations
- Quantity validation (prevents negative inventory)
- Transfer validation (prevents self-transfers)
- Operator authorization checks
- Complete audit trail

### 🚨 Error Codes

- `u100`: Unauthorized
- `u101`: Item not found
- `u102`: Insufficient quantity
- `u103`: Invalid quantity
- `u104`: Already exists
- `u105`: Invalid transfer

## 🧪 Testing

Run the test suite:
```bash
clarinet test
```

## 📄 License

This project is licensed under the MIT License.

## 🤝 Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## 📞 Support

For questions or support, please open an issue in the GitHub repository.
