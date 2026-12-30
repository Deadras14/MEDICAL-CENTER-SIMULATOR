# Dental Department Architecture

## Overview
Phase 7 extends the existing Rural Health Unit architecture without duplicating any Phase 2–6 managers. `DentalEncounterManager` is mounted inside `scenes/facilities/rhu/rhu_main.tscn` and bound to `ReceptionManager`, `EmployeeManager`, `PharmacyManager` (which owns `InventoryManager`), and `DentalRoom` inside `rhu_main_controller.gd`.

## Core Data Models (`scripts/data/`)
- `dental_department_data.gd` (`DentalDepartmentData`) + `resources/departments/dental_department.tres`: Department ID (`dental`), unlock stage (`1`), max chairs (`1`), required role (`dentist`), default fee/supply rules.
- `dental_service_data.gd` (`DentalServiceData`): Fictional non-clinical service categories (`DENTAL-GENERAL`, `DENTAL-PREVENTIVE`, `DENTAL-FOLLOWUP`, `DENTAL-CONSULT`).
- `dental_encounter_data.gd` (`DentalEncounterData`): Sequential `DEN-ENC-000001+` IDs, 15 validated states, 6 non-clinical outcomes, linked `patient_id`, `visit_id`, `dentist_id`, `room_id`, `supply_sku`, `supply_allocations`, and `followup_appointment_id`.
- `dental_equipment_data.gd` (`DentalEquipmentData`): 5 equipment readiness states (`OPERATIONAL`, `IN_USE`, `NEEDS_PREP`, `CLEANING`, `MAINTENANCE`).
- `dental_supply_data.gd` (`DentalSupplyData`): Links dental service supply requirements to Phase 6 `InventoryManager` SKUs.

## Managers (`scripts/management/`)
- **`DentalEncounterManager`**: Authoritative coordinator for encounter creation, dentist assignment, room prep, supply reservation/deduction, service progression, completion/cancellation, visit sync, follow-up booking, and offline JSON persistence.
- **`DentalRoomManager`**: Tracks room/chair states (`AVAILABLE`, `RESERVED`, `PREPARING`, `IN_USE`, `CLEANING`, `UNAVAILABLE`, `OCCUPIED`, `MAINTENANCE`), single-chair reservation lock, prep checklist, and Phase 5 cleaning turnover.
- **`DentalServiceManager`**: Catalog of fictional dental services, non-clinical dialogue lines, and 4 abstract service progress steps.
- **`DentalStatisticsManager`**: Tracks daily/total dental encounters, cancellations, supply usage, and emits `dental_service_revenue_event` for future economy phases.
