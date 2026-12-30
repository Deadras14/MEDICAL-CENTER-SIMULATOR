# Encounter Outcome System

- **Status**: **Fully Implemented** (Non-Clinical Service Outcomes)
- **Files**: `scripts/management/consultation_outcome_manager.gd`, `scenes/ui/consultation/consultation_outcome_panel.tscn`
- **Supported Outcomes**:
  - `COMPLETED`: Finalizes encounter & visit, triggers room cleaning & patient exit.
  - `FOLLOW_UP_SCHEDULED`: Books a real future appointment via `AppointmentManager`.
  - `REFERRED_TO_ANOTHER_DEPARTMENT`: Validates target service is unlocked before recording referral.
  - `RESCHEDULED`: Books a new slot via `AppointmentManager`.
  - `CANCELLED` & `NO_SERVICE_AVAILABLE`: Cancels encounter, updates visit, and releases room immediately.
