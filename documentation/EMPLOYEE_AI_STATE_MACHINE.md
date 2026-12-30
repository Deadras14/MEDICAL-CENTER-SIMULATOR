# Employee AI State Machine

## Overview
`StaffStateMachine` (`scripts/characters/staff/staff_state_machine.gd`) governs autonomous staff behavior for each `StaffCharacterBase` (`scenes/characters/staff/staff_character_base.tscn`).

## States (14)
| State | Purpose |
|---|---|
| `OFF_DUTY` | Outside scheduled shift; character parked/hidden off-floor |
| `ARRIVING_FOR_SHIFT` | Entering RHU from staff entrance at shift start |
| `WALKING_TO_WORKSTATION` | Navigating via `NavigationAgent3D` to assigned station |
| `IDLE_AT_WORKSTATION` | Standing ready at assigned station awaiting tasks |
| `PERFORMING_TASK` | Actively executing an assigned workstation or support task |
| `WALKING_TO_ROOM` | Navigating to a consultation/treatment room for service or prep |
| `WAITING_FOR_PATIENT` | Positioned in consultation room awaiting assigned patient |
| `IN_CONSULTATION` | Participating in an active Phase 4 consultation encounter |
| `PREPARING_ROOM` | Executing room readiness/turnover preparation |
| `CLEANING_ROOM` | Executing post-encounter room cleaning |
| `WALKING_TO_BREAK` | Navigating to staff room for scheduled or low-energy break |
| `ON_BREAK` | Resting in staff room while recovering energy |
| `LEAVING_SHIFT` | Walking toward RHU exit after shift completion |
| `UNAVAILABLE` | Blocked, on leave, suspended, or terminated |

## Transition Enforcement
- All state changes pass through `transition_to(new_state, reason)`.
- Invalid transitions (e.g., assigning work while `ON_BREAK`, `OFF_DUTY`, or `UNAVAILABLE`) are rejected and logged.
- State changes emit `state_changed(old_state, new_state, reason)` to coordinate `StaffAnimationController`, `StaffNavigation`, and `StaffAIDebugger`.
