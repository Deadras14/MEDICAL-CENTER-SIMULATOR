# Appointment Scheduler

## Files
- Data: `scripts/data/appointment_data.gd` (`APT-000001+`)
- Manager: `scripts/management/appointment_manager.gd`
- UI: `scenes/ui/reception/appointment_scheduler.tscn`, `scripts/ui/reception/appointment_scheduler.gd`

## Rules & Capabilities
- Uses `ServiceDefinition` resources (`resources/services/*.tres`) for slot durations (15m General/Preventive/Follow-Up, 20m Treatment, 30m Dental, 10m Pharmacy) and per-slot capacities.
- Prevents booking outside RHU operating hours (`TimeManager.is_within_operating_hours()`) and prevents double-booking when slot capacity is reached.
- Supports Rescheduling (preserves `APT-*` ID and history), Cancellation (frees slot immediately while keeping record), Check-In (configurable `30m` early / `15m` late window, atomic rollback on failure), and automatic `NO_SHOW` detection without spawning fake visits.
