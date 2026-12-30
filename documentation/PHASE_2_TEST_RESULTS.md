# Phase 2 — Automated Test Results

**Date**: 2026-12-30  
**Engine**: Godot Engine `4.8.stable.official.6b1d9928d`

## Phase 2 Automated Suite (`res://tests/phase2_test_runner.tscn`)
**Result**: **54 PASSED, 0 FAILED**

- `tests/patients/test_patient_spawn.gd`: PASS (spawning, verified rig/animations, duplicate ID rejection, max population cap `6`, cleanup).
- `tests/patients/test_patient_state_machine.gd`: PASS (valid transition chain + blocking illegal `WALKING_TO_EXIT -> CALLED` and transitions out of `LEFT`).
- `tests/patients/test_patient_navigation.gd`: PASS (`RHUNavigationRegion`, `NavigationMesh` `0.42m` agent radius, destination assignment & clear).
- `tests/patients/test_patient_queue.gd`: PASS (sequential tickets `001..003`, single-ticket enforcement, spaced queue positions, FIFO pop, removal updates).
- `tests/patients/test_waiting_seats.gd`: PASS (6 seats discovered, distinct assignment, single-seat limit, `OCCUPIED` lock, release back to `AVAILABLE`).
- `tests/patients/test_patient_calling.gd`: PASS (`NO PATIENTS WAITING`, calling `#001`, seat release on call, consultation slot lock, `complete_demo_service()` exit routing).
- `tests/patients/test_patient_patience.gd`: PASS (expiry transitions to `WALKING_TO_EXIT`, releases seat, removes queue ticket).
- `tests/patients/test_patient_departure.gd`: PASS (active count maintained while walking out, decremented only upon reaching `LEFT`).
- `tests/patients/test_patient_save_restore.gd`: PASS (`SaveManager v3` save/load exact 2 patients, occupied seat preservation, queue rebuild, zero duplicates on repeated load).
- **6-Patient Simultaneous CPU Benchmark**: 6 rigged `PatientNPC`s × 30 physics ticks = **0.74 ms total (0.025 ms/tick avg)** on desktop headless CPU (physical mobile device FPS profiling still required on Android/iOS hardware).
- **Player-Patient Interaction & UI**: PASS (`PatientInteractable` panel payload, `PatientQueueDisplay`, `PatientAIDebugger` verified).

## Regression Verification
- **Phase 1 Suite** (`res://tests/phase1_test_runner.tscn`): **50 PASSED, 0 FAILED**.
- **Phase 0 Suite** (`res://tests/phase0_test_runner.tscn`): **59 PASSED, 0 FAILED**.
- **Combined Total**: **163 PASSED, 0 FAILED**.
