# Phase 1 — Player Animation Integration

## Files
- Script: `scripts/player/player_animation_controller.gd`
- Default Player Visual: `res://assets/characters/patients/business-man.glb` (via `resources/player/player_configuration.tres`)

## Verified Animation Clips
- `business-man.glb` (and `business-woman.glb`, `casual-man.glb`, `casual-woman.glb`) contain a verified 19-node `Skeleton3D` and `AnimationPlayer` with **3 clips**: `Idle`, `Walk`, `Run`.
- `PlayerAnimationController` maps `IDLE -> Idle`, `WALKING -> Walk`, `FAST_WALKING -> Run`, and synchronizes playback `speed_scale` to real `CharacterBody3D` horizontal speed to eliminate foot sliding.
- If a model lacks `Sitting Idle` or `Pick Up` (which exist in `mannequin-man-36anims.glb` / `mannequin-woman-36anims.glb` but not in `business-man.glb`), the controller falls back cleanly to `Idle` without errors.

## Rigging Limitations Preserved Honestly
- The 10 medical staff GLBs and `hospital-patient-in-gown.glb` remain **static single-mesh GLBs (0 bones, 0 skins)**. They are preserved untouched and are NOT forced to play incompatible humanoid animations.
- Dedicated `Sit Down`, `Stand Up`, `Lie Down`, and `Open Door` clips remain unavailable until the Vinish.Dev 143 Animation Library or custom retargeted clips are supplied.

