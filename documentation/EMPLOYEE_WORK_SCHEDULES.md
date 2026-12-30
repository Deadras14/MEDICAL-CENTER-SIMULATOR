# Employee Work Schedules

## Overview
`EmployeeScheduleManager` (`scripts/management/employee_schedule_manager.gd`) manages recurring weekly schedules (`EmployeeScheduleData`, `SCH-000001+`) integrated with `TimeManager` operating hours. UI is provided in `scenes/ui/employees/employee_schedule_screen.tscn` (`scripts/ui/employees/employee_schedule_screen.gd`).

## Data Model (`EmployeeScheduleData`)
- `schedule_id`: Unique ID (`SCH-000001+`).
- `employee_id`: Assigned employee (`EMP-000001+`).
- `working_days`: `Array[int]` weekday indices (`0` = Mon .. `6` = Sun).
- `shift_start_minute` / `shift_end_minute`: Minutes from midnight (e.g., `480` = 08:00, `1020` = 17:00).
- `break_start_minute` / `break_duration_minutes`: Scheduled break window (e.g., `720` = 12:00 for 30 min).
- `department_id` & `workstation_id`: Linked shift assignment.

## Validation Rules
Every `set_schedule(...)` call enforces:
1. `shift_end_minute > shift_start_minute` and within `[0, 1440]`.
2. If `break_duration_minutes > 0`, the break window must fall strictly inside `[shift_start_minute, shift_end_minute]`.
3. Every working day must be an enabled operating day in `TimeManager.operating_hours`, and the shift must not start before facility opening or end after facility closing.
4. No two active employees may hold overlapping shifts on the same `workstation_id` on the same weekday.

Invalid schedules increment `conflict_count` and emit `schedule_error` without overwriting valid data.
