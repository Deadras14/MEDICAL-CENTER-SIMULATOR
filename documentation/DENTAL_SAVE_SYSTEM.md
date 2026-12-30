# Dental Save System

## Offline Local JSON Persistence
All Phase 7 dental data is stored offline under `user://medical_center_data/` (or a custom test directory via `data_dir_override`) alongside Phases 0–6 data. No external network or cloud API is used.

## 5 Dental Save Files
1. `dental_department.json` — Department unlock state, configuration, and `next_encounter_number` counter (`DEN-ENC-000001+`).
2. `dental_rooms.json` — Dental room/chair states, equipment readiness, and cleaning turnover flags.
3. `dental_encounters.json` — Active and historical `DentalEncounterData` records (including linked `patient_id`, `visit_id`, `dentist_id`, `supply_sku`, `outcome`, and `followup_appointment_id`).
4. `dental_statistics.json` — Cumulative and daily encounter counts, cancellations, supply usage, and revenue event totals.
5. `dental_supply_links.json` — Registered dental storage locations and service-to-SKU mapping snapshot.

## Safe Recovery & Idempotency Guarantees
- **Interrupted Encounter Recovery**: If the game is saved and reloaded while an encounter was mid-service (`SERVICE_ACTIVE` or `DIALOGUE_ACTIVE`), `load_all_dental_data()` safely recovers it to `READY` (never auto-completing an unfinished visit and never leaving the chair permanently deadlocked).
- **Zero Duplicate Records**: Repeated `load_all_dental_data()` calls clear in-memory dictionaries before hydrating, producing zero duplicate encounters or duplicate IDs (`test_dental_save_load.gd`).
- **HUD & World Integration**: `rhu_main_controller.gd` automatically calls `dental_mgr.save_all_dental_data()` on Save and `dental_mgr.load_all_dental_data()` on RHU startup.
