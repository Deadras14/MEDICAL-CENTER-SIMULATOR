class_name DiagnosticResultManager
extends Node
## Authoritative manager for fictional administrative result-status records (RES-000001+).
## Strictly non-clinical — no measurements, no diagnoses, no medical interpretation.

signal result_created(res: DiagnosticResultData)
signal result_verified(res: DiagnosticResultData)
signal result_released(res: DiagnosticResultData)

var _results: Dictionary = {} # result_id -> DiagnosticResultData
var next_result_number: int = 1


func create_result(parent_order_id: String, patient_id: String, patient_name: String, visit_id: String, department_id: String, service_id: String, service_name: String, technician_id: String) -> Dictionary:
	# Prevent duplicate result record for same parent_order_id
	for rid in _results:
		var existing: DiagnosticResultData = _results[rid]
		if existing.parent_order_id == parent_order_id and existing.status != DiagnosticResultData.ResultStatus.CANCELLED:
			return {"ok": false, "error": "Result record already exists for order %s (%s)." % [parent_order_id, existing.result_id], "result": existing}

	var new_id := "RES-%06d" % next_result_number
	next_result_number += 1
	var r := DiagnosticResultData.new()
	r.result_id = new_id
	r.parent_order_id = parent_order_id
	r.patient_id = patient_id
	r.patient_name = patient_name
	r.visit_id = visit_id
	r.department_id = department_id
	r.service_id = service_id
	r.service_name = service_name
	r.created_day = TimeManager.current_day if has_node("/root/TimeManager") else 1
	r.created_minute = TimeManager.current_minute if has_node("/root/TimeManager") else 480
	r.status = DiagnosticResultData.ResultStatus.READY
	r.responsible_technician_id = technician_id
	r.administrative_notice = "The fictional result record is ready for the next administrative step."
	_results[new_id] = r
	result_created.emit(r)
	return {"ok": true, "error": "", "result": r}


func verify_and_release_result(result_id: String) -> Dictionary:
	var r := get_result(result_id)
	if r == null:
		return {"ok": false, "error": "Result record not found."}
	if r.status == DiagnosticResultData.ResultStatus.CANCELLED:
		return {"ok": false, "error": "Cannot verify a cancelled result record."}
	r.verified = true
	r.released = true
	r.status = DiagnosticResultData.ResultStatus.COMPLETED
	r.administrative_notice = "Your requested service has been completed."
	result_verified.emit(r)
	result_released.emit(r)
	return {"ok": true, "error": "", "result": r}


func get_result(result_id: String) -> DiagnosticResultData:
	return _results.get(result_id, null) as DiagnosticResultData


func get_results_for_patient(patient_id: String) -> Array[DiagnosticResultData]:
	var out: Array[DiagnosticResultData] = []
	for rid in _results:
		var r: DiagnosticResultData = _results[rid]
		if r.patient_id == patient_id:
			out.append(r)
	return out


func get_all_results(department_filter: String = "") -> Array[DiagnosticResultData]:
	var out: Array[DiagnosticResultData] = []
	var keys := _results.keys()
	keys.sort()
	for k in keys:
		var r: DiagnosticResultData = _results[k]
		if department_filter.is_empty() or r.department_id == department_filter:
			out.append(r)
	return out


func to_dict() -> Dictionary:
	var rows: Array = []
	for r in get_all_results():
		rows.append(r.to_dict())
	return {"next_result_number": next_result_number, "results": rows}


func load_from_dict(d: Dictionary) -> void:
	_results.clear()
	next_result_number = maxi(1, int(d.get("next_result_number", 1)))
	var rows: Variant = d.get("results", [])
	if rows is Array:
		for raw in rows:
			if raw is Dictionary:
				var r := DiagnosticResultData.from_dict(raw)
				if not r.result_id.is_empty():
					_results[r.result_id] = r


func clear_all() -> void:
	_results.clear()
	next_result_number = 1
