# Phase 1 — Automated Test Results

**Date**: 2026-12-30  
**Engine**: Godot Engine `4.8.stable.official.6b1d9928d`  

## Phase 1 Test Suite (`res://tests/phase1_test_runner.tscn`)
**Result**: **50 PASSED, 0 FAILED**

- `tests/player/test_player_movement.gd`: PASS (rigged visual, `Idle`/`Walk`/`Run` clips, diagonal input normalization `<= 1.0`, `3.5 m/s` walk & `5.0 m/s` quick-walk speeds, movement lock).
- `tests/player/test_camera_controls.gd`: PASS (pitch min/max clamping, zoom `1.5m–5.0m` clamping, `SpringArm3D` collision mask).
- `tests/interaction/test_interaction_detection.gd`: PASS (Reception desk desktop/mobile prompts & panel payload, Dental chair seat action, LightSwitch isolated toggling, `InteractionPanelUI` open/close).
- `tests/interaction/test_door_interaction.gd`: PASS (`CLOSED -> OPENING/OPEN -> CLOSING/CLOSED`, dynamic prompts, locked door rejection).
- `tests/interaction/test_chair_interaction.gd`: PASS (enter `SITTING`, walking disabled while seated, Stand Up restores `IDLE`).
- `tests/mobile/test_mobile_input.gd`: PASS (Interact button show/hide & label update, joystick neutral reset, left/right-handed layout mirroring).
- `tests/save/test_player_save_restore.gd`: PASS (v2 save/load exact position & camera zoom restore, invalid coordinate correction to safe default spawn, Phase 0 v1 compatibility).
- `RHUWalkthrough` scene integration: PASS (`rhu_main.tscn`, `MainEntranceDoor`, `LobbyLightSwitch`, `MobileControls`, `InteractionPanel` verified).

## Phase 0 Regression Suite (`res://tests/phase0_test_runner.tscn`)
**Result**: **59 PASSED, 0 FAILED** (zero regressions).

## Limitations
- Android/iOS physical device touch & export template tests were not executed because Android SDK / iOS Xcode export templates are not configured in this environment.

