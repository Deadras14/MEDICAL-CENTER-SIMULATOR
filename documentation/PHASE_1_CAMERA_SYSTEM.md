# Phase 1 — Third-Person Camera System

## Files
- Script: `scripts/player/player_camera_controller.gd`
- Settings Resource: `resources/player/player_camera_settings.tres`

## Behavior
- Hierarchy: `CameraPivot (Node3D) -> SpringArm3D -> Camera3D`.
- `SpringArm3D` uses `collision_mask = 1` (architecture) and excludes the parent `Player` RID (`add_excluded_object`) so the player capsule never blocks the camera.
- Tuned defaults: height `1.65 m`, spring length `3.6 m`, zoom range `1.5 m – 5.0 m`, vertical pitch clamped to `-45° .. +55°`, smoothing `12.0`, indoor length restore speed `6.0`.
- Supports desktop right-mouse drag + scroll wheel zoom, mobile right-side touch swipe + pinch-zoom + dedicated Zoom +/- buttons, and seamless First-Person / Third-Person toggle (`V` or HUD button).
- Live user tuning persisted via `SettingsManager` (sensitivity, Y inversion, smoothing, default zoom).

