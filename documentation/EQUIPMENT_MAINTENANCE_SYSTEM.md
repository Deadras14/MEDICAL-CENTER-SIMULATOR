# Equipment Maintenance System

- **Manager**: `DiagnosticMaintenanceManager` (`scripts/management/diagnostic_maintenance_manager.gd`).
- **Abstract Workflow**:
  1. Equipment is flagged `MAINTENANCE_REQUIRED` (automatically after configured use interval or manually via `flag_maintenance_required`).
  2. `EquipmentManager` blocks new diagnostic reservations (`EQUIPMENT UNAVAILABLE — MAINTENANCE REQUIRED`).
  3. `schedule_maintenance(equipment_id)` creates an abstract `EQUIPMENT_MAINTENANCE` task in Phase 5's `EmployeeTaskManager` and transitions equipment to `MAINTENANCE_IN_PROGRESS`.
  4. `complete_maintenance(equipment_id)` closes the task, resets the usage counter, and restores `AVAILABLE` status.
- **Persistence**: Saved to `user://medical_center_data/department_maintenance.json`.
