# Staff Workstation System

## Overview
`StaffWorkstationManager` (`scripts/management/staff_workstation_manager.gd`) manages physical RHU workstation assignments so every on-duty employee has a valid spatial anchor and no two active employees share the same workstation simultaneously.

## Registered Stage 1 RHU Workstations
| Workstation ID | Display Name | Department | Allowed Roles | Marker / Location |
|---|---|---|---|---|
| `WS_RECEPTION_01` | Reception Desk | `reception` | `receptionist` | Reception Desk Staff Marker |
| `WS_CONSULT_01` | Consultation Room 01 Desk | `general_consultation` | `general_physician` | `ConsultationRoom/StaffDeskMarker` |
| `WS_TREATMENT_01` | Basic Treatment Station | `basic_treatment` | `nurse` | Treatment Area Station Marker |
| `WS_DENTAL_01` | Dental Care Station | `dental` | `dentist` | Dental Room Station Marker |
| `WS_SUPPORT_01` | Facility Support Hub | `facility_support` | `cleaner` | Staff Room / Corridor Hub |
| `WS_STAFF_BREAK_01` | Staff Break Area | `staff_room` | All roles (shared break destination) | Staff Room Break Marker |

## Reservation Rules
- **Single-occupancy**: `assign_workstation(ws_id, employee_id)` rejects double-booking if another employee already holds `ws_id`.
- **Role compatibility**: Verifies the employee's role matches the workstation's allowed roles.
- **Automatic cleanup**: `release_employee_workstations(employee_id)` frees reservations on reassignment or termination.
- **Persistence**: Workstation assignments persist in `user://medical_center_data/staff_workstations.json`.
