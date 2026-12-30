# Dental Queue Integration

## Shared Phase 3 `PatientQueueManager` Reuse
Dental walk-in patients and checked-in dental appointment patients enter the shared `ReceptionManager.queue_mgr` under the `"dental"` department using the existing `dental_visit.tres` service definition.

## Ticket Prefix & Priority
- **Prefix**: `DEN-001`, `DEN-002`, etc. (configured in `resources/services/dental_visit.tres`).
- **Priority**: Checked-in dental appointments receive priority level `1`; standard dental walk-ins receive priority level `0`.
- **Calling Next Patient**: The Dental Department Dashboard (`DentalDepartmentDashboard`) queries the `"dental"` queue and calls the next waiting dental patient into `DentalRoom` once the chair is `AVAILABLE` and a dentist is available.

## Visit Synchronization
- Creating a dental encounter links the active `visit_id` and blocks duplicate active encounters for the same visit (`test_dental_encounter_creation.gd`).
- Completing the dental encounter transitions the linked `PatientVisitData` cleanly through `WAITING → CALLED → IN_SERVICE → COMPLETED` (`test_dental_encounter_outcome.gd`).
