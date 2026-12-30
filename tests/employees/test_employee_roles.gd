extends RefCounted


static func run(_em: EmployeeManager, assert_fn: Callable) -> void:
	assert_fn.call(EmployeeRoleCatalog.is_role_unlocked("receptionist", 1), "EmployeeRoles: receptionist unlocked in Stage 1")
	assert_fn.call(EmployeeRoleCatalog.is_role_unlocked("general_physician", 1), "EmployeeRoles: general_physician unlocked in Stage 1")
	assert_fn.call(not EmployeeRoleCatalog.is_role_unlocked("surgeon", 1), "EmployeeRoles: surgeon locked in Stage 1")
	assert_fn.call(EmployeeRoleCatalog.is_role_unlocked("surgeon", 4), "EmployeeRoles: surgeon unlocked in Stage 4")
