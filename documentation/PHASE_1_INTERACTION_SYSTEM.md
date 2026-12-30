# Phase 1 — Universal Interaction System

## Files
- Core: `scripts/interaction/interactable.gd`, `scripts/interaction/interaction_manager.gd`
- Specialized Interactables: `door_interactable.gd`, `chair_interactable.gd`, `reception_interactable.gd`, `equipment_interactable.gd`, `light_switch_interactable.gd`
- Interactive Scenes: `scenes/interactive/door.tscn`, `scenes/interactive/light_switch.tscn`
- UI: `scenes/ui/interaction/interaction_prompt.tscn`, `scenes/ui/interaction/interaction_panel.tscn`

## Detection & Wall Occlusion
- `InteractionManager` casts a camera ray (`collision_mask = 1`) and verifies the distance from `Player.InteractionOrigin` to the hit point is `<= 2.5 m` (configurable via `player_interaction_settings.tres`).
- Solid walls block the raycast, preventing interaction through walls or with hidden/disabled objects.

## Objects Made Interactive in the Initial RHU
1. **Main Entrance Door** (`scenes/interactive/door.tscn`): Smooth Tween-animated hinged door (`CLOSED`, `OPENING`, `OPEN`, `CLOSING`) with `Open Door` / `Close Door` prompts and audio hooks.
2. **Waiting Room Chairs** (`waiting_room_chairs.tscn`): `ChairInteractable` with `SeatPoint` & `StandPoint` `Marker3D`s supporting Sit -> `SITTING` state -> Stand Up.
3. **Reception Desk** (`reception_desk.tscn`): `ReceptionInteractable` opening the reusable info panel with live facility name, department, and stage details.
4. **Dental Chair, Examination Table, Hospital Bed**: `EquipmentInteractable` opening the medical info panel with optional Sit/Try Station action.
5. **ECG Machine & Clinical Props**: `EquipmentInteractable` displaying equipment details and facility stage assignment.
6. **Room Light Switches** (`LobbyLightSwitch`, `ClinicalWingLightSwitch`): Toggle only their assigned room `OmniLight3D` group with visual LED indicator.

