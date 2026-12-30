# Treatment Room Simulation

- **Status**: **Fully Implemented** (Abstracted Fictional Station Gameplay)
- **Files**: `scenes/facilities/rooms/treatment_room.tscn`, `scripts/management/treatment_room_manager.gd`, `scenes/ui/treatment/treatment_screen.tscn`
- **Flow**: Assigns `basic_treatment` visit to `treatment_room_01` -> room prep checklist -> abstract station progress sequence (`0% -> 100%`) -> confirm completion -> updates visit record, releases room for cleaning turnover, and routes patient to exit.
- **Boundary**: Contains zero real medical procedures, clinical instructions, or medication dosages.
