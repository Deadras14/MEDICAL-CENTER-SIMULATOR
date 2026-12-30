# Inventory Data Architecture

## Status: Fully Implemented

## Authoritative Design
`InventoryManager` (`scripts/management/inventory_manager.gd`) is the single authoritative owner of all item SKUs, stock balances, reservations, batches, storage occupancy, and transactions. UI screens, suppliers, and pharmacist tasks read from and mutate stock exclusively through `InventoryManager`.

> All product names, brands, categories, costs (`₱`), and shelf lives are strictly fictional entertainment gameplay data.

## Core Data Models (`scripts/data/`)
- **`InventoryItemData`** (`inventory_item_data.gd`): Permanent SKU (`PHR-000001+`), display name, fictional brand, 9 item categories, 5 storage classes, `total_stock`, `reserved_stock`, `get_available_stock() = max(0, total - reserved)`, min/preferred/max/reorder thresholds, purchase cost & estimated value (`₱`), expiration tracking flag, and default shelf life (in-game days).
- **`InventoryBatchData`** (`inventory_batch_data.gd`): Batch ID (`BCH-000001+`), linked `item_id`, `purchase_order_id`, received/remaining/reserved quantities, in-game `received_day` & `expiration_day`, `location_id`, and 7 lifecycle statuses (`AVAILABLE`, `RESERVED`, `LOW_STOCK`, `EXPIRED`, `DAMAGED`, `QUARANTINED`, `DEPLETED`).
- **`InventoryTransactionData`** (`inventory_transaction_data.gd`): Immutable audit entry (`TXN-000001+`) recording every balance mutation with 11 transaction types, previous/new balances, in-game day/minute, reference ID, actor, and reason.

## Fictional Starter Catalog (`resources/inventory/default_stock/pharmacy_catalog_defaults.gd`)
Includes 12 invented starter items (`PHR-000001` through `PHR-000012`): Basic Care Pack A, Basic Care Pack B, Comfort Pack Blue, Hygiene Kit, Dental Care Kit, Clinic Supply Kit, Diagnostic Supply Pack, Patient Support Pack, General Medical Supply Box, Dressing Supply Pack, Cold-Storage Sample Pack, and Dispensing Bag Bundle.
