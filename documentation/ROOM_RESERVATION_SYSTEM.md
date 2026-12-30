# Room Reservation & Turnover System

- **Status**: **Fully Implemented**
- **File**: `scripts/management/consultation_room_manager.gd`
- **Rooms Registered (Stage 1 RHU)**: `consultation_room_01`, `treatment_room_01`, `dental_room_01` (extensible to `consultation_room_02` and future hospital departments).
- **Room States**: `AVAILABLE`, `RESERVED`, `PREPARING`, `IN_USE`, `CLEANING`, `UNAVAILABLE`.
- **Single-Reservation Guarantee**: Occupied or cleaning rooms cannot be double-booked; unassigned patients remain safely in their waiting queue.
- **Cleaning Turnover**: Configurable simulation-time cleaning timer (`5` in-game minutes) returning rooms to `AVAILABLE` automatically via `TimeManager.minute_changed` or manually via `complete_cleaning_now()`.
