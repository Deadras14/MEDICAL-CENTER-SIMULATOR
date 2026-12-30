# Phase 1 — Player Save & Restore System

## Files
- `autoload/save_manager.gd` (`SAVE_SCHEMA_VERSION = 2`)
- `scripts/player/player_controller.gd` (`get_save_data()`, `restore_save_data()`)
- `scripts/facilities/rhu_main_controller.gd`

## Saved Player Fields
- `position` (`[x, y, z]`) and `last_safe_position`
- `facing_yaw` (visual root yaw)
- `camera_yaw`, `camera_pitch`, `camera_zoom`
- Temporary states (such as mid-animation doors or seated state) are intentionally NOT persisted.

## Safety & Backward Compatibility
- On load, `PlayerController.restore_save_data()` validates coordinates (finite, within RHU world bounds and valid height). Invalid positions fall back to `last_safe_position` or the RHU entrance spawn (`Vector3(0, 0.1, 12.2)`).
- Fully backward-compatible with Phase 0 `schema_version = 1` saves (loads cleanly with default spawn when `"player"` key is absent).
- Atomic temp-file + rename writes prevent save corruption.

