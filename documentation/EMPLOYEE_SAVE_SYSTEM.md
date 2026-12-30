# Employee Save System

## Overview
All Phase 5 workforce data persists locally offline under `user://medical_center_data/` with atomic `.tmp` write + `.bak` backup rotation, coordinated by `EmployeeManager.save_all_employee_data()` and `EmployeeManager.load_all_employee_data()` (wired into `RHUMainController` save/load hooks).

## Saved JSON Files (8)
| Filename | Contents |
|---|---|
| `employees.json` | Permanent `EmployeeData` records (`EMP-000001+`), statuses, skills, energy, morale, next ID |
| `employee_contracts.json` | Active & terminated `EmployeeContractData` records (`CTR-000001+`) |
| `employee_schedules.json` | Weekly `EmployeeScheduleData` assignments (`SCH-000001+`) |
| `employee_attendance.json` | Daily check-in, punctuality, and attendance logs |
| `payroll_records.json` | Posted fictional `₱` payroll ledger entries (`PAY-000001+`) & paid periods |
| `employee_performance.json` | Task completions, punctuality scores, XP, and skill progression history |
| `staff_workstations.json` | Active workstation-to-employee reservations |
| `recruitment_pool.json` | Current available candidate pool (`CND-000001+`) |

## Duplicate & Integrity Guarantees
- Loading clears live in-memory tables and despawns existing 3D staff characters before hydrating from disk.
- Repeated save/load cycles produce **zero duplicate employee records**, preserve historical `TERMINATED` records, and maintain monotonic sequence counters (`EMP`, `CTR`, `SCH`, `PAY`, `CND`).
