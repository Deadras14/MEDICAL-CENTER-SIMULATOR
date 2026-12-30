# Pharmacy UI Design

## Status: Fully Implemented

## Mounted UI Scenes (`scenes/ui/pharmacy/`)
1. `pharmacy_dashboard.tscn` (`scripts/ui/pharmacy/pharmacy_dashboard.gd`) — Main tabbed dashboard (Overview, Inventory, Locations, Batches, Alerts, Purchasing, Receiving, Service Orders) mounted in `scenes/ui/hud.tscn` and opened via the HUD **Pharmacy** button or 3D `PharmacyCounterZone` / `PickupCounterZone` / `ReceivingCounter` / `ShelfZone`.
2. `inventory_screen.tscn` (`inventory_screen.gd`) — Search by SKU/name, filter by status, sort by name/qty/cost, inspect batch breakdown, and write off damaged units.
3. `item_detail_screen.tscn` — Reusable item detail panel.
4. `stock_location_screen.tscn` — Storage capacity & fill-percentage overview.
5. `batch_history_screen.tscn` — Live FEFO batch list with expiration days & statuses.
6. `stock_alert_screen.tscn` — Deduplicated active alerts & reorder recommendations.
7. `supplier_catalog_screen.tscn` (`supplier_catalog_screen.gd`) & `purchase_order_screen.tscn` — Supplier & item selection, quantity spinbox, PO creation, arrival simulation, and cancellation.
8. `delivery_receiving_screen.tscn` (`delivery_receiving_screen.gd`) — Arrived deliveries list and one-tap receiving into pharmacy storage.
9. `service_order_screen.tscn` (`service_order_screen.gd`), `order_preparation_screen.tscn`, & `order_handover_screen.tscn` — Service order queue with Assign Pharmacist, Prepare & Reserve, Complete Handover, and Cancel actions.
10. `scenes/development/pharmacy_debugger.tscn` (`scripts/development/pharmacy_debugger.gd`) — Debug-only `F7` overlay with confirmation-protected test data reset.

## Mobile Ergonomics
- Built with `ui/medical_ui_theme.tres` (3D tactile glass style, 42–44px touch targets, scrollable `ItemList` & `RichTextLabel` panels, no wide horizontal tables).
- *Note*: Physical Android/iOS touch device testing has not been run in this environment.
