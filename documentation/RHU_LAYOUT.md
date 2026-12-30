# Initial Filipino Rural Health Unit (RHU) Layout

## Footprint & Circulation

- **Building Size**: 24.0m (W) × 16.0m (D) × 3.2m (H), single-story modest community health center.
- **Main Entrance**: Centered 2.6m unobstructed clear-glass entryway facing south (`+Z`) onto the concrete sidewalk, drop-off pad, and local road.
- **Central Corridor**: 3.0m wide wheelchair-accessible circulation spine connecting front public areas to all 6 rear clinical/support rooms.

## Room Status (Honest Implementation Ledger)

| Room | Scene | Status | Integrated Assets |
|---|---|---|---|
| Reception & Registration | `rooms/reception_room.tscn` | Furnished (missing desktop PC prop) | `reception_desk`, `office_chair`, `filing_cabinet`, `hand_sanitizer_stand`, `potted_monstera`, `nurse_white_uniform` |
| Waiting Area & Triage | `rooms/waiting_room.tscn` | Furnished | 2× `waiting_room_chairs`, `wheelchair`, `areca_palm`, `casual_man` (rigged), `casual_woman` (rigged), `office_desk`, `blood_pressure_monitor`, `bathroom_scale` |
| Consultation Room | `rooms/consultation_room.tscn` | Furnished (missing desktop PC prop) | `examination_table`, `office_desk`, `office_chair`, `blood_pressure_monitor`, `hand_sanitizer_stand`, `female_doctor`, frosted glass partition |
| Treatment Room | `rooms/treatment_room.tscn` | Furnished | `hospital_bed`, `ecg_machine`, `privacy_screen`, `bedside_cabinet`, `biohazard_bin`, `male_nurse` |
| Dental Room | `rooms/dental_room.tscn` | Furnished | `dental_chair`, `bedside_cabinet`, `biohazard_bin`, `dentist` |
| Pharmacy / Medicine Room | `rooms/pharmacy_room.tscn` | Furnished | `dispensing_counter`, `wall_shelving`, `medicine_drawer_wall`, `medicine_refrigerator`, `prescription_bins`, `pharmacist` |
| Staff Office & Break Area | `rooms/staff_room.tscn` | **Partial (Greybox Break Table)** | `office_desk`, `office_chair`, `filing_cabinet`, `wooden_bookshelf` + oak greybox break table placeholder |
| Public Restroom | `rooms/restroom.tscn` | Furnished | `toilet`, `pedestal_basin`, `mirror_cabinet`, `hand_sanitizer_stand` |
| Exterior & Landscaping | `rhu_exterior.tscn` | Architectural Shell + Props | White stucco shell, blue metal roof, teal canopy, `RURAL HEALTH UNIT` 3D sign, 4× `coconut_palm`, 2× `areca_palm`, Quaternius bushes/ferns, 2× `street_light`, `park_bench`, `wheeled_trash_bin`, worn concrete sidewalk, asphalt road |
