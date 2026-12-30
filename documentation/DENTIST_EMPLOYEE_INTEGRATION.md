# Dentist Employee Integration

## Shared Phase 5 `EmployeeManager` Reuse
Phase 7 reuses Phase 5's `EmployeeManager`, `EmployeeTaskManager`, `EmployeeScheduleManager`, and `EmployeePerformanceManager` without creating a separate dentist roster.

## Recruitment & Role Assignment
- The `"dentist"` role is unlocked at Facility Stage 1 (`RHU`) via Phase 5's `EmployeeRoleCatalog`.
- When no on-duty dentist is hired or available, `DentalEncounterManager.assign_dentist()` returns `{ok: false, error: "NO DENTIST AVAILABLE"}` and prevents the room from being marked `READY`.
- Once a dentist is hired (e.g., via Phase 5 HR recruitment or `EmployeeManager.hire_role_direct("dentist", ...)`), `assign_dentist()` selects an available on-duty dentist, binds `enc.dentist_id`, and dispatches a `DENTAL_SERVICE` task through `EmployeeTaskManager`.

## Task Completion & Progression
- On encounter completion, `EmployeeTaskManager.complete_task(enc.task_id, dentist)` releases the dentist and `EmployeePerformanceManager.record_task_completed(dentist, 25)` awards fictional XP and updates performance metrics.
- On encounter cancellation, the active task is cleanly cancelled and the dentist returns to `AVAILABLE`.

## Visual Model Honesty
- `assets/characters/dentists/dentist-character.glb` is a **static mesh** (`0` bones, `0` skins). It is preserved unmodified as a workstation visual showcase without forcing incompatible humanoid animations.
