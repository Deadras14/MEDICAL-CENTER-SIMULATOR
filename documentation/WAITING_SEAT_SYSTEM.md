# Waiting Seat Reservation System

## Files
- Manager: `scripts/management/waiting_seat_manager.gd`
- Scene: `scenes/facilities/waiting_area/waiting_area_seats.tscn`

## Seat Structure & Guarantees
- 6 individual seats (`WaitingChair_01`..`WaitingChair_06`) aligned to the actual imported `waiting-room-chairs.glb` rows in the RHU Waiting Room, each with `SeatMarker` and `ExitMarker`.
- Seat states: `AVAILABLE`, `RESERVED`, `OCCUPIED`, `BLOCKED`.
- Distance-aware `reserve_best_seat()` selects the nearest available seat to minimize crossing paths.
- Single-occupancy enforcement: a seat cannot be assigned to two patients, and a patient cannot hold two seats simultaneously.
- Occupied seats are automatically released when a patient is called (`PatientCallManager`), when patience expires, or when cleared/departed.
