extends RefCounted


static func run(em: EmployeeManager, assert_fn: Callable) -> void:
	em.clear_all()
	var rec: EmployeeData = em.hire_role_direct("receptionist", "Task Rec")["employee"]
	var doc: EmployeeData = em.hire_role_direct("general_physician", "Task Doc")["employee"]
	var doc_task := em.task_mgr.create_task("CONSULTATION", "general_physician", Vector3(-10, 0, -4), "DoctorDesk_01", 1)
	# Receptionist rejected for physician task
	var bad := em.task_mgr.assign_task(str(doc_task["task_id"]), rec)
	assert_fn.call(not bool(bad["ok"]), "EmployeeTask: blocks receptionist from physician task")
	# Physician accepted -> complete -> released
	var good := em.task_mgr.assign_task(str(doc_task["task_id"]), doc)
	assert_fn.call(bool(good["ok"]) and doc.current_task_id == str(doc_task["task_id"]), "EmployeeTask: assigns eligible physician task")
	assert_fn.call(em.task_mgr.complete_task(str(doc_task["task_id"]), doc) and doc.current_task_id.is_empty(), "EmployeeTask: completing task releases employee")
