extends RefCounted


static func run(em: EmployeeManager, assert_fn: Callable) -> void:
	em.clear_all()
	# Rigged cleaner (casual-man.glb) supports full NavigationAgent3D + Walk/Idle clips
	var cleaner: EmployeeData = em.hire_role_direct("cleaner", "Nav Cleaner")["employee"]
	var npc := em.get_staff_npc(cleaner.employee_id)
	assert_fn.call(npc != null and npc.anim_controller.has_valid_rig, "StaffNav: rigged cleaner has valid Skeleton3D + AnimationPlayer")
	npc.navigate_to(Vector3(-8.0, 0.05, -2.0))
	assert_fn.call(npc.navigation.has_active_destination(), "StaffNav: rigged cleaner receives active navigation destination")
	# Static doctor (female-doctor-character.glb) stays cleanly stationary without incompatible animation errors
	var doc: EmployeeData = em.hire_role_direct("general_physician", "Static Doc")["employee"]
	var doc_npc := em.get_staff_npc(doc.employee_id)
	assert_fn.call(doc_npc != null and not doc_npc.anim_controller.has_valid_rig, "StaffNav: static doctor honestly detected as unrigged without distortion")
