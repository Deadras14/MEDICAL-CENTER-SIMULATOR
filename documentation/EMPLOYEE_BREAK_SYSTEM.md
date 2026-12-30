# Employee Break System

## Overview
`EmployeeBreakManager` (`scripts/management/employee_break_manager.gd`) manages fictional workplace energy drain, scheduled breaks, and energy recovery without disrupting active patient care.

## Break Rules
- **Energy Drain**: Employees gradually expend fictional energy (`0.0`–`100.0`) while performing tasks and working shifts.
- **No Interruption of Active Encounters**: If an employee is currently engaged in an active patient consultation or treatment encounter, scheduled or requested breaks are deferred until the encounter finishes.
- **Break Execution**: Once clear, the employee transitions to `ON_BREAK`, navigates to the staff break area (`StaffRoom`), and cannot receive new ordinary work assignments while resting.
- **Energy Recovery**: Energy gradually recovers during `ON_BREAK`.
- **Return to Duty**: When the break duration expires (or energy recovers to target), the employee automatically transitions back to `ON_DUTY` and resumes workstation readiness.
