# Inventory Transaction System

## Status: Fully Implemented

## Overview
`InventoryTransactionManager` (`scripts/management/inventory_transaction_manager.gd`) records an append-only audit trail (`TXN-000001+`) for every inventory change executed through `InventoryManager`.

## Supported Transaction Types (11)
`STOCK_INITIALIZED`, `PURCHASE_ORDER_CREATED`, `DELIVERY_RECEIVED`, `STOCK_ADJUSTED`, `STOCK_RESERVED`, `STOCK_RELEASED`, `ORDER_FULFILLED`, `STOCK_DAMAGED`, `STOCK_EXPIRED`, `STOCK_RETURNED`, `STOCK_CORRECTED`.

## Accounting Guarantees
- Available stock is always computed as `max(0, total_stock - reserved_stock)`.
- Negative stock additions and deductions exceeding available stock are rejected and increment `InventoryManager.negative_stock_errors`.
- Every stock addition, reservation, release, fulfillment deduction, damage write-off, and expiration event emits a typed `InventoryTransactionData` entry stamped with `TimeManager.current_day` and `TimeManager.current_minute`.
- Transactions can be filtered by `item_id`, `transaction_type`, `responsible_actor`, and `game_day`.
