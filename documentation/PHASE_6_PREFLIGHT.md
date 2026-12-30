# Phase 6 Preflight Audit — Pharmacy Operations, Inventory & Dispensing

## 1. Existing Systems Verified (Phases 0–5)
- **Engine**: Godot `4.8.stable.official.6b1d9928d` (Mobile renderer, Jolt Physics).
- **Existing Inventory System**: None (Phase 6 introduces the authoritative `InventoryManager` and supporting managers).
- **Existing Economy System**: `GameManager.current_budget_php` + `GameManager.spend_budget()` / `add_budget()` (full `EconomyManager` deferred to Phase 9; Phase 6 exposes typed economy integration signals and hooks `GameManager` safely without creating a competing balance).
- **Existing Pharmacy Room**: `res://scenes/facilities/rhu/rooms/pharmacy_room.tscn` is already mounted inside `rhu_interior.tscn` with 5 wrapped pharmacy furniture models (`dispensing_counter.tscn`, `wall_shelving.tscn`, `medicine_drawer_wall.tscn`, `medicine_refrigerator.tscn`, `prescription_bins.tscn`) plus `pharmacist.tscn`.
- **Additional Imported Pharmacy Asset**: `res://assets/furniture/pharmacy/pharmacy-island-gondola.glb` is present and imported.
- **Missing / Unsupplied Props**: Individual loose medicine bottle/box GLBs are not separately present in `assets/medical_equipment/pharmacy/` (empty folder); visual stock density on shelves uses optimized grouped placeholder box meshes (`StockVisualDisplay`) driven by authoritative `InventoryManager` data.
- **Pharmacist Character**: `res://assets/characters/pharmacists/pharmacist-character.glb` (`scenes/characters/staff/pharmacist.tscn`) is a verified static single-mesh GLB (`0` bones, `0` skins). Preserved untouched without incompatible animations; remains on the rigging backlog.
- **Existing Managers Reused**:
  - `EmployeeManager`, `EmployeeTaskManager`, `StaffWorkstationManager`, `DepartmentStaffingManager` (Phase 5)
  - `ReceptionManager`, `PatientVisitManager`, `AppointmentManager`, `PatientQueueManager` (Phases 2–3)
  - `ConsultationManager` (Phase 4)
  - `TimeManager` (authoritative offline in-game calendar & clock)
  - `SaveManager` & `user://medical_center_data/` offline JSON persistence

## 2. Phase 5 Compatibility Adjustments Needed for Phase 6
- `EmployeeRoleCatalog`: `pharmacist` role (`required_facility_stage`) will be enabled for Stage 1 RHU (`pharmacy` department operational in Phase 6) while keeping `laboratory` (Stage 2) and `surgeon`/`paramedic` (Stage 4) locked so all Phase 5 tests continue passing unchanged.
- `StaffWorkstationManager`: Register `PharmacyCounter_01` workstation (`department_id = "pharmacy"`, `allowed_roles = ["pharmacist"]`) for Phase 6 pharmacist task assignment.
