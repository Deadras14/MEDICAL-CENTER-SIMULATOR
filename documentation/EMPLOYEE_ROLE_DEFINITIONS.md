# Employee Role Definitions

## Overview
Roles are defined via `EmployeeRoleDefinition` (`scripts/data/employee_role_definition.gd`) and catalogued in `EmployeeRoleCatalog` (`scripts/management/employee_role_catalog.gd`). Initial RHU staffing targets are configured in `resources/employees/rhu_staff_configuration.tres` (`resources/employees/rhu_staff_configuration.gd`).

## Stage-Gated Role Table
| Role ID | Display Name | Department | Stage Req | Workstation Type | Base Monthly Salary (`₱`) | Visual Model(s) |
|---|---|---|---|---|---|---|
| `receptionist` | Receptionist | `reception` | Stage 1 | `reception_desk` | `₱18,000` | `business-woman.glb` (rigged) |
| `general_physician` | General Physician | `general_consultation` | Stage 1 | `consultation_desk` | `₱45,000` | `female-doctor-character.glb`, `male-doctor-character.glb` (static) |
| `nurse` | Nurse | `basic_treatment` | Stage 1 | `treatment_station` | `₱26,000` | `nurse-in-scrubs.glb`, `nurse-in-white-uniform.glb`, `male-nurse-in-scrubs.glb` (static) |
| `dentist` | Dentist | `dental` | Stage 1 | `dental_station` | `₱42,000` | `dentist-character.glb` (static) |
| `cleaner` | Facility Attendant | `facility_support` | Stage 1 | `support_station` | `₱15,000` | `casual-man.glb`, `casual-woman.glb` (rigged) |
| `pharmacist` | Pharmacist | `pharmacy` | Stage 2 | `pharmacy_counter` | `₱32,000` | `pharmacist-character.glb` (static) |
| `lab_technician` | Laboratory Technician | `laboratory` | Stage 2 | `lab_bench` | `₱28,000` | `female-scientist-in-lab-coat.glb` (static) |
| `paramedic` | Paramedic | `emergency` | Stage 4 | `emergency_bay` | `₱30,000` | `female-paramedic.glb` (static) |
| `surgeon` | Surgical Specialist | `surgery` | Stage 4 | `operating_room` | `₱75,000` | `female-surgeon-in-scrubs.glb` (static) |

## Stage Gating Enforcement
- Stage 1 RHU permits hiring only Stage 1 roles (target starting roster: 3–5 employees, configurable via `rhu_staff_configuration.tres`).
- Attempting to hire a Stage 2+ or Stage 4+ role while in Stage 1 is rejected with an explicit validation error.
- All roles preserve the original imported GLB appearances without replacing meshes or outfits.
