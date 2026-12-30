# Patient Spawn Configuration

## Files
- Resource: `resources/patients/patient_spawn_settings.tres` (`PatientSpawnSettings`)
- Scene: `scenes/management/patient_spawn_system.tscn`
- Script: `scripts/management/patient_spawn_manager.gd`

## Tuned Defaults
- `auto_spawning_enabled = true`
- `min_arrival_interval_sec = 30.0`, `max_arrival_interval_sec = 90.0`
- `max_active_patients = 6` (mobile performance budget)
- `default_patience_min_sec = 180.0`, `default_patience_max_sec = 300.0`
- Spawn markers: `MainEntranceSpawn`, `ExteriorWalkwaySpawn`, `OptionalSideEntranceSpawn` (all exterior, never inside rooms) + `ExitWaypoint` + `ConsultationWaitingSlot`.
- Character pool weights redistributed cleanly across the 4 verified rigged models: `casual-man.glb` (35%), `casual-woman.glb` (35%), `business-man.glb` (15%), `business-woman.glb` (15%).
