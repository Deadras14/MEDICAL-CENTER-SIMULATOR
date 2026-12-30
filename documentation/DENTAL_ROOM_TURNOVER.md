# Dental Room Turnover

## Room States (`DentalRoomManager.RoomState`)
- `AVAILABLE` — Clean, vacant, ready for next reservation
- `RESERVED` — Assigned to an incoming dental encounter
- `PREPARING` — Checklist verification (dentist, chair, supplies) in progress
- `IN_USE` — Active dental service encounter underway
- `CLEANING` — Post-encounter turnover in progress; chair cannot be double-booked
- `UNAVAILABLE` / `OCCUPIED` / `MAINTENANCE` — Blocked from new assignments

## Turnover Flow
1. When `DentalEncounterManager.complete_encounter()` finishes, `DentalRoomManager.release_room_for_cleaning(room_id)` transitions `DENTAL-ROOM-01` from `IN_USE` to `CLEANING` and clears the active encounter lock.
2. If Phase 5 `EmployeeManager` is bound, a cleaning/turnover task is queued; the player or staff can also complete room turnover directly via the Dental Department Dashboard or F8 Debugger (`complete_room_cleaning(room_id)`).
3. Once turnover completes, `DentalRoomManager.complete_cleaning(room_id)` transitions `DENTAL-ROOM-01` back to `AVAILABLE`, resetting all equipment readiness flags to `OPERATIONAL`.
4. Cancelled encounters that never started active service release the room directly back to `AVAILABLE` without requiring a full cleaning cycle (`test_dental_supply_release.gd`).
