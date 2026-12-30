# Room Preparation System

- **Status**: **Fully Implemented** (Fictional Management Checklist — Non-Clinical)
- **Files**: `scripts/management/room_preparation_manager.gd`, `scenes/ui/consultation/room_preparation_panel.tscn`
- **Statuses**: `CLEAN`, `NEEDS_CLEANING`, `READY`, `MISSING_EQUIPMENT`, `UNAVAILABLE`.
- **Validation**: Starting a consultation is blocked until required checklist items (`patient_chair_ready`, `station_ready`, `cleanliness_ok`, `equipment_present`) evaluate to `READY`. Missing equipment blocks `READY`.
