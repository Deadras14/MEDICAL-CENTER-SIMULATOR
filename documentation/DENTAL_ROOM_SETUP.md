# Dental Room Setup

## Scenes
- Primary RHU Dental Room: `scenes/facilities/rhu/rooms/dental_room.tscn`
- Facility Alias Wrapper: `scenes/facilities/rooms/dental_room.tscn`
- Dental Patient Chair Wrapper: `scenes/equipment/dental/dental_patient_chair.tscn`

## Spatial Layout & Navigation
The dental room sits on the east wing of `RHUInterior` with clear walk paths from the corridor doorway (`DentalDoor`) to the dental chair, workstation desk, and supply storage cabinet. All obstacles are carved cleanly into the shared `RHUNavigation` (`NavigationRegion3D`).

## Mounted Equipment & Props
- **Dental Patient Chair (`dental_patient_chair.tscn`)**: Wraps `dental-patient-chair.glb` with full-footprint `StaticBody3D` collision (preventing ghosting/clipping), `DentalChairInteractable`, and seat/stand markers.
- **Dental X-Ray Unit (`dental_xray.tscn`)**: Inspect-only non-clinical diagnostic unit (`DentalEquipmentInteractable`).
- **Dental Instrument Set (`dental-instrument-set.glb`)**: Placed on the side tray/cabinet.
- **Dental Storage Zone (`DentalStorageZone`)**: Greybox cabinet clearly labeled and linked to Phase 6 `InventoryManager` locations (`DENTAL-CABINET-01`, `DENTAL-DRAWER-01`, `DENTAL-STORAGE-01`).
- **Dental Workstation Zone (`DentalWorkstationZone`)**: Interactive workstation (`DentalWorkstationInteractable`) opening the Dental Department Dashboard.

## Required `Marker3D` Nodes
All 8 workflow markers are placed inside `dental_room.tscn`:
1. `DentalEntranceMarker`
2. `DentalPatientWaitMarker`
3. `DentalPatientSeatMarker`
4. `DentalPatientExitMarker`
5. `DentistWorkMarker`
6. `DentalDeskMarker`
7. `DentalEquipmentMarker`
8. `DentalStorageMarker`
