# Queue Management Integration

## Files
- Extended Manager: `scripts/management/patient_queue_manager.gd` (single authoritative queue — no duplicate manager)
- Ticket Data: `scripts/data/queue_ticket_data.gd`
- UI: `scenes/ui/reception/queue_management_screen.tscn`, `scripts/ui/reception/queue_management_screen.gd`

## Integration Behavior
- Issues department-prefixed daily tickets (`GEN-001`, `TRT-001`, `DEN-001`, `PRE-001`, `PHR-001`) that reset automatically on `TimeManager.day_changed` while preserving historical tickets.
- Transparent queue ordering places checked-in appointment patients ahead of standard walk-ins, FIFO within each priority tier.
- Synchronizes `PatientNPC`, `PatientVisitData`, `WaitingSeatManager`, and `PatientCallManager` whenever tickets are issued, called, or cancelled.
