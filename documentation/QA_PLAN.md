# QA & Validation Plan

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
