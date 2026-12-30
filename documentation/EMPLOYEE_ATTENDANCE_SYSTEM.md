# Employee Attendance System

## Overview
`EmployeeAttendanceManager` (`scripts/management/employee_attendance_manager.gd`) evaluates employee schedules against `TimeManager` (current weekday and minute of day) and drives attendance transitions automatically.

## Attendance Logic
On each simulation tick (`evaluate_attendance(employee, schedule, weekday, current_minute)`):
- **Non-working day / outside shift hours**: Transitions active/on-duty staff to `OFF_DUTY` and emits `shift_ended`.
- **Within shift hours**:
  - If inside scheduled break window (`break_start_minute` .. `break_start_minute + break_duration_minutes`), coordinates with `EmployeeBreakManager` to transition to `ON_BREAK`.
  - Otherwise transitions `OFF_DUTY` / `ACTIVE` staff to `ON_DUTY`, records daily check-in, logs punctuality (on-time vs late), and emits `shift_started`.
- **Protected statuses**: `TERMINATED`, `SUSPENDED`, and `ON_LEAVE` employees are never automatically placed `ON_DUTY`.

## Attendance Records
- Tracks per-employee daily check-in timestamps, on-time counts, late arrivals, and missed shifts.
- Attendance logs persist to `user://medical_center_data/employee_attendance.json` and feed directly into `EmployeePerformanceManager`.
