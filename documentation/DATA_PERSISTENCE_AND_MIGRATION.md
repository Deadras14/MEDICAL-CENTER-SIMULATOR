# Data Persistence & Migration

## Files
- `scripts/management/reception_persistence.gd`
- `scripts/management/reception_manager.gd`
- `autoload/save_manager.gd`

## Local Storage Layout (`user://medical_center_data/`)
- `patient_profiles.json` (`schema_version = 1`, `next_patient_number`, `profiles`)
- `appointments.json` (`schema_version = 1`, `next_appointment_number`, `appointments`)
- `visits.json` (`schema_version = 1`, `next_visit_number`, `visits`)
- `queue_history.json` (`schema_version = 1`, `last_reset_day`, `dept_sequences`, `history`)
- `reception_settings.json` (`schema_version = 1`, check-in windows, `TimeManager` state)

## Reliability Guarantees
- Every write copies any existing file to `.bak`, writes to `.tmp`, flushes, and atomically renames to target.
- Corrupt main JSON files automatically fall back to `.bak` without crashing.
- Preserves full compatibility with Phase 0 (`v1`), Phase 1 (`v2`), and Phase 2 (`v3`) `SaveManager` slots.
