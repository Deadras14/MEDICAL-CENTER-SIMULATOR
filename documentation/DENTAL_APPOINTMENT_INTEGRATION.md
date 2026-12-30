# Dental Appointment Integration

## Shared Phase 3 `AppointmentManager` Reuse
Phase 7 does **not** create a duplicate appointment manager. All dental appointments are booked, checked in, rescheduled, and cancelled through Phase 3's `ReceptionManager.appointment_mgr` (`AppointmentManager`).

## Workflow
1. **Booking**: `ReceptionManager.appointment_mgr.book_appointment(patient_id, "dental_visit", scheduled_day, start_minute)` validates operating hours, department slot capacity, and overlapping patient bookings.
2. **Check-In**: `ReceptionManager.check_in_appointment(appointment_id)` verifies the check-in window, creates a `PatientVisitData` record, issues a `DEN-` queue ticket, and transitions the appointment to `CHECKED_IN`. Duplicate check-ins are rejected.
3. **Follow-Up Booking**: When a dental encounter completes with outcome `FOLLOWUP_SCHEDULED`, `DentalEncounterManager.complete_encounter(...)` calls `ReceptionManager.appointment_mgr.book_appointment(enc.patient_id, "dental_visit", target_day, followup_minute)` and stores the resulting `appointment_id` on `enc.followup_appointment_id`.

## Verified Safeguards
- Duplicate check-in of an already checked-in dental appointment is blocked (`test_dental_appointment.gd`).
- Linked follow-up appointments persist cleanly in Phase 3's appointment store and are referenced by ID in Phase 7's dental encounter records (`test_dental_followup.gd`).
