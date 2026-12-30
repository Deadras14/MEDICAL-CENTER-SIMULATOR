# Department Staffing System

## Overview
`DepartmentStaffingManager` (`scripts/management/department_staffing_manager.gd`) evaluates real-time staffing readiness across all RHU and future facility departments. UI is surfaced in `scenes/ui/employees/department_staffing_screen.tscn` and the main `EmployeeManagementScreen`.

## Staffing Statuses
| Status | Condition |
|---|---|
| `FULLY_STAFFED` | On-duty eligible staff count meets or exceeds required positions |
| `PARTIALLY_STAFFED` | At least one employee is hired/assigned, but on-duty coverage is below target |
| `NO_EMPLOYEE_AVAILABLE` | Department is unlocked for current stage, but zero employees are assigned |
| `NOT_OPERATIONAL` | Unrecognized or disabled department |
| `LOCKED` | Department requires a higher facility stage (e.g., Stage 2 Pharmacy/Lab in Stage 1 RHU) |

## Stage 1 RHU Requirements
- `reception`: 1 Receptionist (Stage 1)
- `general_consultation`: 1 General Physician (Stage 1)
- `basic_treatment`: 1 Nurse (Stage 1)
- `dental`: 1 Dentist (Stage 1)
- `facility_support`: 1 Facility Attendant / Cleaner (Stage 1)
- `pharmacy` & `laboratory`: `LOCKED` in Stage 1 (unlock at Stage 2)
