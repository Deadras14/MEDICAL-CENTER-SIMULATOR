class_name PatientSpawnManager
extends Node3D
## Orchestrates Phase 2 autonomous patient spawning, lifecycle routing, patience expiry, departure cleanup,
## population limits, and offline save/restore without duplicate NPCs.

signal patient_spawned(npc: PatientNPC)
signal patient_departed(patient_id: String, reason: String)
signal population_changed(active_count: int)
signal status_event(message: String)

const PATIENT_NPC_SCENE: PackedScene = preload("res://scenes/characters/patient/patient_npc.tscn")

const FICTIONAL_NAMES_MALE: Array[String] = [
	"Mateo Santos", "Roberto Villanueva", "Rafael Mendoza", "Gabriel Aquino",
	"Lorenzo Bautista", "Andres Navarro", "Marco Pascual", "Jerome Castillo",
]
const FICTIONAL_NAMES_FEMALE: Array[String] = [
	"Marisol Reyes", "Clarissa Mendoza", "Camille Ramos", "Lourdes Garcia",
	"Patricia Salazar", "Bianca Morales", "Teresita Ocampo", "Hannah Flores",
]

@export var settings: PatientSpawnSettings = preload("res://resources/patients/patient_spawn_settings.tres")

@onready var spawn_points_root: Node3D = $PatientSpawnPoints
@onready var exit_marker: Marker3D = $ExitWaypoint
@onready var consultation_slot: Marker3D = $ConsultationWaitingSlot
@onready var patients_container: Node3D = $ActivePatients

var queue_manager: PatientQueueManager = null
var seat_manager: WaitingSeatManager = null
var call_manager: PatientCallManager = null

var _active_patients: Dictionary = {} # patient_id -> PatientNPC
var _next_patient_seq: int = 1
var _spawn_timer: float = 4.0
var _auto_spawn_paused: bool = false
var _rng := RandomNumberGenerator.new()
var _debug_labels_enabled: bool = false
var require_registration_at_reception: bool = false

# Diagnostics counters
var navigation_error_count: int = 0
var failed_spawn_count: int = 0


func _ready() -> void:
	_rng.randomize()
	if settings == null:
		settings = PatientSpawnSettings.new()
	_spawn_timer = _rng.randf_range(6.0, 12.0)


func bind_managers(q_mgr: PatientQueueManager, s_mgr: WaitingSeatManager, c_mgr: PatientCallManager) -> void:
	queue_manager = q_mgr
	seat_manager = s_mgr
	call_manager = c_mgr
	if call_manager != null:
		call_manager.setup(queue_manager, seat_manager, self, consultation_slot, exit_marker)


func _process(delta: float) -> void:
	if _auto_spawn_paused or not settings.auto_spawning_enabled:
		return
	if get_active_count() >= settings.max_active_patients:
		return

	_spawn_timer -= delta
	if _spawn_timer <= 0.0:
		_spawn_timer = _rng.randf_range(settings.min_arrival_interval_sec, settings.max_arrival_interval_sec)
		spawn_one_patient()


func get_active_count() -> int:
	return _active_patients.size()


func get_all_patients() -> Array[PatientNPC]:
	var out: Array[PatientNPC] = []
	for pid in _active_patients:
		var npc: PatientNPC = _active_patients[pid]
		if is_instance_valid(npc):
			out.append(npc)
	return out


func get_patient_by_id(patient_id: String) -> PatientNPC:
	return _active_patients.get(patient_id, null) as PatientNPC


func pause_spawning() -> void:
	_auto_spawn_paused = true


func resume_spawning() -> void:
	_auto_spawn_paused = false


func is_spawning_paused() -> bool:
	return _auto_spawn_paused


func spawn_one_patient(forced_profile: PatientSimulationData = null, forced_pos: Vector3 = Vector3.INF) -> PatientNPC:
	if get_active_count() >= settings.max_active_patients:
		return null

	var profile := forced_profile if forced_profile != null else _build_random_profile()
	if profile == null or profile.patient_id.is_empty():
		failed_spawn_count += 1
		return null

	# Prevent duplicate patient instance IDs
	if _active_patients.has(profile.patient_id):
		failed_spawn_count += 1
		return null

	var npc := PATIENT_NPC_SCENE.instantiate() as PatientNPC
	if npc == null:
		failed_spawn_count += 1
		return null

	patients_container.add_child(npc)
	if not npc.initialize(profile):
		npc.queue_free()
		failed_spawn_count += 1
		return null

	var spawn_pos := forced_pos if forced_pos.is_finite() else _pick_spawn_position()
	npc.global_position = spawn_pos
	npc.set_debug_label_visible(_debug_labels_enabled)

	_active_patients[profile.patient_id] = npc
	npc.destination_reached.connect(_on_patient_destination_reached)
	npc.navigation_error.connect(_on_patient_navigation_error)
	npc.patience_expired.connect(_on_patient_patience_expired)
	npc.exited_facility.connect(_on_patient_exited)

	if forced_profile == null:
		_begin_arrival_flow(npc)

	patient_spawned.emit(npc)
	population_changed.emit(get_active_count())
	return npc


func spawn_multiple(count: int) -> int:
	var spawned := 0
	for _i in range(count):
		if spawn_one_patient() != null:
			spawned += 1
		else:
			break
	return spawned


func clear_all_patients() -> void:
	for pid in _active_patients.keys():
		var npc: PatientNPC = _active_patients[pid]
		if is_instance_valid(npc):
			npc.queue_free()
	_active_patients.clear()
	if seat_manager != null:
		seat_manager.reset_all_seats()
	if queue_manager != null:
		queue_manager.reset_queue()
	if call_manager != null:
		call_manager.active_called_patient = null
	population_changed.emit(0)


func set_debug_labels(enabled: bool) -> void:
	_debug_labels_enabled = enabled
	for npc in get_all_patients():
		npc.set_debug_label_visible(enabled)


func _begin_arrival_flow(npc: PatientNPC) -> void:
	npc.transition_to(PatientStateMachine.State.ENTERING_FACILITY)
	npc.transition_to(PatientStateMachine.State.WALKING_TO_RECEPTION)

	if queue_manager != null:
		var ticket := queue_manager.enqueue_patient(npc.data.patient_id)
		npc.data.queue_number = ticket
		var slot_xform := queue_manager.get_reception_line_slot_transform(npc.data.patient_id)
		npc.move_to(slot_xform.origin, slot_xform.basis.get_euler().y, true, "Walking to Reception Queue")
	else:
		npc.move_to(Vector3(-5.2, 0.05, 5.6), PI, true, "Walking to Reception")


func _on_patient_destination_reached(npc: PatientNPC) -> void:
	if not is_instance_valid(npc):
		return
	var st := npc.get_current_state()

	match st:
		PatientStateMachine.State.WALKING_TO_RECEPTION:
			if require_registration_at_reception:
				npc.transition_to(PatientStateMachine.State.AWAITING_REGISTRATION)
				npc.data.current_task = "Awaiting Registration at Reception"
			else:
				npc.transition_to(PatientStateMachine.State.WAITING_FOR_RECEPTION)
				npc.transition_to(PatientStateMachine.State.QUEUED)
				npc.data.current_task = "Queued at Reception (#%s)" % npc.data.get_formatted_queue_number()
				# Short check-in beat then move to waiting area seat
				var timer := get_tree().create_timer(settings.reception_checkin_pause_sec)
				timer.timeout.connect(func() -> void:
					if is_instance_valid(npc) and npc.get_current_state() == PatientStateMachine.State.QUEUED:
						_assign_waiting_seat(npc)
				)

		PatientStateMachine.State.WALKING_TO_SEAT:
			if seat_manager != null and not npc.data.reserved_seat_id.is_empty():
				var seat_xform := seat_manager.get_seat_transform(npc.data.reserved_seat_id)
				seat_manager.mark_seat_occupied(npc.data.reserved_seat_id, npc.data.patient_id)
				npc.snap_to_seat(seat_xform)
			npc.transition_to(PatientStateMachine.State.SITTING)
			npc.transition_to(PatientStateMachine.State.WAITING_FOR_SERVICE)
			npc.data.current_task = "Waiting for Queue #%s" % npc.data.get_formatted_queue_number()

		PatientStateMachine.State.WALKING_TO_CONSULTATION:
			npc.transition_to(PatientStateMachine.State.AWAITING_SERVICE)
			npc.data.current_task = "Awaiting Consultation"

		PatientStateMachine.State.WALKING_TO_EXIT, PatientStateMachine.State.LEAVING:
			npc.transition_to(PatientStateMachine.State.LEFT)


func complete_npc_registration(npc: PatientNPC) -> void:
	if not is_instance_valid(npc) or npc.is_departing():
		return
	var st := npc.get_current_state()
	if st in [PatientStateMachine.State.WALKING_TO_RECEPTION, PatientStateMachine.State.AWAITING_REGISTRATION, PatientStateMachine.State.WAITING_FOR_RECEPTION]:
		npc.transition_to(PatientStateMachine.State.QUEUED)
	_assign_waiting_seat(npc)


func _assign_waiting_seat(npc: PatientNPC) -> void:
	if queue_manager != null:
		queue_manager.mark_moved_to_waiting_area(npc.data.patient_id)

	if seat_manager != null:
		var seat_id := seat_manager.reserve_best_seat(npc.data.patient_id, npc.global_position)
		if not seat_id.is_empty():
			npc.data.reserved_seat_id = seat_id
			var seat_xform := seat_manager.get_seat_transform(seat_id)
			npc.transition_to(PatientStateMachine.State.WALKING_TO_SEAT)
			npc.move_to(seat_xform.origin, seat_xform.basis.get_euler().y, true, "Walking to " + seat_id)
			return

	# If all chairs are occupied, stand cleanly in the waiting area
	npc.transition_to(PatientStateMachine.State.WAITING_FOR_SERVICE)
	npc.data.current_task = "Standing in Waiting Area"


func _on_patient_patience_expired(npc: PatientNPC) -> void:
	if not is_instance_valid(npc) or npc.is_departing():
		return
	if call_manager != null and call_manager.active_called_patient == npc:
		return

	if seat_manager != null and not npc.data.reserved_seat_id.is_empty():
		var stand_pos := seat_manager.get_exit_position(npc.data.reserved_seat_id)
		npc.stand_from_seat(stand_pos)
		seat_manager.release_patient_seat(npc.data.patient_id)
		npc.data.reserved_seat_id = ""

	if queue_manager != null:
		queue_manager.remove_patient(npc.data.patient_id, false)

	npc.transition_to(PatientStateMachine.State.WALKING_TO_EXIT)
	var exit_pos := exit_marker.global_position if exit_marker != null else Vector3(0.0, 0.05, 16.5)
	npc.move_to(exit_pos, 0.0, false, "Leaving (Patience Expired)")
	status_event.emit("PATIENT LEFT — WAITING TIME EXPIRED (%s)" % npc.data.display_name)


func _on_patient_navigation_error(npc: PatientNPC, reason: String) -> void:
	navigation_error_count += 1
	push_warning("PatientSpawnManager: %s (%s)" % [reason, npc.data.patient_id])
	# Graceful recovery: advance to exit if blocked permanently
	if is_instance_valid(npc) and not npc.is_departing():
		npc.transition_to(PatientStateMachine.State.PATIENT_BLOCKED)
		_on_patient_patience_expired(npc)


func _on_patient_exited(npc: PatientNPC) -> void:
	if not is_instance_valid(npc):
		return
	var pid := npc.data.patient_id
	var reason := npc.data.departure_reason
	if seat_manager != null:
		seat_manager.release_patient_seat(pid)
	_active_patients.erase(pid)
	npc.queue_free()
	patient_departed.emit(pid, reason)
	population_changed.emit(get_active_count())


func _build_random_profile() -> PatientSimulationData:
	var pool := settings.verified_model_pool
	if pool.is_empty():
		return null

	var total_w := 0.0
	for item in pool:
		total_w += float(item.get("weight", 1.0))
	var roll := _rng.randf() * maxf(0.001, total_w)
	var chosen: Dictionary = pool[0]
	var acc := 0.0
	for item in pool:
		acc += float(item.get("weight", 1.0))
		if roll <= acc:
			chosen = item
			break

	var profile := PatientSimulationData.new()
	profile.patient_id = "pat_%04d" % _next_patient_seq
	_next_patient_seq += 1
	var age_cat := int(chosen.get("age_category", 0)) as PatientSimulationData.AgeCategory
	profile.age_category = age_cat
	var names := FICTIONAL_NAMES_MALE if age_cat == PatientSimulationData.AgeCategory.ADULT_MALE else FICTIONAL_NAMES_FEMALE
	profile.display_name = names[_rng.randi() % names.size()]
	profile.visit_category = (_rng.randi() % 4) as PatientSimulationData.VisitCategory
	profile.appearance_model_path = str(chosen.get("path", "res://assets/characters/patients/casual-man.glb"))
	profile.walk_speed = float(chosen.get("walk_speed", 1.2))
	profile.max_patience_sec = _rng.randf_range(settings.default_patience_min_sec, settings.default_patience_max_sec)
	return profile


func _pick_spawn_position() -> Vector3:
	if spawn_points_root != null and spawn_points_root.get_child_count() > 0:
		var idx := _rng.randi() % spawn_points_root.get_child_count()
		var m := spawn_points_root.get_child(idx) as Node3D
		if m != null:
			return m.global_position
	return Vector3(0.0, 0.05, 15.0)


# --- Save / Restore Support (Phase 2) ---

func serialize_simulation() -> Dictionary:
	var records: Array[Dictionary] = []
	for npc in get_all_patients():
		if npc.is_departing():
			continue
		var d := npc.data.to_dict()
		d["pos"] = [npc.global_position.x, npc.global_position.y, npc.global_position.z]
		records.append(d)
	return {
		"next_patient_seq": _next_patient_seq,
		"next_queue_number": queue_manager.next_queue_number if queue_manager != null else 1,
		"now_serving_number": queue_manager.now_serving_number if queue_manager != null else 0,
		"patients": records,
	}


func restore_simulation(sim_data: Dictionary) -> int:
	clear_all_patients()
	if sim_data.is_empty():
		return 0
	_next_patient_seq = maxi(1, int(sim_data.get("next_patient_seq", 1)))
	if queue_manager != null:
		queue_manager.next_queue_number = maxi(1, int(sim_data.get("next_queue_number", 1)))
		queue_manager.now_serving_number = int(sim_data.get("now_serving_number", 0))

	var raw_list: Variant = sim_data.get("patients", [])
	if typeof(raw_list) != TYPE_ARRAY:
		return 0

	var restored := 0
	var seen_ids: Dictionary = {}
	for entry in raw_list:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var d: Dictionary = entry
		var pid := str(d.get("patient_id", ""))
		if pid.is_empty() or seen_ids.has(pid):
			continue
		seen_ids[pid] = true

		var profile := PatientSimulationData.from_dict(d)
		var pos_arr: Variant = d.get("pos", [])
		var spawn_pos := _pick_spawn_position()
		if typeof(pos_arr) == TYPE_ARRAY and (pos_arr as Array).size() == 3:
			var cand := Vector3(float(pos_arr[0]), float(pos_arr[1]), float(pos_arr[2]))
			if cand.is_finite() and absf(cand.x) <= 20.0 and absf(cand.z) <= 20.0 and cand.y >= -0.2 and cand.y <= 3.0:
				spawn_pos = cand

		var npc := spawn_one_patient(profile, spawn_pos)
		if npc == null:
			continue

		if queue_manager != null and profile.queue_number > 0:
			queue_manager.enqueue_patient(pid, profile.queue_number)

		if seat_manager != null and not profile.reserved_seat_id.is_empty():
			if seat_manager.reserve_specific_seat(profile.reserved_seat_id, pid):
				seat_manager.mark_seat_occupied(profile.reserved_seat_id, pid)
				npc.snap_to_seat(seat_manager.get_seat_transform(profile.reserved_seat_id))
				npc.state_machine.force_state(PatientStateMachine.State.WAITING_FOR_SERVICE)
				if queue_manager != null:
					queue_manager.mark_moved_to_waiting_area(pid)
			else:
				npc.state_machine.force_state(PatientStateMachine.State.QUEUED)
				_assign_waiting_seat(npc)
		else:
			npc.state_machine.force_state(PatientStateMachine.State.ENTERING_FACILITY)
			_begin_arrival_flow(npc)
		restored += 1
	return restored
