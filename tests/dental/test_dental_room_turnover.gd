extends RefCounted
static func run(dm: DentalEncounterManager, em: EmployeeManager, pm: PharmacyManager, assert_fn: Callable) -> void:
	dm.clear_all()
	em.clear_all()
	pm.clear_all()
	pm.inv_mgr.initialize_starter_catalog(true)
	em.hire_role_direct("dentist", "Dr. Marco Villar")
	em.hire_role_direct("cleaner", "Rico Bautista")
	var enc: DentalEncounterData = dm.create_encounter("RHU-000019", "Allan Reyes", "VIS-D019", "DENTAL-GENERAL")["encounter"]
	dm.assign_dentist(enc.encounter_id)
	dm.prepare_room_and_reserve_supplies(enc.encounter_id)
	dm.start_service(enc.encounter_id)
	dm.complete_encounter(enc.encounter_id, DentalEncounterData.DentalOutcome.COMPLETED)
	assert_fn.call(int(dm.room_mgr.get_room("dental_room_01")["state"]) == int(DentalRoomManager.RoomState.CLEANING), "DentalTurnover: room enters CLEANING after encounter")
	dm.room_mgr.complete_room_cleaning("dental_room_01", em)
	assert_fn.call(dm.room_mgr.is_room_available("dental_room_01"), "DentalTurnover: room returns to AVAILABLE after cleaning")
