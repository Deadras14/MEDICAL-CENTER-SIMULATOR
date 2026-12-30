# Diagnostic Room Setup

- **Scene**: `scenes/facilities/rooms/diagnostic_room.tscn`
- **Modest RHU Progression**: Only Stage 1 equipment (`ecg_machine.tscn` and `patient_monitor.tscn`) is mounted inside the initial RHU diagnostic room. Stage 3 Ultrasound, Stage 4 X-Ray, and Stage 5 CT Scanner remain wrapped in `scenes/equipment/diagnostic/` and catalogued for future facility upgrades.
- **Navigation & Markers**: `NavigationRegion3D`, `DiagnosticEntranceMarker`, `PatientWaitingMarker`, `TechnicianStationMarker`, `PatientExitMarker`.
- **Interactables**: `DiagnosticEquipmentInteractable` enforces `FACILITY UPGRADE REQUIRED` for locked equipment and `EQUIPMENT UNAVAILABLE — MAINTENANCE REQUIRED` when maintenance is pending.
