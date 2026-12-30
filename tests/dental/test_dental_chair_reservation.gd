extends RefCounted
static func run(dm: DentalEncounterManager, assert_fn: Callable) -> void:
	dm.clear_all()
	var r1 := dm.create_encounter("RHU-000001", "Juan Santos", "VIS-D001", "DENTAL-GENERAL")
	assert_fn.call(r1["ok"] and not dm.room_mgr.is_room_available("dental_room_01"), "DentalChairRes: reserves room & single dental chair")
	var r2 := dm.create_encounter("RHU-000002", "Maria Cruz", "VIS-D002", "DENTAL-GENERAL")
	assert_fn.call(not r2["ok"], "DentalChairRes: blocks second overlapping encounter on occupied chair")
