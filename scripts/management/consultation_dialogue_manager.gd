class_name ConsultationDialogueManager
extends Node
## Reusable fictional non-clinical dialogue progression for RHU consultations and treatment visits.

signal line_changed(line_data: Dictionary, index: int, total: int)
signal dialogue_completed()

var _lines: Array[Dictionary] = []
var _current_index: int = -1
var _active: bool = false


func start_dialogue(encounter: ConsultationData, patient_name: String, facility_name: String = "San Isidro Rural Health Unit") -> Dictionary:
	var svc_label := encounter.visit_category if not encounter.visit_category.is_empty() else "registered visit"
	_lines = [
		{"speaker": "STAFF", "text": "Good morning, %s. Welcome to %s." % [patient_name, facility_name]},
		{"speaker": "PATIENT", "text": "Good morning! I am here for my %s (%s)." % [svc_label.to_lower(), encounter.visit_id]},
		{"speaker": "STAFF", "text": "Thank you for checking in at reception. Your room is ready and we will proceed with your registered service."},
		{"speaker": "PATIENT", "text": "Thank you very much. I appreciate the help from the health center."},
		{"speaker": "STAFF", "text": "We have wrapped up today's session. Please select the visit outcome to complete the encounter."},
	]
	_current_index = 0
	_active = true
	var cur := get_current_line()
	line_changed.emit(cur, _current_index, _lines.size())
	return cur


func get_current_line() -> Dictionary:
	if _current_index < 0 or _current_index >= _lines.size():
		return {}
	return _lines[_current_index]


func get_line_index() -> int:
	return _current_index


func get_total_lines() -> int:
	return _lines.size()


func is_active() -> bool:
	return _active


func is_finished() -> bool:
	return _lines.size() > 0 and _current_index >= _lines.size() - 1


func next_line() -> Dictionary:
	if not _active or _lines.is_empty():
		return {}
	if _current_index < _lines.size() - 1:
		_current_index += 1
		var cur := get_current_line()
		line_changed.emit(cur, _current_index, _lines.size())
		return cur
	_active = false
	dialogue_completed.emit()
	return {}


func previous_line() -> Dictionary:
	if not _active or _current_index <= 0:
		return get_current_line()
	_current_index -= 1
	var cur := get_current_line()
	line_changed.emit(cur, _current_index, _lines.size())
	return cur


func reset() -> void:
	_lines.clear()
	_current_index = -1
	_active = false
