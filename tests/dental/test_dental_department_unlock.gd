extends RefCounted
static func run(dm: DentalEncounterManager, assert_fn: Callable) -> void:
	assert_fn.call(dm.department_config != null and dm.department_config.department_id == "dental", "DentalUnlock: dental_department.tres loaded")
	assert_fn.call(dm.is_department_unlocked(1), "DentalUnlock: dental department unlocked for Stage 1 RHU")
