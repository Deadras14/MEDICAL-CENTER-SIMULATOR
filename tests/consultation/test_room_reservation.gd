extends RefCounted


static func run(rec: ReceptionManager, cmgr: ConsultationManager, assert_fn: Callable) -> void:
	rec.registration_mgr.clear_all()
	rec.visit_mgr.clear_all()
	cmgr.clear_all()
	var v1: PatientVisitData = rec.register_walkin("Room Pat 1", "Adult", "general_consultation")["visit"]
	var v2: PatientVisitData = rec.register_walkin("Room Pat 2", "Adult", "general_consultation")["visit"]
	var r1 := cmgr.assign_patient_to_room(v1.visit_id)
	var r2 := cmgr.assign_patient_to_room(v2.visit_id)
	assert_fn.call(bool(r1["ok"]) and not bool(r2["ok"]), "RoomReservation: prevents double-reserving occupied consultation room")
	assert_fn.call(cmgr.room_mgr.get_room("consultation_room_01")["state"] == ConsultationRoomManager.RoomState.PREPARING, "RoomReservation: room transitions to PREPARING")
