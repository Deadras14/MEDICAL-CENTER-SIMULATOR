# Phase 1 — Player Controller Documentation

## Files
- Scene: `scenes/player/player.tscn`
- Scripts: `scripts/player/player_controller.gd`, `scripts/player/player_state.gd`, `scripts/player/player_audio.gd`
- Resources: `resources/player/player_movement_settings.tres`, `resources/player/player_configuration.tres` (mirrored at `resources/characters/player_configuration.tres`)

## Architecture
- `CharacterBody3D` on `collision_layer = 2`, `collision_mask = 1` with stable capsule (`radius = 0.34m`, `height = 1.72m`) and `floor_max_angle = 40°`.
- Movement is camera-relative (`CameraPivot.get_forward_xz()` / `get_right_xz()`) with diagonal input clamped to unit length (`<= 1.0`).
- Default speeds: Walk `3.5 m/s`, Quick Walk `5.0 m/s`, Acceleration `12.0`, Deceleration `15.0`, Rotation Speed `10.0`, no default jump.
- Micro-slide guard snaps horizontal residual speed `< 0.05 m/s` to `0.0` when input is released.
- State machine (`PlayerState.State`): `IDLE`, `WALKING`, `FAST_WALKING`, `INTERACTING`, `SITTING`, `GETTING_UP`.
- Unified input API (`set_virtual_move_input`, `set_virtual_fast_walk`, `apply_camera_look_delta`, `request_zoom`, `request_interact`) ensures desktop keyboard/mouse and mobile touch controls invoke identical logic.
- Visual model slot dynamically loads `business-man.glb` (verified rigged character with `Idle`, `Walk`, `Run`) with automatic `Y = 0` ground alignment, swappable via `player_configuration.tres`.

