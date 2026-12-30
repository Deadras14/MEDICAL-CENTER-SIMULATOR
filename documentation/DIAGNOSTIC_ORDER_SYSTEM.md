# Diagnostic Order System

- **Data Model**: `scripts/data/diagnostic_order_data.gd` (`DIA-000001+`, 12 states).
- **Coordinator**: `DiagnosticOrderManager` (`scripts/management/diagnostic_order_manager.gd`) mounted in `rhu_main.tscn` and bound to Phase 3 `ReceptionManager`, Phase 5 `EmployeeManager`, and Phase 6 `InventoryManager`.
- **Services**: `DIA-MONITOR` (Stage 1), `DIA-ECG` (Stage 1), `DIA-ULTRASOUND` (Stage 3), `DIA-XRAY` (Stage 4), `DIA-CT` (Stage 5).
- **Validation**: Blocks duplicate active diagnostic orders per visit, blocks locked stage services, enforces single-capacity `EquipmentManager` reservations, and synchronizes Phase 3 `PatientVisitData` cleanly on completion.
