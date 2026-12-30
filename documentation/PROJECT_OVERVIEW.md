# Project Overview — MEDICAL CENTER SIMULATOR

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
