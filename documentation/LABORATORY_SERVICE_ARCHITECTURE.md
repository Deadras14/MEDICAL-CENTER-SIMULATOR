# Laboratory Service Architecture

- **Data Model**: `scripts/data/laboratory_order_data.gd` (`LAB-000001+`, 11 states).
- **Managers**: `LaboratoryOrderManager` (`scripts/management/laboratory_order_manager.gd`), `LaboratoryWorkstationManager` (`LAB-WS-BENCH-01`, `LAB-WS-MICRO-01`, `LAB-WS-CENT-01`, `LAB-WS-RESULT-01`), and `LaboratoryStatisticsManager`.
- **Fictional Service Categories**: `LAB-GENERAL`, `LAB-BASIC`, `LAB-FOLLOWUP`, `LAB-SUPPORT` (strictly abstract non-clinical management categories).
- **Queue & Service Catalog**: `resources/services/laboratory/lab_general.tres` registers the `LAB-` ticket prefix inside Phase 3's shared `ServiceCatalog` and `PatientQueueManager`.
