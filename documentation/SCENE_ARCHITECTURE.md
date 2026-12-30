# Scene Architecture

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
