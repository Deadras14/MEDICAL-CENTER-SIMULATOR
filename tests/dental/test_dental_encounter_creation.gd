extends RefCounted
static func run(dm: DentalEncounterManager, assert_fn: Callable) -> void:
	dm.clear_all()
	var r := dm.create_encounter("RHU-000013", "Diego Cruz", "VIS-D013", "DENTAL-PREVENTIVE")
	var enc: DentalEncounterData = r["encounter"]
	assert_fn.call(r["ok"] and enc.encounter_id == "DEN-ENC-000001", "DentalEncCreate: assigns sequential DEN-ENC-000001")
	var dup := dm.create_encounter("RHU-000013", "Diego Cruz", "VIS-D013", "DENTAL-PREVENTIVE")
	assert_fn.call(not dup["ok"], "DentalEncCreate: blocks duplicate active encounter for same visit")
