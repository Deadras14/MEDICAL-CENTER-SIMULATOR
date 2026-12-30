class_name PlayerInteractionSettings
extends Resource
## Tunable raycast & target-selection parameters for the universal interaction system.

@export var max_distance: float = 2.5
@export var sticky_target_bias: float = 0.15
@export var ray_collision_mask: int = 1
@export var require_line_of_sight: bool = true

