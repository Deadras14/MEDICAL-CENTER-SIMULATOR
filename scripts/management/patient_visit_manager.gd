class_name PatientVisitManager
extends Node
## Manages visit records (VIS-000001+), active-visit uniqueness, state validation, and visit history.

signal visit_created(visit: PatientVisitData)
signal visit_status_changed(visit: PatientVisitData, old_status: PatientVisitData.VisitStatus, new_status: PatientVisitData.VisitStatus)
signal visit_error(message: String)

var _visits: Dictionary = {} # visit_id -> PatientVisitData
var next_visit_number: int = 1
var invalid_reference_count: int = 0


func has_active_visit(patient_id: String) -> bool:
	return get_active_visit_for_patient(patient_id) != null


func get_active_visit_for_patient(patient_id: String) -> PatientVisitData:
	for vid in _visits:
		var v: PatientVisitData = _visits[vid]
		if v.patient_id == patient_id and v.is_active():
			return v
	return null


func get_visit(visit_id: String) -> PatientVisitData:
	return _visits.get(visit_id, null) as PatientVisitData


func create_visit(patient_id: String, service_id: String, appointment_id: String = "", facility_stage: int = 1) -> Dictionary:
	if patient_id.strip_edges().is_empty():
		invalid_reference_count += 1
		var err := "Cannot create visit: missing patient_id."
		visit_error.emit(err)
		return {"ok": false, "error": err, "visit": null}

	if has_active_visit(patient_id):
		var err := "Patient %s already has an active visit." % patient_id
		visit_error.emit(err)
		return {"ok": false, "error": err, "visit": null}

	var svc := ServiceCatalog.get_service(service_id)
	if svc == null or not svc.enabled or svc.facility_stage_required > facility_stage:
		invalid_reference_count += 1
		var err := "Service '%s' is invalid or locked for Stage %d." % [service_id, facility_stage]
		visit_error.emit(err)
		return {"ok": false, "error": err, "visit": null}

	var vid := _allocate_unique_id()
	var visit := PatientVisitData.new()
	visit.visit_id = vid
	visit.patient_id = patient_id
	visit.visit_day = TimeManager.current_day if has_node("/root/TimeManager") else GameManager.current_day
	visit.service_id = svc.service_id
	visit.service_category = svc.display_name
	visit.department_id = svc.department_id
	visit.appointment_id = appointment_id
	visit.assigned_service_area = svc.required_room
	visit.check_in_minute = TimeManager.current_minute if has_node("/root/TimeManager") else 480
	visit.status = PatientVisitData.VisitStatus.REGISTERED

	_visits[vid] = visit
	visit_created.emit(visit)
	return {"ok": true, "error": "", "visit": visit}


func attach_ticket(visit_id: String, ticket_id: String) -> bool:
	var v := get_visit(visit_id)
	if v == null or ticket_id.is_empty():
		return false
	if not v.queue_ticket_id.is_empty():
		return false # Prevent duplicate tickets for one visit
	v.queue_ticket_id = ticket_id
	v.queue_entry_minute = TimeManager.current_minute if has_node("/root/TimeManager") else 480
	return true


func transition_visit(visit_id: String, next_status: PatientVisitData.VisitStatus) -> bool:
	var v := get_visit(visit_id)
	if v == null:
		return false
	if v.status == next_status:
		return true
	if not v.can_transition_to(next_status):
		visit_error.emit("Illegal visit transition %s -> %s on %s" % [v.get_status_label(), PatientVisitData.VisitStatus.keys()[next_status], visit_id])
		return false

	var prev := v.status
	v.status = next_status
	var now_min := TimeManager.current_minute if has_node("/root/TimeManager") else 480
	match next_status:
		PatientVisitData.VisitStatus.CHECKED_IN:
			v.check_in_minute = now_min
		PatientVisitData.VisitStatus.WAITING:
			v.queue_entry_minute = now_min
		PatientVisitData.VisitStatus.CALLED:
			v.called_minute = now_min
		PatientVisitData.VisitStatus.IN_SERVICE:
			v.service_start_minute = now_min
		PatientVisitData.VisitStatus.COMPLETED:
			v.completion_minute = now_min
		PatientVisitData.VisitStatus.DEPARTED, PatientVisitData.VisitStatus.CANCELLED:
			v.departure_minute = now_min

	visit_status_changed.emit(v, prev, next_status)
	return true


func get_visits_for_patient(patient_id: String) -> Array[PatientVisitData]:
	var out: Array[PatientVisitData] = []
	var keys := _visits.keys()
	keys.sort()
	for vid in keys:
		var v: PatientVisitData = _visits[vid]
		if v.patient_id == patient_id:
			out.append(v)
	return out


func get_visits_for_day(day_num: int, department_filter: String = "") -> Array[PatientVisitData]:
	var out: Array[PatientVisitData] = []
	var keys := _visits.keys()
	keys.sort()
	for vid in keys:
		var v: PatientVisitData = _visits[vid]
		if v.visit_day == day_num and (department_filter.is_empty() or v.department_id == department_filter):
			out.append(v)
	return out


func get_active_visit_count() -> int:
	var c := 0
	for vid in _visits:
		if (_visits[vid] as PatientVisitData).is_active():
			c += 1
	return c


func clear_all() -> void:
	_visits.clear()
	next_visit_number = 1
	invalid_reference_count = 0


func _allocate_unique_id() -> String:
	var cand := "VIS-%06d" % next_visit_number
	while _visits.has(cand):
		next_visit_number += 1
		cand = "VIS-%06d" % next_visit_number
	next_visit_number += 1
	return cand


func serialize() -> Dictionary:
	var list: Array[Dictionary] = []
	var keys := _visits.keys()
	keys.sort()
	for vid in keys:
		list.append((_visits[vid] as PatientVisitData).to_dict())
	return {
		"schema_version": 1,
		"next_visit_number": next_visit_number,
		"visits": list,
	}


func deserialize(data: Dictionary) -> int:
	_visits.clear()
	next_visit_number = maxi(1, int(data.get("next_visit_number", 1)))
	var raw: Variant = data.get("visits", [])
	if typeof(raw) != TYPE_ARRAY:
		return 0
	var loaded := 0
	for item in raw:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var v := PatientVisitData.from_dict(item)
		if not v.visit_id.is_empty() and not _visits.has(v.visit_id):
			_visits[v.visit_id] = v
			loaded += 1
			if v.visit_id.begins_with("VIS-"):
				next_visit_number = maxi(next_visit_number, int(v.visit_id.substr(4)) + 1)
	return loaded
