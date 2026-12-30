class_name RHUStaffConfiguration
extends Resource
## Configurable staffing capacity limits per facility stage (1-5).

@export var stage_staff_capacity: Dictionary = {
	1: 5,
	2: 9,
	3: 14,
	4: 24,
	5: 40,
}
@export var max_active_staff_npcs: int = 5
@export var default_candidate_pool_size: int = 6


func get_capacity_for_stage(stage: int) -> int:
	return int(stage_staff_capacity.get(stage, 5))
