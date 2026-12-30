extends RefCounted


static func run(cmgr: ConsultationManager, em: EmployeeManager, assert_fn: Callable) -> void:
	em.clear_all()
	cmgr.clear_all()
	var cleaner: EmployeeData = em.hire_role_direct("cleaner", "Clean Attendant")["employee"]
	cmgr.room_mgr.start_room_cleaning("consultation_room_01")
	assert_fn.call(not cleaner.current_task_id.is_empty(), "RoomCleaningIntegration: room CLEANING auto-assigns task to facility attendant")
	var tid := cleaner.current_task_id
	assert_fn.call(em.complete_cleaning_task(tid), "RoomCleaningIntegration: completing task finishes room cleaning")
	assert_fn.call(cmgr.room_mgr.get_room("consultation_room_01")["state"] == ConsultationRoomManager.RoomState.AVAILABLE, "RoomCleaningIntegration: room returns to AVAILABLE")
	assert_fn.call(cleaner.current_task_id.is_empty(), "RoomCleaningIntegration: attendant released for next task")
