# MEDICAL CENTER SIMULATOR

<p align="center">
  <img src="assets/ui/icons/game_logo.png" alt="Medical Center Simulator Logo" width="160" />
</p>

An original offline single-player 3D Filipino medical center management and simulation game built in **Godot 4.8** (Mobile renderer, Jolt Physics) for **Android** and **iOS**.

Begin by operating a modest **Barangay Rural Health Unit (RHU)** and grow it step by step into a **Modern Multi-Specialty Hospital**.

---

## Implemented Systems (Phases 0–5)

- **Phase 0 — Project Foundation & Asset Pipeline**: Automated extraction (`tools/asset_extractor.py`), 147 unique 3D models, PBR materials, initial Filipino RHU exterior & interior (`scenes/facilities/rhu/rhu_main.tscn`), 5 autoloads (`GameManager`, `SaveManager`, `SettingsManager`, `SceneManager`, `AudioManager`), QA Asset Gallery & Animation Lab.
- **Phase 1 — Player Controller, Camera, Mobile Controls & Interactions**: `CharacterBody3D` player controller, `SpringArm3D` third-person/first-person camera, multitouch mobile virtual joystick & touch camera region, universal interaction system (doors, chairs, reception desk, medical equipment, light switches).
- **Phase 2 — Autonomous Patient NPC AI & Navigation**: `NavigationAgent3D` pathfinding over `rhu_navigation_mesh.tres`, 19-state patient state machine, reception queue, waiting seat allocation, calling, patience timers, departure, and `F3` Patient AI Debugger.
- **Phase 3 — Registration, Appointments & Offline Records**: `TimeManager` offline calendar/clock, fictional patient profiles (`RHU-000001+`), visit records (`VIS-000001+`), appointment scheduling (`APT-000001+`) with double-booking prevention, walk-in registration, department queues, Reception Dashboard UI, and `F4` Reception Debugger.
- **Phase 4 — Consultation & Treatment-Room Simulation**: Consultation & treatment encounter workflow (`ENC-000001+`), room reservation & cleaning turnover, room preparation checklists, fictional dialogue, non-clinical visit outcomes, service statistics, and `F5` Consultation Debugger.
- **Phase 5 — Staff Recruitment, Schedules, Payroll & Staff AI**: Stage-gated employee roles, recruitment pool (`CND-000001+`), employment contracts (`CTR-000001+`), weekly work schedules (`SCH-000001+`), attendance, 14-state autonomous staff AI, workstations, role-gated tasks, break/energy management, fictional `₱` payroll, offline JSON persistence, Staff Management UI, and `F6` Staff AI Debugger.
- **UI Polish & Loading Screen**: Stylized Filipino RHU hero backdrop, custom game logo, animated threaded loading screen (`SceneManager` + `ResourceLoader.load_threaded_request`).

---

## Opening & Running in Godot 4.8

1. Open `/project.godot` in **Godot 4.8**.
2. Press **Play** to launch from `scenes/main/main_menu.tscn`.
3. Run automated test suites headless:
   ```bash
   godot --headless --path . res://tests/phase0_test_runner.tscn
   godot --headless --path . res://tests/phase1_test_runner.tscn
   godot --headless --path . res://tests/phase2_test_runner.tscn
   godot --headless --path . res://tests/phase3_test_runner.tscn
   godot --headless --path . res://tests/phase4_test_runner.tscn
   godot --headless --path . res://tests/phase5_test_runner.tscn
   ```
   All 6 suites pass (**329/329 automated tests, 0 failures**).

> **Note**: All patient profiles, staff contracts, salaries (`₱`), and consultations are strictly fictional entertainment gameplay systems.
