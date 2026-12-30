class_name PatientRegistrationManager
extends Node
## Manages permanent fictional patient profiles (RHU-000001+), duplicate prevention, validation, and safe editing.

signal profile_created(profile: PatientProfileData)
signal profile_updated(profile: PatientProfileData)
signal profile_archived(patient_id: String)
signal validation_error(message: String)

var _profiles: Dictionary = {} # patient_id -> PatientProfileData
var next_patient_number: int = 1
var duplicate_id_warnings: int = 0


func register_patient(display_name: String, age_category: String = "Adult", preferred_name: String = "", remarks: String = "") -> Dictionary:
	var clean_name := display_name.strip_edges()
	if clean_name.is_empty():
		var err := "Patient display name cannot be blank."
		validation_error.emit(err)
		return {"ok": false, "error": err, "profile": null}

	if not PatientProfileData.VALID_AGE_CATEGORIES.has(age_category):
		var err := "Invalid age category: %s" % age_category
		validation_error.emit(err)
		return {"ok": false, "error": err, "profile": null}

	# Prevent duplicate profiles with identical display name & age category
	var existing := find_exact_profile(clean_name, age_category)
	if existing != null and not existing.archived:
		duplicate_id_warnings += 1
		var err := "Patient profile already exists (%s — %s)." % [existing.patient_id, existing.display_name]
		validation_error.emit(err)
		return {"ok": false, "error": err, "profile": existing, "duplicate": true}

	var pid := _allocate_unique_id()
	var prof := PatientProfileData.new()
	prof.patient_id = pid
	prof.display_name = clean_name
	prof.preferred_name = preferred_name.strip_edges()
	prof.age_category = age_category
	prof.remarks = remarks.strip_edges()
	prof.created_day = TimeManager.current_day if has_node("/root/TimeManager") else GameManager.current_day

	_profiles[pid] = prof
	profile_created.emit(prof)
	return {"ok": true, "error": "", "profile": prof}


func find_or_register_patient(display_name: String, age_category: String = "Adult") -> PatientProfileData:
	var existing := find_exact_profile(display_name.strip_edges(), age_category)
	if existing != null and not existing.archived:
		return existing
	var res := register_patient(display_name, age_category)
	return res.get("profile", null) as PatientProfileData


func get_profile(patient_id: String) -> PatientProfileData:
	return _profiles.get(patient_id, null) as PatientProfileData


func find_exact_profile(display_name: String, age_category: String = "") -> PatientProfileData:
	var needle := display_name.strip_edges().to_lower()
	for pid in _profiles:
		var p: PatientProfileData = _profiles[pid]
		if p.display_name.to_lower() == needle:
			if age_category.is_empty() or p.age_category == age_category:
				return p
	return null


func update_profile(patient_id: String, new_display_name: String, new_age_category: String, new_preferred_name: String = "", new_remarks: String = "") -> Dictionary:
	var prof := get_profile(patient_id)
	if prof == null:
		return {"ok": false, "error": "Patient profile not found."}
	var clean_name := new_display_name.strip_edges()
	if clean_name.is_empty():
		return {"ok": false, "error": "Display name cannot be blank."}
	if not PatientProfileData.VALID_AGE_CATEGORIES.has(new_age_category):
		return {"ok": false, "error": "Invalid age category."}

	# Patient ID is immutable
	prof.display_name = clean_name
	prof.age_category = new_age_category
	prof.preferred_name = new_preferred_name.strip_edges()
	prof.remarks = new_remarks.strip_edges()
	profile_updated.emit(prof)
	return {"ok": true, "error": "", "profile": prof}


func record_visit_on_profile(patient_id: String, visit_day: int, visit_category: String) -> void:
	var prof := get_profile(patient_id)
	if prof == null:
		return
	prof.total_visits += 1
	prof.last_visit_day = visit_day
	prof.last_visit_category = visit_category
	profile_updated.emit(prof)


func archive_profile(patient_id: String, has_active_visit: bool) -> Dictionary:
	var prof := get_profile(patient_id)
	if prof == null:
		return {"ok": false, "error": "Profile not found."}
	if has_active_visit:
		return {"ok": false, "error": "Cannot archive or remove a profile with an active visit."}
	prof.archived = true
	profile_archived.emit(patient_id)
	return {"ok": true, "error": ""}


func get_all_profiles(include_archived: bool = false) -> Array[PatientProfileData]:
	var out: Array[PatientProfileData] = []
	var keys := _profiles.keys()
	keys.sort()
	for pid in keys:
		var p: PatientProfileData = _profiles[pid]
		if include_archived or not p.archived:
			out.append(p)
	return out


func get_profile_count(include_archived: bool = false) -> int:
	return get_all_profiles(include_archived).size()


func clear_all() -> void:
	_profiles.clear()
	next_patient_number = 1
	duplicate_id_warnings = 0


func _allocate_unique_id() -> String:
	var candidate := "RHU-%06d" % next_patient_number
	while _profiles.has(candidate):
		next_patient_number += 1
		candidate = "RHU-%06d" % next_patient_number
	next_patient_number += 1
	return candidate


func serialize() -> Dictionary:
	var list: Array[Dictionary] = []
	for p in get_all_profiles(true):
		list.append(p.to_dict())
	return {
		"schema_version": 1,
		"next_patient_number": next_patient_number,
		"profiles": list,
	}


func deserialize(data: Dictionary) -> int:
	_profiles.clear()
	next_patient_number = maxi(1, int(data.get("next_patient_number", 1)))
	var raw: Variant = data.get("profiles", [])
	if typeof(raw) != TYPE_ARRAY:
		return 0
	var loaded := 0
	for item in raw:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var p := PatientProfileData.from_dict(item)
		if p.is_valid() and not _profiles.has(p.patient_id):
			_profiles[p.patient_id] = p
			loaded += 1
			if p.patient_id.begins_with("RHU-"):
				var seq := int(p.patient_id.substr(4))
				next_patient_number = maxi(next_patient_number, seq + 1)
		elif _profiles.has(p.patient_id):
			duplicate_id_warnings += 1
	return loaded
