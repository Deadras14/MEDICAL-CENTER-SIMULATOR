# Laboratory Inventory Integration

- **Shared Phase 6 `InventoryManager`**: All laboratory supply reservations and deductions route through Phase 6's authoritative `InventoryManager`.
- **Registered Locations**: `LAB-STORAGE-01` (Laboratory Storage Fridge, Cold Storage) and `LAB-DRAWER-01` (Laboratory Prep Drawer).
- **Flow**: `prepare_and_reserve()` reserves 1 unit of the service's fictional SKU (`PHR-000006`, `PHR-000008`, or `PHR-000004`); `complete_order()` deducts it exactly once; `cancel_order()` releases the reservation with zero deduction and zero negative stock.
