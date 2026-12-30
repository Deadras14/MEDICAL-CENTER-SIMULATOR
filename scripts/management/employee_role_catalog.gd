class_name EmployeeRoleCatalog
extends RefCounted
## Provides unlocked employee role definitions aligned with facility progression (Stages 1-5).

static var _roles: Dictionary = {}


static func _ensure_loaded() -> void:
	if not _roles.is_empty():
		return
	_add("receptionist", "Receptionist", "Operates RHU front desk, registration, and check-in.", "reception", 1, "reception", 16000,
		["res://assets/characters/patients/business-woman.glb", "res://assets/characters/nurses/nurse-in-white-uniform.glb"], true)
	_add("general_physician", "General Physician", "Conducts fictional general consultation encounters.", "general_consultation", 1, "consultation", 36000,
		["res://assets/characters/doctors/female-doctor-character.glb", "res://assets/characters/doctors/male-doctor-character.glb"], false)
	_add("nurse", "Nurse", "Assists patient flow, room preparation, and treatment support.", "basic_treatment", 1, "nurse_station", 22000,
		["res://assets/characters/nurses/nurse-in-scrubs.glb", "res://assets/characters/nurses/male-nurse-in-scrubs.glb", "res://assets/characters/nurses/nurse-in-white-uniform.glb"], false)
	_add("dentist", "Dentist", "Operates the RHU dental room and dental service encounters.", "dental", 1, "dental", 32000,
		["res://assets/characters/dentists/dentist-character.glb"], false)
	_add("cleaner", "Facility Attendant", "Handles abstract room cleaning and facility turnover.", "facility_support", 1, "cleaning", 14000,
		["res://assets/characters/patients/casual-man.glb", "res://assets/characters/patients/casual-woman.glb"], true)
	# Future facility stage roles (locked in Stage 1 RHU)
	_add("pharmacist", "Pharmacist", "Manages RHU pharmacy inventory, purchasing, and fictional order dispensing.", "pharmacy", 1, "pharmacy", 26000,
		["res://assets/characters/pharmacists/pharmacist-character.glb"], false)
	_add("lab_technician", "Laboratory Technician", "Operates diagnostic laboratory equipment.", "laboratory", 2, "laboratory", 25000,
		["res://assets/characters/scientists/female-scientist-in-lab-coat.glb"], false)
	_add("diagnostic_technician", "Diagnostic Technician", "Operates RHU basic diagnostic and patient monitoring stations.", "diagnostic", 1, "diagnostic", 24000,
		["res://assets/characters/scientists/female-scientist-in-lab-coat.glb"], false)
	_add("radiology_technician", "Radiology Technician", "Operates advanced imaging stations in upgraded hospital facilities.", "diagnostic", 4, "diagnostic", 30000,
		["res://assets/characters/scientists/female-scientist-in-lab-coat.glb"], false)
	_add("paramedic", "Paramedic", "Community hospital emergency transport support.", "emergency", 4, "emergency", 24000,
		["res://assets/characters/paramedics/female-paramedic.glb"], false)
	_add("surgeon", "Surgeon", "Hospital surgical specialist.", "surgery", 4, "surgery", 48000,
		["res://assets/characters/doctors/female-surgeon-in-scrubs.glb"], false)


static func _add(rid: String, dname: String, desc: String, dept: String, stage: int, ws: String, sal: int, apps: Array[String], rigged: bool) -> void:
	var r := EmployeeRoleDefinition.new()
	r.role_id = rid
	r.display_name = dname
	r.description = desc
	r.eligible_department = dept
	r.required_facility_stage = stage
	r.required_workstation_type = ws
	r.default_salary_php = sal
	r.appearance_paths = apps
	r.is_rigged_appearance = rigged
	_roles[rid] = r


static func get_role(role_id: String) -> EmployeeRoleDefinition:
	_ensure_loaded()
	return _roles.get(role_id, null) as EmployeeRoleDefinition


static func get_unlocked_roles(facility_stage: int = 1) -> Array[EmployeeRoleDefinition]:
	_ensure_loaded()
	var out: Array[EmployeeRoleDefinition] = []
	var keys := _roles.keys()
	keys.sort()
	for k in keys:
		var r: EmployeeRoleDefinition = _roles[k]
		if r.enabled and r.required_facility_stage <= facility_stage:
			out.append(r)
	return out


static func is_role_unlocked(role_id: String, facility_stage: int = 1) -> bool:
	var r := get_role(role_id)
	return r != null and r.enabled and r.required_facility_stage <= facility_stage
