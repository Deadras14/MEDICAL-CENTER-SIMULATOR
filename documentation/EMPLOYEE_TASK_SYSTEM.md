# Employee Task System

## Overview
`EmployeeTaskManager` (`scripts/management/employee_task_manager.gd`) dispatches, tracks, and completes role-validated workplace tasks for autonomous RHU staff.

## Supported Task Categories
- `CONSULTATION_SERVICE`: Assigned to `general_physician` (or `dentist` for dental encounters) when `ConsultationManager` starts or assigns an encounter.
- `ROOM_CLEANING`: Automatically generated when a consultation or treatment room enters `CLEANING` state after an encounter; dispatched to an available `cleaner` (Facility Attendant).
- `ROOM_PREPARATION`: Assigned to `nurse` or `cleaner` to prepare rooms for incoming patients.
- `RECEPTION_SUPPORT`: Assigned to `receptionist` at `ReceptionDesk_01`.
- `TREATMENT_SUPPORT`: Assigned to `nurse` in the treatment area.

## Task Assignment Rules
1. Only `ON_DUTY` employees whose role is eligible for the task category may be assigned (e.g., a receptionist is blocked from accepting a physician consultation task).
2. Employees currently `ON_BREAK`, `OFF_DUTY`, `TERMINATED`, or already holding an active task are skipped.
3. Completing a task releases the employee, updates `EmployeePerformanceManager` (task count + XP), and triggers downstream callbacks (e.g., returning a cleaned room from `CLEANING` to `AVAILABLE`).
4. Canceling or terminating an employee automatically releases or requeues their active task.
