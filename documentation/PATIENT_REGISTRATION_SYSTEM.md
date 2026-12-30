# Patient Registration System

## Files
- Manager: `scripts/management/patient_registration_manager.gd`
- Coordinator: `scripts/management/reception_manager.gd`
- Data: `scripts/data/patient_profile_data.gd`
- UI: `scenes/ui/reception/patient_registration_screen.tscn`

## Implemented Rules
- Permanent fictional patient IDs (`RHU-000001`, `RHU-000002`, ...) persisted across saves and never reset on new game days.
- Required fields: Display Name (non-blank), Age Category (`Child`, `Teen`, `Adult`, `Senior`), Service Department (verified unlocked via `ServiceCatalog`). Optional: Preferred Name, Admin Remarks.
- Case-insensitive duplicate profile detection prevents creating duplicate records for returning patients.
- Walk-In Registration links an arrived `PatientNPC` (or manual entry), creates a `VIS-000001` visit, issues a department-prefixed queue ticket, and routes the NPC from `AWAITING_REGISTRATION -> QUEUED -> WALKING_TO_SEAT`.
