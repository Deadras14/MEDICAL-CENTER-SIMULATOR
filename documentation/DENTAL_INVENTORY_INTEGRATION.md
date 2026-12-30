# Dental Inventory Integration

## Shared Phase 6 `InventoryManager` Reuse
All dental supply quantities, batch reservations, deductions, and stock locations live inside Phase 6's authoritative `InventoryManager` (owned by `PharmacyManager`). Phase 7 never duplicates stock counts.

## Registered Dental Storage Locations
On initialization, `DentalEncounterManager` registers 3 dental storage locations inside `InventoryManager.location_mgr`:
- `DENTAL-CABINET-01` — Dental Instrument & Supply Cabinet
- `DENTAL-DRAWER-01` — Chairside Prep Drawer
- `DENTAL-STORAGE-01` — Dental Room Bulk Storage

## Shared Fictional Supply SKUs
| SKU | Display Name | Used By Dental Service |
|---|---|---|
| `PHR-000005` | Dental Care Kit | `DENTAL-GENERAL` |
| `PHR-000004` | Hygiene Kit | `DENTAL-PREVENTIVE` |
| `PHR-000008` | Patient Support Pack | `DENTAL-FOLLOWUP`, optional `DENTAL-CONSULT` |

## Reservation, Deduction & Release Guarantees
- **Reserve on Prep**: `prepare_room_and_reserve_supplies()` calls `InventoryManager.reserve_stock(sku, 1, encounter_id)` and stores the batch allocations on `enc.supply_allocations`.
- **Single Deduction on Completion**: `complete_encounter()` calls `InventoryManager.deduct_reserved_stock(...)` exactly once (guarded by `enc.supply_deducted`).
- **Release on Cancellation**: `cancel_encounter()` calls `InventoryManager.release_reserved_stock(...)` so zero stock leaks on cancelled encounters.
- **Low-Stock Awareness**: Low-stock alerts surface automatically through Phase 6's `StockAlertManager` and `DentalDepartmentDashboard`.
