# Missing Dental Assets Backlog

## Imported Dental Assets Present
- `assets/medical_equipment/dental/dental-patient-chair.glb`
- `assets/medical_equipment/dental/dental-x-ray-machine.glb`
- `assets/medical_equipment/dental/dental-instrument-set.glb`
- `assets/medical_equipment/dental/dental-drill-handpiece.glb`
- `assets/medical_equipment/dental/dental-probe-explorer.glb`
- `assets/medical_equipment/dental/human-dental-mouth-mirror.glb`
- `assets/characters/dentists/dentist-character.glb` (static mesh, 0 bones)

## Missing / Backlog Items
| Asset Category | Status | Phase 7 Handling |
|---|---|---|
| Rigged / Skinned Dentist Character | Missing (rigging backlog) | Preserved static `dentist-character.glb` untouched; no incompatible clips forced |
| Dedicated Dental Storage Cabinet | Missing (`assets/furniture/dental/` absent) | Reused imported `bedside_cabinet.tscn` as `DENTAL-CABINET-01` |
| Dedicated Dentist Stool / Workstation Desk | Missing | Reused imported `office_desk.tscn` / `DentalWorkstation` interaction marker |
| Standalone Overhead Dental Lamp | Integrated into `dental-patient-chair.glb` | Controlled as inspect/toggle light state on `DentalChairInteractable` |
