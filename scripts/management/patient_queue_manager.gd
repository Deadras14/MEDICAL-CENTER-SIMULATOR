class_name PatientQueueManager
extends Node3D
## Authoritative queue manager supporting both Phase 2 basic tickets and Phase 3 department-prefixed tickets
## (GEN-001, DEN-001, PRE-001, TRT-001, PHR-001), appointment priority ordering, and daily resets.

signal queue_updated()
signal ticket_issued(patient_id: String, queue_number: int)
signal department_ticket_issued(ticket: QueueTicketData)

@export var max_reception_queue_capacity: int = 5
@export var starting_queue_number: int = 1

var next_queue_number: int = 1
var now_serving_number: int = 0
var now_serving_ticket_id: String = ""
var total_patients_served: int = 0
var total_patients_departed: int = 0

# Phase 2 compatible active queue entries
var _active_queue: Array[Dictionary] = []
var _queue_markers: Array[Marker3D] = []

# Phase 3 department-prefixed ticket tracking
var _dept_sequences: Dictionary = {} # prefix -> next_int
var _active_tickets: Array[QueueTicketData] = []
var _ticket_history: Array[Dictionary] = []
var _last_reset_day: int = 1


func _ready() -> void:
	next_queue_number = starting_queue_number
	_discover_markers()
	if has_node("/root/TimeManager"):
		_last_reset_day = TimeManager.current_day
		TimeManager.day_changed.connect(_on_day_changed)


func _on_day_changed(new_day: int) -> void:
	if new_day != _last_reset_day:
		_last_reset_day = new_day
		_dept_sequences.clear()
		next_queue_number = starting_queue_number
		queue_updated.emit()


func _discover_markers() -> void:
	_queue_markers.clear()
	var holder := get_node_or_null("ReceptionQueuePositions")
	if holder == null:
		return
	for c in holder.get_children():
		if c is Marker3D:
			_queue_markers.append(c as Marker3D)


# --- Phase 3 Department-Prefixed Tickets & Priority Ordering ---

func issue_department_ticket(visit: PatientVisitData, patient_name: String, npc_id: String = "", is_appointment: bool = false, custom_priority: int = -1) -> QueueTicketData:
	if visit == null or visit.visit_id.is_empty():
		return null
	# Never issue a second active ticket for the same visit
	for existing in _active_tickets:
		if existing.visit_id == visit.visit_id:
			return existing

	var prefix := ServiceCatalog.get_ticket_prefix_for_department(visit.department_id)
	var seq := int(_dept_sequences.get(prefix, 1))
	_dept_sequences[prefix] = seq + 1

	var ticket := QueueTicketData.new()
	ticket.ticket_id = "%s-%03d" % [prefix, seq]
	ticket.sequence_number = seq
	ticket.department_id = visit.department_id
	ticket.visit_id = visit.visit_id
	ticket.patient_id = visit.patient_id
	ticket.npc_id = npc_id if not npc_id.is_empty() else visit.visit_id
	ticket.patient_name = patient_name
	ticket.visit_category = visit.service_category
	ticket.is_appointment = is_appointment
	ticket.priority_level = custom_priority if custom_priority >= 0 else (1 if is_appointment else 0)
	ticket.issued_day = TimeManager.current_day if has_node("/root/TimeManager") else GameManager.current_day
	ticket.issued_minute = TimeManager.current_minute if has_node("/root/TimeManager") else 480
	ticket.status = "WAITING"

	_active_tickets.append(ticket)
	_sort_active_tickets()
	_ticket_history.append(ticket.to_dict())

	# Sync into base _active_queue for Phase 2 NPC/CallManager compatibility
	if not has_ticket(ticket.npc_id):
		_active_queue.append({
			"patient_id": ticket.npc_id,
			"queue_number": seq,
			"ticket_id": ticket.ticket_id,
			"in_reception_line": false,
		})
		next_queue_number = maxi(next_queue_number, seq + 1)

	department_ticket_issued.emit(ticket)
	ticket_issued.emit(ticket.npc_id, seq)
	queue_updated.emit()
	return ticket


func _sort_active_tickets() -> void:
	# Higher priority_level first (appointments before walk-ins), then earlier issued_minute / sequence_number
	_active_tickets.sort_custom(func(a: QueueTicketData, b: QueueTicketData) -> bool:
		if a.priority_level != b.priority_level:
			return a.priority_level > b.priority_level
		if a.issued_minute != b.issued_minute:
			return a.issued_minute < b.issued_minute
		return a.sequence_number < b.sequence_number
	)


func get_active_tickets(department_filter: String = "") -> Array[QueueTicketData]:
	var out: Array[QueueTicketData] = []
	for t in _active_tickets:
		if department_filter.is_empty() or t.department_id == department_filter:
			out.append(t)
	return out


func pop_next_ticket(department_filter: String = "") -> QueueTicketData:
	for i in range(_active_tickets.size()):
		var t := _active_tickets[i]
		if department_filter.is_empty() or t.department_id == department_filter:
			_active_tickets.remove_at(i)
			t.status = "CALLED"
			now_serving_number = t.sequence_number
			now_serving_ticket_id = t.ticket_id
			_remove_from_base_queue(t.npc_id)
			queue_updated.emit()
			return t
	return null


func call_specific_ticket(ticket_id: String) -> QueueTicketData:
	for i in range(_active_tickets.size()):
		if _active_tickets[i].ticket_id == ticket_id:
			var t := _active_tickets[i]
			_active_tickets.remove_at(i)
			t.status = "CALLED"
			now_serving_number = t.sequence_number
			now_serving_ticket_id = t.ticket_id
			_remove_from_base_queue(t.npc_id)
			queue_updated.emit()
			return t
	return null


func remove_ticket(ticket_id: String) -> bool:
	for i in range(_active_tickets.size() - 1, -1, -1):
		if _active_tickets[i].ticket_id == ticket_id:
			var npc_id := _active_tickets[i].npc_id
			_active_tickets.remove_at(i)
			_remove_from_base_queue(npc_id)
			queue_updated.emit()
			return true
	return false


func get_walkin_queue_count() -> int:
	var c := 0
	for t in _active_tickets:
		if not t.is_appointment:
			c += 1
	return c


func get_appointment_queue_count() -> int:
	var c := 0
	for t in _active_tickets:
		if t.is_appointment:
			c += 1
	return c


# --- Phase 2 Compatible Base Queue Methods ---

func has_ticket(patient_id: String) -> bool:
	for entry in _active_queue:
		if entry["patient_id"] == patient_id:
			return true
	return false


func get_ticket_number(patient_id: String) -> int:
	for entry in _active_queue:
		if entry["patient_id"] == patient_id:
			return int(entry["queue_number"])
	return 0


func is_reception_line_full() -> bool:
	var count := 0
	for entry in _active_queue:
		if bool(entry.get("in_reception_line", false)):
			count += 1
	return count >= max_reception_queue_capacity


func enqueue_patient(patient_id: String, forced_ticket: int = 0) -> int:
	if patient_id.is_empty():
		return 0
	if has_ticket(patient_id):
		return get_ticket_number(patient_id)

	var ticket := forced_ticket if forced_ticket > 0 else next_queue_number
	next_queue_number = maxi(next_queue_number, ticket + 1)
	_active_queue.append({
		"patient_id": patient_id,
		"queue_number": ticket,
		"in_reception_line": true,
	})
	ticket_issued.emit(patient_id, ticket)
	queue_updated.emit()
	return ticket


func mark_moved_to_waiting_area(patient_id: String) -> void:
	for entry in _active_queue:
		if entry["patient_id"] == patient_id:
			entry["in_reception_line"] = false
			break
	queue_updated.emit()


func get_reception_line_slot_transform(patient_id: String) -> Transform3D:
	var idx := 0
	for entry in _active_queue:
		if not bool(entry.get("in_reception_line", false)):
			continue
		if entry["patient_id"] == patient_id:
			if idx < _queue_markers.size():
				return _queue_markers[idx].global_transform
			break
		idx += 1
	if not _queue_markers.is_empty():
		return _queue_markers[_queue_markers.size() - 1].global_transform
	return Transform3D(Basis.IDENTITY, Vector3(-5.0, 0.05, 5.2))


func pop_next_waiting_patient() -> Dictionary:
	if not _active_tickets.is_empty():
		var t := pop_next_ticket()
		return {"patient_id": t.npc_id, "queue_number": t.sequence_number, "ticket_id": t.ticket_id}
	if _active_queue.is_empty():
		return {}
	var next_entry: Dictionary = _active_queue.pop_front()
	now_serving_number = int(next_entry["queue_number"])
	now_serving_ticket_id = "%03d" % now_serving_number
	queue_updated.emit()
	return next_entry


func remove_patient(patient_id: String, was_served: bool = false) -> bool:
	var removed := _remove_from_base_queue(patient_id)
	for i in range(_active_tickets.size() - 1, -1, -1):
		if _active_tickets[i].npc_id == patient_id or _active_tickets[i].patient_id == patient_id:
			_active_tickets.remove_at(i)
			removed = true
	if was_served:
		total_patients_served += 1
	else:
		total_patients_departed += 1
	queue_updated.emit()
	return removed


func _remove_from_base_queue(patient_id: String) -> bool:
	for i in range(_active_queue.size() - 1, -1, -1):
		if _active_queue[i]["patient_id"] == patient_id:
			_active_queue.remove_at(i)
			return true
	return false


func get_waiting_count() -> int:
	return maxi(_active_queue.size(), _active_tickets.size())


func get_reception_line_count() -> int:
	var cnt := 0
	for e in _active_queue:
		if bool(e.get("in_reception_line", false)):
			cnt += 1
	return cnt


func reset_queue() -> void:
	_active_queue.clear()
	_active_tickets.clear()
	_dept_sequences.clear()
	next_queue_number = starting_queue_number
	now_serving_number = 0
	now_serving_ticket_id = ""
	queue_updated.emit()


func serialize_history() -> Dictionary:
	return {
		"schema_version": 1,
		"last_reset_day": _last_reset_day,
		"dept_sequences": _dept_sequences.duplicate(),
		"history": _ticket_history.duplicate(true),
	}


func deserialize_history(data: Dictionary) -> void:
	_last_reset_day = maxi(1, int(data.get("last_reset_day", 1)))
	var seqs: Variant = data.get("dept_sequences", {})
	if typeof(seqs) == TYPE_DICTIONARY:
		_dept_sequences = (seqs as Dictionary).duplicate()
	_ticket_history.clear()
	var hist: Variant = data.get("history", [])
	if typeof(hist) == TYPE_ARRAY:
		for item in hist:
			if typeof(item) == TYPE_DICTIONARY:
				_ticket_history.append(item)
