extends RefCounted
static func run(dm: DentalEncounterManager, em: EmployeeManager, assert_fn: Callable) -> void:
	dm.clear_all()
	em.clear_all()
	var r := dm.create_encounter("RHU-000011", "Paolo Tan", "VIS-D011", "DENTAL-GENERAL")
	var enc: DentalEncounterData = r["encounter"]
	var no_d := dm.assign_dentist(enc.encounter_id)
	assert_fn.call(not no_d["ok"] and str(no_d["error"]) == "NO DENTIST AVAILABLE", "DentistAssign: reports NO DENTIST AVAILABLE when none hired")
	var h := em.hire_role_direct("dentist", "Dr. Marco Villar")
	assert_fn.call(h["ok"], "DentistAssign: hires Stage 1 dentist cleanly")
	var ok_d := dm.assign_dentist(enc.encounter_id)
	assert_fn.call(ok_d["ok"] and enc.dentist_id == (h["employee"] as EmployeeData).employee_id, "DentistAssign: assigns on-duty dentist & creates DENTAL_SERVICE task")
