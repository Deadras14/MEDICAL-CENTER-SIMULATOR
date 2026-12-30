#!/usr/bin/env python3
"""
Generates and synchronizes the Phase 0 documentation suite in documentation/.
All claims strictly reflect actually created files, extracted assets, and real test results.
"""

import shutil
from pathlib import Path

ROOT = Path("/Users/emerson/medical-center-simulator")
DOCS = ROOT / "documentation"
CAT = ROOT / "assets/_catalog"
DOCS.mkdir(parents=True, exist_ok=True)

# Copy live catalog reports so documentation/ stays 100% in sync with res://assets/_catalog/
CATALOG_COPIES = [
    ("asset_inventory.md", "ASSET_INVENTORY.md"),
    ("asset_usage_map.md", "ASSET_USAGE_MAP.md"),
    ("asset_import_report.md", "ASSET_IMPORT_REPORT.md"),
    ("asset_license_manifest.md", "ASSET_LICENSES.md"),
    ("missing_assets.md", "MISSING_ASSETS.md"),
]
for src_name, dst_name in CATALOG_COPIES:
    src = CAT / src_name
    if src.exists():
        shutil.copy2(src, DOCS / dst_name)

# Append Blender glTF/EXR conversion details to ASSET_IMPORT_REPORT.md
import_rep = DOCS / "ASSET_IMPORT_REPORT.md"
if import_rep.exists():
    with open(import_rep, "a", encoding="utf-8") as f:
        f.write(
            "\n## Godot 4.8 Runtime Compatibility Conversions\n\n"
            "During Godot 4.8 headless import validation, two technical incompatibilities were discovered and resolved cleanly while preserving 100% of original untouched source files in `assets/_source_imports/`:\n\n"
            "1. **Quantized / Meshopt GLB Models**: `model.glb` (`consultation_room_source.glb`), `model (1).glb` (`six_bed_ward_source.glb`), and `reception-desk-v2-lod0.glb` required `KHR_mesh_quantization` / `EXT_meshopt_compression`. Runtime copies were re-exported via Blender 5.3.1 (`tools/convert_runtime_assets.py`) to standard unquantized glTF 2.0 `.glb` files.\n"
            "2. **DWAA OpenEXR PBR Maps**: Poly Haven `.exr` normal and roughness maps (`white_stucco`, `concrete_floor_worn_001`, `oak_wood_planks`, `blue_metal_plate`) were converted via Blender 5.3.1 to mobile-optimized 2K/1K 16-bit PNGs (`Non-Color` colorspace).\n"
        )

FILES = {
    "PROJECT_OVERVIEW.md": """# Project Overview — MEDICAL CENTER SIMULATOR

- **Title**: MEDICAL CENTER SIMULATOR
- **Engine**: Godot 4.8 (`4.8.stable.official.6b1d9928d`)
- **Primary Platforms**: Android & iOS (100% Offline Core Game)
- **Renderer**: Mobile (`renderer/rendering_method="mobile"`, ETC2/ASTC VRAM compression enabled)
- **Physics**: Jolt Physics 3D
- **Setting**: Fictional Filipino community town starting with a modest Barangay Rural Health Unit (RHU)

## Core Vision

The player begins operating a modest Filipino Rural Health Unit (Stage 1) with limited staff, basic equipment, and a municipal starting budget (PHP 150,000). Through facility upgrades, staffing, clinical services, and management decisions, the center expands across 5 stages into a Modern Multi-Specialty Hospital.

## Phase 0 Scope Delivered

- Automated asset extraction, deduplication, and cataloging (`tools/asset_extractor.py`).
- Godot 4.8 project structure, 5 core Autoload managers, and offline JSON save/load foundation.
- 11 configured PBR & Glass `StandardMaterial3D` resources (including clean polished-concrete clinic flooring).
- 58 wrapper `.tscn` scenes for rooms, medical equipment, furniture, characters, and vegetation.
- Playable Initial Filipino RHU (`scenes/facilities/rhu/rhu_main.tscn`) with exterior, interior, 8 rooms, player prototype (FP/TP camera), and interaction raycast.
- Clean medical UI foundation (Main Menu, New Game, Settings, Loading Screen, HUD).
- QA Development Tools: Asset Gallery (`asset_gallery.tscn`) and Character Animation Lab (`character_animation_lab.tscn`).
""",
    "GAME_DESIGN_DOCUMENT.md": """# Game Design Document (Phase 0 Foundation)

## 1. High Concept

**MEDICAL CENTER SIMULATOR** is an offline 3D management and life-simulation game set in a fictional Filipino town. Players manage day-to-day community healthcare operations—starting at a Rural Health Unit—and grow into a multi-specialty hospital.

## 2. Core Gameplay Loop (Phase 1+ Target)

1. **Open Clinic**: Patients arrive as walk-ins or scheduled appointments.
2. **Registration & Triage**: Reception logs patient details; triage records basic vitals (weight, BP, temperature).
3. **Consultation & Treatment**: Doctors, nurses, and dentists provide simplified, fictional entertainment-focused care.
4. **Pharmacy & Exit**: Patients pick up prescribed medicines and depart, boosting community reputation and facility funding.
5. **Reinvest & Expand**: Purchase new equipment, hire staff, and unlock Stages 2–5.

## 3. Disclaimer

All clinical interactions are fictional, simplified, and designed strictly as entertainment gameplay rather than real medical training or diagnosis.
""",
    "ART_DIRECTION.md": """# Art Direction — Stylized Realistic 3D

## Visual Identity

- **Style**: Stylized Realistic 3D with realistic proportions, clean geometry, optimized PBR materials, and warm tropical daylight.
- **Primary Palette**: Warm White, Medical White, Soft Teal (`#248A94`), Light Blue, Light Grey, Natural Oak, Stainless Steel.
- **Lighting**: Warm tropical sun (`DirectionalLight3D` with soft shadows) paired with shadowless soft interior fill lights for mobile performance.

## Material Guidelines

- **Interior Clinic Floors**: Clean smooth polished concrete (`assets/materials/floors/clean_clinic_floor.tres`). Worn concrete is strictly restricted to exterior sidewalks and service areas.
- **Walls**: White stucco (`assets/materials/walls/white_stucco.tres`) with soft teal wainscoting accents (`assets/materials/walls/teal_accent_wall.tres`).
- **Glass**: Four reusable materials (`clear_glass`, `frosted_glass`, `blue_tinted_glass`, `reflective_glass`) placed sparingly to minimize mobile transparent overdraw.
- **Vegetation**: Filipino tropical flora (`coconut-palm-tree`, `areca-palm`, `potted-monstera`, Quaternius tropical bushes/ferns). Temperate pine/birch/dead trees are excluded from the RHU.
""",
    "RHU_LAYOUT.md": """# Initial Filipino Rural Health Unit (RHU) Layout

## Footprint & Circulation

- **Building Size**: 24.0m (W) × 16.0m (D) × 3.2m (H), single-story modest community health center.
- **Main Entrance**: Centered 2.6m unobstructed clear-glass entryway facing south (`+Z`) onto the concrete sidewalk, drop-off pad, and local road.
- **Central Corridor**: 3.0m wide wheelchair-accessible circulation spine connecting front public areas to all 6 rear clinical/support rooms.

## Room Status (Honest Implementation Ledger)

| Room | Scene | Status | Integrated Assets |
|---|---|---|---|
| Reception & Registration | `rooms/reception_room.tscn` | Furnished (missing desktop PC prop) | `reception_desk`, `office_chair`, `filing_cabinet`, `hand_sanitizer_stand`, `potted_monstera`, `nurse_white_uniform` |
| Waiting Area & Triage | `rooms/waiting_room.tscn` | Furnished | 2× `waiting_room_chairs`, `wheelchair`, `areca_palm`, `casual_man` (rigged), `casual_woman` (rigged), `office_desk`, `blood_pressure_monitor`, `bathroom_scale` |
| Consultation Room | `rooms/consultation_room.tscn` | Furnished (missing desktop PC prop) | `examination_table`, `office_desk`, `office_chair`, `blood_pressure_monitor`, `hand_sanitizer_stand`, `female_doctor`, frosted glass partition |
| Treatment Room | `rooms/treatment_room.tscn` | Furnished | `hospital_bed`, `ecg_machine`, `privacy_screen`, `bedside_cabinet`, `biohazard_bin`, `male_nurse` |
| Dental Room | `rooms/dental_room.tscn` | Furnished | `dental_chair`, `bedside_cabinet`, `biohazard_bin`, `dentist` |
| Pharmacy / Medicine Room | `rooms/pharmacy_room.tscn` | Furnished | `dispensing_counter`, `wall_shelving`, `medicine_drawer_wall`, `medicine_refrigerator`, `prescription_bins`, `pharmacist` |
| Staff Office & Break Area | `rooms/staff_room.tscn` | **Partial (Greybox Break Table)** | `office_desk`, `office_chair`, `filing_cabinet`, `wooden_bookshelf` + oak greybox break table placeholder |
| Public Restroom | `rooms/restroom.tscn` | Furnished | `toilet`, `pedestal_basin`, `mirror_cabinet`, `hand_sanitizer_stand` |
| Exterior & Landscaping | `rhu_exterior.tscn` | Architectural Shell + Props | White stucco shell, blue metal roof, teal canopy, `RURAL HEALTH UNIT` 3D sign, 4× `coconut_palm`, 2× `areca_palm`, Quaternius bushes/ferns, 2× `street_light`, `park_bench`, `wheeled_trash_bin`, worn concrete sidewalk, asphalt road |
""",
    "FACILITY_PROGRESSION.md": """# Facility Progression (Stages 1–5)

1. **Stage 1 — Small Rural Health Unit** (Implemented in Phase 0): Reception, Waiting & Triage, Consultation, Basic Treatment (Bed + ECG), Dental Chair, Basic Pharmacy, Staff Office, Public Restroom.
2. **Stage 2 — Expanded Rural Health Unit** (Assets cataloged & wrapped): Diagnostic Laboratory (`lab-bench`, `lab-fridge`, `microscope`, `centrifuge`, `analytical-balance`, `test-tube-rack`, `female-scientist`), Ultrasound (`ultrasound_machine`), Patient Monitor (`patient_monitor`), Dental X-Ray (`dental_xray`), Retail Pharmacy Gondola (`pharmacy-island-gondola`), Modern Reception V2 (`reception_desk_v2`).
3. **Stage 3 — Private Medical Clinic** (Assets cataloged & wrapped): Radiology X-Ray (`xray_machine`), Emergency Stretcher (`stretcher`), Private Clinic Exterior reference (`medical-clinic.glb`).
4. **Stage 4 — Community Hospital** (Assets cataloged & wrapped): Six-Bed Inpatient Ward (`scenes/facilities/rooms/six_bed_ward.tscn`), Surgeon (`female_surgeon`), Paramedic (`female_paramedic`).
5. **Stage 5 — Modern Multi-Specialty Hospital** (Assets cataloged & wrapped): CT Scanner (`ct_scanner`) and expanded multi-department hospital wings.
""",
    "SCENE_ARCHITECTURE.md": """# Scene Architecture

- **Main Entry**: `scenes/main/main_menu.tscn`
- **Playable World**: `scenes/facilities/rhu/rhu_main.tscn`
  - `rhu_exterior.tscn` (shell, signage, sidewalk, road, tropical landscaping)
  - `rhu_interior.tscn` (clean clinic floor, partitions, interior fill lights, 8 room scenes)
  - `scenes/player/player.tscn` (CharacterBody3D, SpringArm3D FP/TP camera, RayCast3D interaction)
  - `scenes/ui/hud.tscn` (facility status bar, interaction prompt, feedback toast)
- **Pre-Assembled Room Modules**:
  - `scenes/facilities/rooms/consultation_room.tscn` (wraps `consultation_room_source.glb`)
  - `scenes/facilities/rooms/six_bed_ward.tscn` (wraps `six_bed_ward_source.glb`)
- **Asset Wrappers**: 58 modular `.tscn` scenes under `scenes/equipment/`, `scenes/furniture/`, `scenes/characters/`, `scenes/environment/` using `AssetWrapper` (`scripts/utilities/asset_wrapper.gd`) for consistent scale and `Y = 0` ground alignment.
- **QA Scenes**:
  - `scenes/development/asset_gallery.tscn`
  - `scenes/development/character_animation_lab.tscn`
""",
    "SYSTEM_ARCHITECTURE.md": """# System Architecture

## Active Phase 0 Autoloads (`autoload/`)

1. **`GameManager`**: Global game state (`BOOT`, `MAIN_MENU`, `LOADING`, `PLAYING`, `PAUSED`, `DEV_GALLERY`, `DEV_ANIMATION_LAB`), facility stage (1–5), day counter, PHP budget, reputation, serialization.
2. **`SaveManager`**: Offline local JSON save/load under `user://saves/`, schema versioning (`v1`), atomic temp-file + rename writes, payload validation.
3. **`SettingsManager`**: Persistent `user://settings.cfg` for audio volumes, `LOW`/`MEDIUM`/`HIGH` mobile graphics presets, FP/TP camera mode, and `en`/`fil` language preference.
4. **`SceneManager`**: Safe scene transitions, loading screen overlay support, error signals.
5. **`AudioManager`**: Master, Music, SFX, Ambience, and UI channels wired to Kenney Interface Sounds OGG clips.

## Future System Contracts (`scripts/management/system_interfaces.gd`)

Documented interface stubs prepared for Phase 1+: `FacilityManagerInterface`, `RoomManagerInterface`, `DepartmentManagerInterface`, `PatientManagerInterface`, `EmployeeManagerInterface`, `AppointmentManagerInterface`, `InventoryManagerInterface`, `EconomyManagerInterface`, `ConstructionManagerInterface`, `ReputationManagerInterface`, `QuestManagerInterface`, `TimeManagerInterface`.
""",
    "CHARACTER_ANIMATION_PLAN.md": """# Character & Animation Integration Plan

## Verified Character Classification

### 1. Rigged & Animated Characters (8 Unique Models)
- **4 Rigged Patients**: `casual-man.glb`, `casual-woman.glb`, `business-man.glb`, `business-woman.glb` — 19-node skeleton, 1 skin, 3 clips (`Idle`, `Walk`, `Run`). Ready for immediate locomotion in Phase 1.
- **2 Full-Library Mannequins**: `mannequin-man-36anims.glb`, `mannequin-woman-36anims.glb` — 36 humanoid animations covering Locomotion (`Idle`, `Walk`, `Run`, `Walk Backward`), Idle Variations (`Look Around`, `Thinking`, `Shrug`), Social (`Wave`, `Pointing`, `Talking On Phone`, `Bow`), Seated (`Sitting Idle`), and Interactions (`Pick Up`, `Push`).
- **2 Vinish Reference Mannequins**: `vd-mannequin-man.glb`, `vd-mannequin-woman.glb` — 4 clips (`Walk`, `Run`, `Idle`, `Wave`).

### 2. Static Medical Staff & Gown Patient Models (11 Models — Rigging Required)
`dentist-character.glb`, `female-doctor-character.glb`, `male-doctor-character.glb`, `female-paramedic.glb`, `female-scientist-in-lab-coat.glb`, `female-surgeon-in-scrubs.glb`, `male-nurse-in-scrubs.glb`, `nurse-in-scrubs.glb`, `nurse-in-white-uniform.glb`, `pharmacist-character.glb`, `hospital-patient-in-gown.glb`.

- **Technical Finding**: Single-mesh static GLBs with `0` skins and `0` animations.
- **Phase 0 Handling**: Preserved untouched, wrapped as static character scenes with flush ground alignment, and NEVER falsely labeled as animated.
- **Phase 1 Rigging Workflow**: Auto-rig each preserved GLB in Blender/AccuRIG/Mixamo with a standard humanoid `Skeleton3D`, verify rest pose and clothing weights, then retarget the 36-clip library via Godot's `BoneMap` (`SkeletonProfileHumanoid`).

### 3. Missing Animation Pack
- The **Vinish.Dev 143 Animation Library** was not present in the supplied files. Clinical-specific clips (`Typing`, `Sit Down`, `Stand Up`, `Lie Down`, `Get Up`, `Open Door`) are logged in `MISSING_ASSETS.md`.
""",
    "DATA_ARCHITECTURE.md": """# Data Architecture

- **Typed Godot Resources**:
  - `resources/characters/patient_data.gd` (`PatientData`: unique ID, display name, age category, appearance path, walk-in/appointment type, queue number, department, task, state enum, patience ratio).
  - `resources/characters/staff_data.gd` (`StaffData`: unique ID, display name, role enum, appearance path, animation source, `is_rigged` flag, department, schedule, activity, employment status).
- **Offline JSON Data Tables (`data/`)**:
  - `data/patients/sample_patients.json` (fictional Filipino patient sample data).
  - `data/staff/sample_staff.json` (fictional RHU staff roster).
  - `data/facilities/facility_progression.json` (Stages 1–5 rooms & equipment unlocks).
- **Localization (`localization/`)**:
  - `localization/en/strings.json` (English)
  - `localization/fil/strings.json` (Filipino)
- **Offline Saves**: Versioned JSON files stored locally in `user://saves/<slot>.json`.
""",
    "MOBILE_OPTIMIZATION.md": """# Mobile Optimization Report (Android & iOS)

## Renderer & Compression
- **Renderer**: Godot 4.8 **Mobile** renderer (`renderer/rendering_method="mobile"`).
- **VRAM Compression**: `textures/vram_compression/import_etc2_astc=true` enabled for Android (ETC2) and iOS (ASTC).
- **Export Templates**: Android SDK / iOS Xcode export templates were NOT tested or exported during Phase 0; real on-device profiling is required before promising target FPS.

## Optimizations Implemented in Phase 0
1. **Texture Downscaling**: 4K source textures preserved in `_source_imports/` behind `.gdignore`; runtime textures resized to 2K (walls/floors/facade) and 1K (wood/metal/nature).
2. **Duplicate Format Exclusion**: Quaternius FBX/OBJ copies and 49 duplicate mannequin downloads excluded from Godot runtime import via `.gdignore`.
3. **Lighting Budget**: Single shadow-casting `DirectionalLight3D` (tropical sun, 55m max shadow distance); interior `OmniLight3D` nodes have `shadow_enabled = false`.
4. **Quality Presets (`SettingsManager`)**:
   - `LOW`: 0.75× 3D render scale, MSAA off, 1024 shadow atlas.
   - `MEDIUM`: 0.90× 3D render scale, 2× MSAA, 2048 shadow atlas.
   - `HIGH`: 1.00× 3D render scale, 4× MSAA, 4096 shadow atlas.
5. **Collision**: Simple `BoxShape3D` colliders on architectural walls and interactable equipment wrappers.
""",
    "QA_PLAN.md": """# QA & Validation Plan

## Automated Test Suite (`tests/phase0_test_runner.tscn`)
Executed headlessly via Godot 4.8 (`--headless res://tests/phase0_test_runner.tscn`):
1. Autoload initialization check (all 5 singletons).
2. PBR & Glass material load verification (all 11 `.tres` resources).
3. Core scene load & instantiation verification (all 19 scenes: Main Menu, HUD, Loading, Player, 8 RHU rooms, RHU Exterior/Interior/Main, Consultation & Ward modules, Asset Gallery, Animation Lab).
4. Equipment, reception, and character wrapper scene verification.
5. Rigged animation clip verification (`mannequin-man-36anims.glb`: Skeleton3D + 36 clips).
6. Offline `SaveManager` write/read/validate/delete round-trip.
7. `SettingsManager` `LOW`/`MEDIUM`/`HIGH` preset switching.
8. `PatientData` and `StaffData` serialization checks.

## Manual Visual QA Checklist (In Godot Editor)
- Open `asset_gallery.tscn` and inspect each category.
- Open `character_animation_lab.tscn` and verify `Idle`/`Walk`/`Run` crossfading.
- Walk through `rhu_main.tscn` in both First-Person and Third-Person modes (`V`), verifying unobstructed doorways, flush floor alignment, and `[E]` interaction prompts.
""",
    "DEVELOPMENT_ROADMAP.md": """# Development Roadmap

- **Phase 0 (Completed)**: Project foundation, asset extraction & cataloging, PBR/glass materials, 58 wrapper scenes, initial Filipino RHU, player/interaction prototype, core autoloads & offline save, QA gallery & animation lab, documentation.
- **Phase 1 (Recommended Next)**: Core RHU Gameplay Loop — TimeManager, PatientManager (spawning & NavMesh pathfinding for rigged patients), Reception check-in & Triage interaction gameplay, Consultation/Dental/Pharmacy service timers, EconomyManager (PHP income/expenses), and rigging the 10 static medical staff models.
- **Phase 2**: RHU Expansion (Stage 2) — Diagnostic Lab gameplay, Ultrasound, Staff hiring & scheduling, Inventory & vaccine cold-chain management, and mobile touch virtual joystick/interaction HUD.
- **Phase 3**: Private Clinic & Community Hospital (Stages 3–4) — Construction/placement mode, Radiology X-Ray, 6-Bed Inpatient Ward integration, Emergency Stretcher & Paramedics.
- **Phase 4**: Modern Multi-Specialty Hospital (Stage 5) & Mobile Release — CT Scanner suite, multi-floor expansion, Android/iOS export profiling, audio ambience pass, and license audit finalization.
""",
}

for fname, content in FILES.items():
    (DOCS / fname).write_text(content.strip() + "\n", encoding="utf-8")

print(f"Generated/synced {len(CATALOG_COPIES) + len(FILES)} documentation files in documentation/.")
