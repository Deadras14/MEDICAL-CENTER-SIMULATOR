# Delivery and Receiving System

## Status: Fully Implemented

## Delivery Scheduling (`DeliveryManager`, `scripts/management/delivery_manager.gd`)
- Creates unique delivery records (`DEL-000001+`) linked to confirmed purchase orders (`PO-000001+`).
- Lifecycle states: `PENDING` → `ARRIVING` → `DELIVERED` → `RECEIVING` → `COMPLETED`.
- Driven by `TimeManager.minute_changed` (`update_time_tick(day, minute)`) so deliveries arrive automatically at the in-game ETA (also supports `simulate_arrival` for QA testing).

## Goods Receiving (`GoodsReceivingManager`, `scripts/management/goods_receiving_manager.gd`)
- Validates every delivery line before mutating inventory:
  - Blocks duplicate receipt of already-received deliveries.
  - Blocks receiving deliveries for cancelled purchase orders.
  - Blocks receiving more than the remaining ordered quantity.
  - Validates destination storage location existence and remaining capacity.
- Supports both full and partial receiving, creating `BCH-000001+` batches and `DELIVERY_RECEIVED` audit transactions via `InventoryManager.add_stock(...)`.
- Accessible in-world at `PharmacyRoom/ReceivingArea/ReceivingCounter` (`receiving_area.tscn`).
