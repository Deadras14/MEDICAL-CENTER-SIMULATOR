# Dental Encounter Workflow

## 15 Validated Encounter States (`DentalEncounterData.EncounterState`)
1. `CREATED`
2. `PATIENT_ASSIGNED`
3. `ROOM_RESERVED`
4. `PATIENT_ENTERING`
5. `PATIENT_SEATED`
6. `ROOM_PREPARING`
7. `READY`
8. `SERVICE_ACTIVE`
9. `DIALOGUE_ACTIVE`
10. `PROGRESS_COMPLETE`
11. `OUTCOME_RECORDED`
12. `FOLLOWUP_REQUIRED`
13. `COMPLETED`
14. `CANCELLED`
15. `BLOCKED`

## End-to-End Flow
1. **Queue / Appointment Check-In**: Patient registers for a dental walk-in or checks in for a dental appointment (`DEN-` ticket issued).
2. **Encounter Creation & Chair Reservation**: `DentalEncounterManager.create_encounter(...)` generates a sequential `DEN-ENC-000001+` ID, checks for duplicate active encounters on the same `visit_id`, and reserves `DENTAL-ROOM-01` via `DentalRoomManager`.
3. **Patient Navigation & Seating**: Patient enters `DentalRoom` via `DentalEntranceMarker` and transitions to `PATIENT_SEATED` at `DentalPatientSeatMarker`.
4. **Dentist Assignment**: `assign_dentist(encounter_id)` binds an on-duty Phase 5 dentist and creates a `DENTAL_SERVICE` task.
5. **Room Prep & Supply Reservation**: `prepare_room_and_reserve_supplies(encounter_id)` verifies dentist readiness, equipment readiness, and reserves 1 unit of the required dental supply SKU via Phase 6 `InventoryManager`.
6. **Abstract Service Activity**: `start_service(encounter_id)` transitions to `SERVICE_ACTIVE`; the player advances 4 fictional non-clinical progress steps (0% → 25% → 50% → 75% → 100%) in `DentalServiceScreen`.
7. **Outcome & Completion**: `complete_encounter(encounter_id, outcome, ...)` deducts the reserved supply unit exactly once, awards dentist XP, updates `PatientVisitData` to `COMPLETED`, optionally books a linked Phase 3 follow-up appointment, releases the chair into `CLEANING`, and records statistics.
8. **Cancellation**: `cancel_encounter(encounter_id)` releases the reserved stock and chair immediately and cancels the dentist task.
