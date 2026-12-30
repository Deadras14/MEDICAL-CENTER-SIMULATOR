class_name PatientNPC
extends CharacterBody3D
## Autonomous Phase 2 Patient NPC combining CharacterBody3D, NavigationAgent3D, PatientStateMachine,
## verified animations, seat alignment, patience timer, and Phase 1 player interaction.

signal state_changed(npc: PatientNPC, old_state: PatientStateMachine.State, new_state: PatientStateMachine.State)
signal destination_reached(npc: PatientNPC)
signal navigation_error(npc: PatientNPC, reason: String)
signal patience_expired(npc: PatientNPC)
signal exited_facility(npc: PatientNPC)

@onready var visual_root: Node3D = $VisualRoot
@onready var character_model: Node3D = $VisualRoot/CharacterModel
@onready var nav_agent: NavigationAgent3D = $NavigationAgent3D
@onready var state_machine: PatientStateMachine = $StateMachine
@onready var navigation: PatientNavigation = $PatientNavigation
@onready var anim_controller: PatientAnimationController = $AnimationController
@onready var interaction_body: PatientInteractable = $InteractionBody
@onready var status_indicator: Label3D = $StatusIndicator

var data: PatientSimulationData = null
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)
var _facing_target_yaw: float = 0.0
var _use_facing_target: bool = false
var _is_paused_for_interaction: bool = false
var _debug_labels_enabled: bool = false


func _ready() -> void:
	if data == null:
		data = PatientSimulationData.new()
	navigation.setup(self, nav_agent, visual_root)
	navigation.destination_reached.connect(_on_destination_reached)
	navigation.navigation_failed.connect(_on_navigation_failed)
	state_machine.state_changed.connect(_on_state_changed)
	interaction_body.bind_patient(self)
	status_indicator.visible = _debug_labels_enabled


func initialize(profile: PatientSimulationData) -> bool:
	data = profile
	if not _load_character_visual(profile.appearance_model_path):
		return false
	if interaction_body != null:
		interaction_body.display_name = profile.display_name
		interaction_body.interaction_id = profile.patient_id
	_refresh_debug_label()
	return true


func _load_character_visual(model_path: String) -> bool:
	for c in character_model.get_children():
		c.queue_free()
	if model_path.is_empty() or not ResourceLoader.exists(model_path):
		return false
	var packed := load(model_path) as PackedScene
	if packed == null:
		return false
	var inst := packed.instantiate() as Node3D
	if inst == null:
		return false

	character_model.add_child(inst)
	var aabb := _compute_aabb(inst)
	if aabb.size.y > 0.01:
		var target_h := 1.72 if data.age_category == PatientSimulationData.AgeCategory.ADULT_MALE else 1.64
		var factor := target_h / aabb.size.y
		inst.scale = Vector3.ONE * factor
		inst.position.y = -aabb.position.y * factor

	anim_controller.bind_model(inst)
	return true


func _physics_process(delta: float) -> void:
	if _is_paused_for_interaction:
		return

	var st := state_machine.current_state
	if st == PatientStateMachine.State.LEFT:
		return

	# Advance patience timer ONLY while actively waiting (not called, not in service, not leaving)
	if st in [
		PatientStateMachine.State.WAITING_FOR_RECEPTION,
		PatientStateMachine.State.QUEUED,
		PatientStateMachine.State.SITTING,
		PatientStateMachine.State.WAITING_FOR_SERVICE,
	]:
		data.waiting_duration_sec += delta
		if data.waiting_duration_sec >= data.max_patience_sec:
			data.departure_reason = "Waiting time expired"
			patience_expired.emit(self)
			return

	var horiz_speed := 0.0
	if st == PatientStateMachine.State.SITTING or st == PatientStateMachine.State.WAITING_FOR_SERVICE:
		velocity = Vector3.ZERO
		if _use_facing_target:
			visual_root.rotation.y = lerp_angle(visual_root.rotation.y, _facing_target_yaw, clampf(8.0 * delta, 0.0, 1.0))
	else:
		horiz_speed = navigation.step_navigation(delta, data.walk_speed, _gravity)
		if not navigation.has_active_destination() and _use_facing_target:
			visual_root.rotation.y = lerp_angle(visual_root.rotation.y, _facing_target_yaw, clampf(8.0 * delta, 0.0, 1.0))

	anim_controller.update_for_state(st, horiz_speed, delta)


func move_to(world_pos: Vector3, face_yaw: float = 0.0, apply_face_on_arrive: bool = false, task_label: String = "") -> void:
	_facing_target_yaw = face_yaw
	_use_facing_target = apply_face_on_arrive
	if not task_label.is_empty():
		data.current_task = task_label
	navigation.set_destination(world_pos)
	_refresh_debug_label()


func snap_to_seat(seat_xform: Transform3D) -> void:
	navigation.clear_destination()
	global_position = seat_xform.origin
	_facing_target_yaw = seat_xform.basis.get_euler().y
	_use_facing_target = true
	visual_root.rotation.y = _facing_target_yaw


func stand_from_seat(exit_pos: Vector3) -> void:
	global_position = exit_pos
	_use_facing_target = false


func transition_to(next_state: PatientStateMachine.State) -> bool:
	var ok := state_machine.transition_to(next_state)
	if ok:
		data.state_id = int(next_state)
		_refresh_debug_label()
	return ok


func get_current_state() -> PatientStateMachine.State:
	return state_machine.current_state


func is_departing() -> bool:
	return state_machine.is_departing_or_left()


func set_debug_label_visible(vis: bool) -> void:
	_debug_labels_enabled = vis
	if status_indicator != null:
		status_indicator.visible = vis
		_refresh_debug_label()


func _refresh_debug_label() -> void:
	if status_indicator == null or data == null:
		return
	status_indicator.text = "#%s %s\n%s" % [
		data.get_formatted_queue_number(),
		data.display_name,
		PatientStateMachine.get_state_name(state_machine.current_state),
	]


func _on_state_changed(old_st: PatientStateMachine.State, new_st: PatientStateMachine.State) -> void:
	data.state_id = int(new_st)
	_refresh_debug_label()
	state_changed.emit(self, old_st, new_st)
	if new_st == PatientStateMachine.State.LEFT:
		exited_facility.emit(self)


func _on_destination_reached() -> void:
	destination_reached.emit(self)


func _on_navigation_failed(reason: String) -> void:
	navigation_error.emit(self, reason)


func _compute_aabb(root: Node3D) -> AABB:
	var combined := AABB()
	var has_mesh := false
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			var ab := mi.get_aabb()
			if ab.size != Vector3.ZERO:
				if not has_mesh:
					combined = ab
					has_mesh = true
				else:
					combined = combined.merge(ab)
		for ch in cur.get_children():
			stack.append(ch)
	return combined
