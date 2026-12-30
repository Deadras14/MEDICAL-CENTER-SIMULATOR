# Employee Management System

## Overview
`EmployeeManager` (`res://scripts/management/employee_manager.gd`) is the central coordinator for all fictional RHU staff lifecycle operations in **MEDICAL CENTER SIMULATOR** (Phase 5). It is mounted inside `scenes/facilities/rhu/rhu_main.tscn` and wired to `RHUMainController`, `TimeManager`, `ConsultationManager`, `RoomPreparationManager`, and `ServiceStaffAssignment`.

> All employee profiles, contracts, skills, morale, and payroll figures are fictional entertainment gameplay systems.

## Sub-Manager Architecture
| Sub-Manager | Script | Responsibility |
|---|---|---|
| `EmployeeRoleCatalog` | `scripts/management/employee_role_catalog.gd` | Stage-gated role definitions & appearance bindings |
| `EmployeeRecruitmentManager` | `scripts/management/employee_recruitment_manager.gd` | Candidate pool generation, filtering, hiring, rejection |
| `EmployeeContractManager` | `scripts/management/employee_contract_manager.gd` | Fictional employment contracts (`CTR-000001+`) & termination |
| `EmployeeScheduleManager` | `scripts/management/employee_schedule_manager.gd` | Weekly shifts (`SCH-000001+`), operating-hour & conflict checks |
| `EmployeeAttendanceManager` | `scripts/management/employee_attendance_manager.gd` | Shift arrival, tardiness, breaks, off-duty transitions |
| `StaffWorkstationManager` | `scripts/management/staff_workstation_manager.gd` | Physical RHU workstation registry & single-occupancy claims |
| `EmployeeTaskManager` | `scripts/management/employee_task_manager.gd` | Priority work queue (consultation, room prep, cleaning, reception) |
| `EmployeeBreakManager` | `scripts/management/employee_break_manager.gd` | Energy drain, scheduled/manual breaks, energy recovery |
| `EmployeePerformanceManager` | `scripts/management/employee_performance_manager.gd` | Task completions, punctuality, XP & fictional skill tiers |
| `PayrollManager` | `scripts/management/payroll_manager.gd` | Fictional Philippine Peso (`₱`) payroll obligations & pay cycles |
| `DepartmentStaffingManager` | `scripts/management/department_staffing_manager.gd` | Coverage evaluation (`FULLY_STAFFED` to `LOCKED`) |

## Employee Data & Statuses
Defined in `scripts/data/employee_data.gd` (`EmployeeData`):
- **Permanent IDs**: `EMP-000001`, `EMP-000002`, ... (never reused or reset on new days).
- **Employment Statuses (10)**: `CANDIDATE`, `AVAILABLE_FOR_HIRE`, `ACTIVE`, `ON_DUTY`, `ON_BREAK`, `OFF_DUTY`, `UNAVAILABLE`, `ON_LEAVE`, `SUSPENDED`, `TERMINATED`.
- **Termination Safety**: Calling `release_employee(emp_id)` terminates the active contract, cancels active tasks, releases workstation reservations, clears schedule assignment, despawns the 3D `StaffCharacterBase`, and transitions status to `TERMINATED`.

## UI Integration
- `scenes/ui/employees/employee_management_screen.tscn` (`scripts/ui/employees/employee_management_screen.gd`) provides tabbed access to Overview, Recruitment, Directory & Profiles, Schedules, Department Staffing, Workstations, and Payroll.
- Accessible via the HUD **Staff** button (`scenes/ui/hud.tscn`).
- Real-time diagnostics available via `StaffAIDebugger` (`F6`).
