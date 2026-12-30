# Pharmacy Room Integration

## Status: Fully Implemented

## Integrated 3D Pharmacy Assets
All supplied pharmacy GLB furniture models are integrated inside `scenes/facilities/rhu/rooms/pharmacy_room.tscn` (also aliased at `scenes/facilities/rooms/pharmacy_room.tscn`) and its sub-scenes `scenes/facilities/pharmacy/pharmacy_storage.tscn` and `scenes/facilities/pharmacy/receiving_area.tscn`:

| Asset | Wrapper Scene | Zone / Interactive Role |
|---|---|---|
| `pharmacy-dispensing-counter.glb` | `scenes/furniture/pharmacy/dispensing_counter.tscn` | `PharmacyCounterZone` (`PharmacyCounterInteractable`) & `PickupCounterZone` (`PharmacyPickupInteractable`) |
| `pharmacy-wall-shelving.glb` | `scenes/furniture/pharmacy/wall_shelving.tscn` | `ShelfZone` (`PharmacyShelfInteractable` → `PHARMACY-SHELF-01`) |
| `medicine-drawer-wall.glb` | `scenes/furniture/pharmacy/medicine_drawer_wall.tscn` | `DrawerZone` (`PharmacyStorageInteractable` → `PHARMACY-DRAWER-01`) |
| `medicine-refrigerator.glb` | `scenes/furniture/pharmacy/medicine_refrigerator.tscn` | `FridgeZone` (`PharmacyStorageInteractable` → `PHARMACY-FRIDGE-01`) |
| `prescription-bag-bins.glb` | `scenes/furniture/pharmacy/prescription_bins.tscn` | Order preparation & pickup bins |
| `pharmacist-character.glb` | `scenes/characters/staff/pharmacist.tscn` | Static pharmacist workstation presence (unrigged, preserved intact) |
| Receiving Counter (`receiving_area.tscn`) | `scenes/facilities/pharmacy/receiving_area.tscn` | `ReceivingCounter` (`PharmacyStorageInteractable`, `is_receiving_counter = true`) with oak counter & teal delivery crate prop |

## Spatial Markers & Circulation
- `PharmacistWorkstationMarker` (`(-0.1, 0.05, 0.25)`) behind the dispensing counter.
- `PatientPickupMarker` (`(0.65, 0.05, 2.25)`) in front of the pickup window.
- Clean `PHARMACY` 3D signage matching the RHU white/teal/oak/steel visual identity.
- `pharmacy-island-gondola.glb` is preserved in `assets/furniture/pharmacy/` for larger Stage 2–5 pharmacy expansions.
