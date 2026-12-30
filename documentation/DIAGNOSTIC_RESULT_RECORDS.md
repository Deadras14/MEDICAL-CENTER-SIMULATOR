# Diagnostic Result Records

- **Data Model**: `scripts/data/diagnostic_result_data.gd` (`RES-000001+`).
- **Manager**: `DiagnosticResultManager` (`scripts/management/diagnostic_result_manager.gd`).
- **Allowed Statuses**: `PROCESSING`, `READY`, `COMPLETED`, `REQUIRES_REVIEW`, `CANCELLED`, `UNAVAILABLE`.
- **Strict Non-Clinical Boundary**: Stores administrative metadata ONLY (`result_id`, `parent_order_id`, `patient_id`, `visit_id`, `department_id`, `service_id`, `responsible_technician_id`, `verified`, `released`, and short fictional `administrative_notice`). Contains **zero** diagnosis fields, **zero** clinical measurements, and **zero** medical reference ranges (verified in `test_result_record_creation.gd`).
