# Inventory Persistence

## Status: Fully Implemented

## Offline JSON Files (`user://medical_center_data/`)
All 10 Phase 6 files are written atomically via `.tmp` + `.bak` backup rotation by `PharmacyManager.save_all_pharmacy_data()` and restored by `PharmacyManager.load_all_pharmacy_data()` (wired into `RHUMainController` save/load):
1. `inventory_items.json` — Catalog items & monotonic `next_sku_number`
2. `inventory_batches.json` — Batches, expiration days, statuses & `next_batch_number`
3. `inventory_transactions.json` — Append-only transaction ledger & `next_tx_number`
4. `stock_locations.json` — Storage locations & capacities
5. `stock_alerts.json` — Active deduplicated alerts
6. `suppliers.json` — Fictional supplier catalog
7. `purchase_orders.json` — Purchase orders & statuses
8. `deliveries.json` — Scheduled/arrived/completed deliveries
9. `pharmacy_service_orders.json` — Patient service orders & handover flags
10. `pharmacy_statistics.json` — Derived pharmacy metrics snapshot

## Recovery & Integrity Guarantees
- On load, `InventoryManager.recalculate_all_balances()` recomputes authoritative `total_stock`, `reserved_stock`, location occupancy, and alerts directly from persisted batches.
- Duplicate delivery receipt and duplicate handover remain blocked after reload.
- Repeated save/load cycles produce **zero duplicate SKUs, batches, or orders**.
