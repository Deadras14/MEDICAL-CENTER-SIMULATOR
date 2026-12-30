# Equipment Reservation System

- **Authoritative Manager**: `EquipmentManager` (`scripts/management/equipment_manager.gd`) owns all diagnostic and laboratory equipment states (`AVAILABLE`, `RESERVED`, `IN_USE`, `MAINTENANCE_REQUIRED`, `MAINTENANCE_IN_PROGRESS`, `UNAVAILABLE`, `LOCKED`).
- **Single-Capacity Locking**: `reserve_equipment(equipment_id, order_id, stage)` rejects overlapping reservations, locked future-stage equipment, and equipment requiring maintenance.
- **Release & Recovery**: `release_equipment(...)` frees the unit on completion or cancellation and increments `uses_since_maintenance` (automatically flagging `MAINTENANCE_REQUIRED` when reaching `maintenance_interval_uses`).
