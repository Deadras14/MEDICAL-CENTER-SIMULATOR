extends RefCounted
static func run(dm: DentalEncounterManager, rhu: Node, assert_fn: Callable) -> void:
	dm.clear_all()
	var r := dm.create_encounter("RHU-000010", "Liza Gomez", "VIS-D010", "DENTAL-GENERAL")
	var enc: DentalEncounterData = r["encounter"]
	var seat := rhu.get_node_or_null("RHUInterior/Rooms/DentalRoom/DentalPatientSeat") as Marker3D
	var sres := dm.mark_patient_seated(enc.encounter_id, null, seat)
	assert_fn.call(sres["ok"] and enc.state == DentalEncounterData.EncounterState.PATIENT_SEATED, "DentalChairPos: transitions encounter to PATIENT_SEATED")
