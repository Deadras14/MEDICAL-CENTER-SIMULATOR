# Pharmacist Integration

## Status: Fully Implemented (Visual Model Static — Backlog Documented)

## Phase 5 Employee Reuse
Phase 6 reuses the authoritative Phase 5 `EmployeeManager`, `EmployeeRoleCatalog`, `EmployeeTaskManager`, `StaffWorkstationManager`, and `EmployeePerformanceManager` without creating any duplicate employee system:
- **Role**: `pharmacist` unlocked for Stage 1 RHU (`department_id = "pharmacy"`, base salary `₱26,000`).
- **Workstation**: `PharmacyCounter_01` (`Vector3(2.0, 0.05, -4.6)`) registered in `StaffWorkstationManager` for `pharmacist` role eligibility.
- **Task Dispatch**: `PharmacyServiceOrderManager.assign_pharmacist(order_id)` checks for a hired, on-duty, idle pharmacist; if none is available, returns `NO PHARMACIST AVAILABLE`. When available, reserves `PharmacyCounter_01`, creates a `PHARMACY_DISPENSE` task in `EmployeeTaskManager`, marks it `IN_PROGRESS` during preparation, and completes it with `+20 XP` on patient handover.

## Pharmacist 3D Model & Animation Compatibility
- **Asset**: `assets/characters/pharmacists/pharmacist-character.glb` (`scenes/characters/staff/pharmacist.tscn`).
- **Rigging Status**: Verified static single-mesh GLB (`0` bones, `0` skins). Preserved untouched in `PharmacyRoom` without forcing incompatible animation clips; remains on the humanoid rigging backlog.
