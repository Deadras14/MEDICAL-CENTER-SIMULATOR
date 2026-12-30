# Patient Visit Records

## Files
- Data: `scripts/data/patient_visit_data.gd` (`VIS-000001+`)
- Manager: `scripts/management/patient_visit_manager.gd`

## State Validation & Integrity
- Statuses: `CREATED`, `REGISTERED`, `CHECKED_IN`, `WAITING`, `CALLED`, `IN_SERVICE`, `COMPLETED`, `CANCELLED`, `DEPARTED`, `NO_SHOW`.
- Enforces single active visit per patient, single queue ticket per visit, valid unlocked service/department references, and legal transition graph (`COMPLETED` cannot revert to `WAITING`).
- Records timestamps in simulation minutes (`check_in_minute`, `queue_entry_minute`, `called_minute`, `service_start_minute`, `completion_minute`, `departure_minute`).
