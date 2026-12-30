# Dental Asset Inventory

All dental assets verified inside the Godot 4.8 project (`res://assets/`). Original GLB models are preserved unmodified.

## Imported Dental Equipment (`res://assets/medical_equipment/dental/`)

| Asset Filename | Category | Status | Wrapper / Scene Integration | Notes |
|---|---|---|---|---|
| `dental-patient-chair.glb` | Dental Patient Chair | Imported & Mounted | `scenes/equipment/dental/dental_patient_chair.tscn` | Full-footprint collider, `DentalChairInteractable`, `DentalPatientSeat` & `DentalPatientStand` markers |
| `dental-x-ray-machine.glb` | Dental X-Ray Unit | Imported & Mounted | `scenes/equipment/dental_xray.tscn` | Inspect-only (`DentalEquipmentInteractable`, non-clinical inspection) |
| `dental-instrument-set.glb` | Dental Instrument Set | Imported & Mounted | `scenes/facilities/rhu/rooms/dental_room.tscn` | Displayed on dental cabinet/tray; non-clinical equipment prop |
| `dental-drill-handpiece.glb` | Handpiece Prop | Imported & Cataloged | Available in Asset Gallery | Preserved unmodified; not used for any graphic/clinical drilling gameplay |
| `dental-probe-explorer.glb` | Explorer Prop | Imported & Cataloged | Available in Asset Gallery | Preserved unmodified; decorative equipment inventory prop |
| `human-dental-mouth-mirror.glb` | Mouth Mirror Prop | Imported & Cataloged | Available in Asset Gallery | Preserved unmodified; decorative equipment inventory prop |

## Imported Dentist Character (`res://assets/characters/dentists/`)

| Asset Filename | Skeleton | Skinning | Clips | Integration Status |
|---|---|---|---|---|
| `dentist-character.glb` | 0 bones (Static) | None | None | Preserved unmodified; wrapped via Phase 5 `StaffCharacterBase` static workstation showcase; no incompatible animations applied |

## Missing / Backlog Dental Assets

See `documentation/MISSING_DENTAL_ASSETS.md` for greybox placeholders (storage cabinet, workstation desk) and future asset backlog.
