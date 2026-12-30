# Employee Recruitment System

## Overview
`EmployeeRecruitmentManager` (`res://scripts/management/employee_recruitment_manager.gd`) manages candidate pool generation, role filtering, hiring validation, rejection, and pool refresh. UI is provided by `scenes/ui/employees/recruitment_screen.tscn` (`scripts/ui/employees/recruitment_screen.gd`).

## Candidate Pool Generation
- Generates fictional Filipino-styled candidates using curated non-personal first/last name pools.
- Every candidate receives a unique candidate ID (`CND-000001+`).
- Only roles unlocked for the current facility stage (`GameManager.current_stage`) appear in the candidate pool (Stage 1 RHU generates `receptionist`, `general_physician`, `nurse`, `dentist`, and `cleaner` candidates; Stage 2+ roles such as `pharmacist`, `lab_technician`, `paramedic`, and `surgeon` are excluded).
- Candidate appearance IDs are drawn strictly from verified imported models in `EmployeeRoleCatalog`.
- Candidate skill profiles (`EmployeeSkillData`) and requested fictional monthly salaries (`₱`) are generated within each role's configured bounds.

## Hiring Validation
Before a candidate is hired (`EmployeeManager.hire_candidate`):
1. Candidate exists and is still available.
2. Role is unlocked for the current facility stage.
3. Facility workforce capacity (`RHUStaffConfiguration.max_stage_1_employees`, default 5) is not exceeded.
4. Valid employment type (`FULL_TIME`, `PART_TIME`, `CONTRACTUAL`) is selected.

Upon hiring:
- Permanent `EMP-000001+` record is created.
- Active `CTR-000001+` contract is created via `EmployeeContractManager`.
- Default weekday work schedule (`SCH-000001+`) within RHU operating hours is assigned via `EmployeeScheduleManager`.
- Matching department workstation is reserved if available.
- A 3D `StaffCharacterBase` is spawned into `rhu_main.tscn`.

## Rejection & Refresh
- Players can reject unwanted candidates (removed from active pool) or refresh the pool to generate a fresh batch of eligible candidates.
