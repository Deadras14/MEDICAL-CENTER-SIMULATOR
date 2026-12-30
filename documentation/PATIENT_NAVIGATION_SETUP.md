# Patient Navigation Setup

## Navigation Mesh & Region
- **Scene**: `scenes/navigation/rhu_navigation.tscn` (`RHUNavigationRegion` extending `NavigationRegion3D`).
- **Resource**: `resources/navigation/rhu_navigation_mesh.tres`.
- **Settings**: `geometry_parsed_geometry_type = PARSED_GEOMETRY_STATIC_COLLIDERS` (`geometry_collision_mask = 1`), `cell_size = 0.25`, `cell_height = 0.25`, `agent_radius = 0.42 m`, `agent_height = 1.8 m`, `agent_max_climb = 0.25 m`, `agent_max_slope = 38°`.
- **Runtime Baking & Synchronization**: Bakes on scene startup from actual RHU static architecture/furniture colliders and emits `navigation_ready`. `PatientNavigation.is_map_synchronized()` verifies `NavigationServer3D.map_get_iteration_id(map_rid) > 0` before following path points.
- **Collision Isolation**:
  - Architecture & Furniture: Layer `1`
  - Player: Layer `2`, Mask `1`
  - Patient NPCs: Layer `4`, Mask `1` (never deadlock the player or each other while respecting all walls and furniture)
  - Patient `InteractionBody`: Layer `1`, Mask `0` (detected by player `InteractionRay`).
