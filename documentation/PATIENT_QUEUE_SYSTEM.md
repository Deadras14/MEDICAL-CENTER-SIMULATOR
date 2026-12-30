# Patient Reception Queue System

## Files
- Manager: `scripts/management/patient_queue_manager.gd`
- Scene: `scenes/management/patient_queue_system.tscn`
- UI Display: `scenes/ui/patient/patient_queue_display.tscn`

## Behavior
- Sequential queue tickets starting at `001` (`001`, `002`, `003`...).
- Enforces 1 active ticket per patient (`has_ticket()` check) and never reuses an active ticket.
- 5 spaced `ReceptionQueuePositions` (`QueuePosition_01`..`QueuePosition_05`) aligned to face the reception counter without blocking the RHU entrance.
- FIFO `pop_next_waiting_patient()` updates `now_serving_number` and refreshes `PatientQueueDisplay` (`NOW SERVING`, `WAITING`, `AVAILABLE SEATS`, `PLEASE WAIT FOR YOUR QUEUE NUMBER`).
- Departed or expired patients are removed cleanly and remaining positions advance.
