# Data Architecture

- **Typed Godot Resources**:
  - `resources/characters/patient_data.gd` (`PatientData`: unique ID, display name, age category, appearance path, walk-in/appointment type, queue number, department, task, state enum, patience ratio).
  - `resources/characters/staff_data.gd` (`StaffData`: unique ID, display name, role enum, appearance path, animation source, `is_rigged` flag, department, schedule, activity, employment status).
- **Offline JSON Data Tables (`data/`)**:
  - `data/patients/sample_patients.json` (fictional Filipino patient sample data).
  - `data/staff/sample_staff.json` (fictional RHU staff roster).
  - `data/facilities/facility_progression.json` (Stages 1–5 rooms & equipment unlocks).
- **Localization (`localization/`)**:
  - `localization/en/strings.json` (English)
  - `localization/fil/strings.json` (Filipino)
- **Offline Saves**: Versioned JSON files stored locally in `user://saves/<slot>.json`.
