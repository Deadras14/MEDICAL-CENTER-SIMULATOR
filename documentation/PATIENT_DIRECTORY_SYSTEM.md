# Patient Directory System

## Files
- Manager: `scripts/management/patient_directory_manager.gd`
- UI: `scenes/ui/reception/patient_directory.tscn`, `scripts/ui/reception/patient_directory.gd`

## Features
- Case-insensitive search across `patient_id`, `display_name`, and `preferred_name` with configurable pagination/result cap (`50`).
- Filters: `All Patients`, `New Patients`, `Returning Patients`, `Currently Visiting`, `Previously Visited`.
- Profile Detail view shows immutable Patient ID, Age Category, Creation Day, Total Visits, and full Visit History (`VIS-*`, day, service, ticket, status).
- Safe Archive action blocks archiving any profile with an active visit.
