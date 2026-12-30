class_name PlayerController
extends CharacterBody3D
## Phase 1 CharacterBody3D player controller with camera-relative movement, unified desktop/mobile input,
## sitting/standing states, animation integration, audio hooks, and universal interaction manager.

signal state_changed(new_state: PlayerState.State)
signal interaction_target_changed(prompt_text: String, interactable: Interactable)
signal interaction_panel_requested(panel_data: Dictionary)
signal interaction_feedback(message: String)

@export var movement_settings: PlayerMovementSettings = preload("res://resources/player/player_movement_settings.tres")
@export var player_config: PlayerConfiguration = preload("res://resources/player/player_configuration.tres")

@onready var visual_root: Node3D = $VisualRoot
@onready var character_model: Node3D = $VisualRoot/CharacterModel
@onready var fallback_mesh: MeshInstance3D = $VisualRoot/FallbackCapsule
@onready var animation_controller: PlayerAnimationController = $AnimationController
@onready var camera_controller: PlayerCameraController = $CameraPivot
@onready var interaction_origin: Marker3D = $InteractionOrigin
@onready var interaction_ray: RayCast3D = $CameraPivot/SpringArm3D/Camera3D/InteractionRay
@onready var audio_root: PlayerAudio = $AudioRoot
@onready var interaction_manager: InteractionManager = $InteractionManager

var current_state: PlayerState.State = PlayerState.State.IDLE
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)
var _virtual_move_input: Vector2 = Vector2.ZERO
var _virtual_fast_walk: bool = false
var _movement_locked: bool = false
var _look_dragging: bool = false

# Sitting / station / timed interaction action state
var _active_seat: Node = null
var _stand_restore_pos: Vector3 = Vector3.ZERO
var _action_timer: float = 0.0
var last_safe_position: Vector3 = Vector3.ZERO


func _ready() -> void:
	if movement_settings == null:
		movement_settings = PlayerMovementSettings.new()
	if player_config == null:
		player_config = PlayerConfiguration.new()

	floor_max_angle = deg_to_rad(movement_settings.max_slope_deg)
	last_safe_position = global_position
	_load_configured_visual()

	if interaction_manager != null:
		interaction_manager.setup(self, camera_controller.camera, interaction_ray)
		interaction_manager.target_changed.connect(func(prompt: String, target: Interactable) -> void:
			interaction_target_changed.emit(prompt, target)
		)
		interaction_manager.panel_requested.connect(func(data: Dictionary) -> void:
			interaction_panel_requested.emit(data)
		)
		interaction_manager.feedback_emitted.connect(func(msg: String) -> void:
			interaction_feedback.emit(msg)
		)

	if has_node("/root/SettingsManager"):
		SettingsManager.camera_mode_changed.connect(_on_camera_mode_changed)
		_on_camera_mode_changed(SettingsManager.camera_mode)


func _load_configured_visual() -> void:
	for c in character_model.get_children():
		c.queue_free()

	if player_config.visual_scene_path.is_empty() or not ResourceLoader.exists(player_config.visual_scene_path):
		fallback_mesh.visible = true
		return

	var packed := load(player_config.visual_scene_path) as PackedScene
	if packed == null:
		fallback_mesh.visible = true
		return

	var inst := packed.instantiate() as Node3D
	if inst == null:
		fallback_mesh.visible = true
		return

	character_model.add_child(inst)
	fallback_mesh.visible = false
	inst.rotation_degrees.y = player_config.model_yaw_offset_deg

	# Align bottom of character mesh flush to Y = 0
	var aabb := _compute_aabb(inst)
	if aabb.size.y > 0.01:
		if player_config.target_height_m > 0.0:
			var factor := player_config.target_height_m / aabb.size.y
			inst.scale = Vector3.ONE * factor
		inst.position.y = -aabb.position.y * inst.scale.y

	animation_controller.bind_model(inst)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_camera"):
		if has_node("/root/SettingsManager"):
			var next_mode := (
				SettingsManager.CameraMode.FIRST_PERSON
				if SettingsManager.camera_mode == SettingsManager.CameraMode.THIRD_PERSON
				else SettingsManager.CameraMode.THIRD_PERSON
			)
			SettingsManager.set_camera_mode(next_mode)
	elif event.is_action_pressed("interact"):
		request_interact()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			_look_dragging = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			request_zoom(-1.0)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			request_zoom(1.0)
	elif event is InputEventMouseMotion and (_look_dragging or Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED):
		var mm := event as InputEventMouseMotion
		apply_camera_look_delta(mm.relative, false)


func _physics_process(delta: float) -> void:
	if current_state == PlayerState.State.SITTING or current_state == PlayerState.State.LYING:
		velocity = Vector3.ZERO
		animation_controller.update_state(current_state, 0.0)
		audio_root.update_footsteps(delta, false, true, false)
		return

	if current_state == PlayerState.State.INTERACTING and _action_timer > 0.0:
		_action_timer -= delta
		velocity = Vector3.ZERO
		audio_root.update_footsteps(delta, false, true, false)
		if _action_timer <= 0.0:
			animation_controller.clear_interaction_action()
			_set_state(PlayerState.State.IDLE)
			animation_controller.update_state(PlayerState.State.IDLE, 0.0)
		return

	if not is_on_floor():
		velocity.y -= _gravity * delta
	else:
		last_safe_position = global_position

	var move_input := Vector2.ZERO
	var is_fast := false
	if not _movement_locked and PlayerState.can_move_in_state(current_state):
		var kb_input := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
		move_input = kb_input if kb_input.length_squared() > 0.001 else _virtual_move_input
		if move_input.length() > 1.0:
			move_input = move_input.normalized()
		is_fast = Input.is_action_pressed("sprint") or _virtual_fast_walk

	var fwd := camera_controller.get_forward_xz()
	var rt := camera_controller.get_right_xz()
	var desired_dir := (rt * move_input.x - fwd * move_input.y)
	if desired_dir.length_squared() > 1.0:
		desired_dir = desired_dir.normalized()

	var target_speed := (movement_settings.fast_walk_speed if is_fast else movement_settings.walk_speed) * movement_settings.movement_sensitivity
	var target_vel_xz := desired_dir * target_speed
	var rate := movement_settings.acceleration if desired_dir.length_squared() > 0.001 else movement_settings.deceleration

	velocity.x = move_toward(velocity.x, target_vel_xz.x, rate * delta)
	velocity.z = move_toward(velocity.z, target_vel_xz.z, rate * delta)

	# Snap tiny residual velocity to zero to prevent micro-sliding
	var horiz_speed := Vector2(velocity.x, velocity.z).length()
	if desired_dir.length_squared() < 0.001 and horiz_speed < 0.05:
		velocity.x = 0.0
		velocity.z = 0.0
		horiz_speed = 0.0

	move_and_slide()

	# Smoothly rotate visual root toward movement direction
	if desired_dir.length_squared() > 0.01:
		var target_yaw := atan2(desired_dir.x, desired_dir.z)
		visual_root.rotation.y = lerp_angle(visual_root.rotation.y, target_yaw, clampf(movement_settings.rotation_speed * delta, 0.0, 1.0))

	# Update state machine & animation & footsteps
	var new_state := PlayerState.State.IDLE
	if horiz_speed > 0.15:
		new_state = PlayerState.State.FAST_WALKING if is_fast else PlayerState.State.WALKING
	_set_state(new_state)
	animation_controller.update_state(current_state, horiz_speed)
	var surf := "exterior_pavement" if global_position.z > 8.2 else "clean_concrete"
	audio_root.update_footsteps(delta, horiz_speed > 0.15, is_on_floor(), is_fast, surf)

	if interaction_manager != null and not _movement_locked:
		interaction_manager.update_detection()


# --- Unified Input API (shared by Desktop & Mobile Controls) ---

func set_virtual_move_input(input_vec: Vector2) -> void:
	_virtual_move_input = input_vec.limit_length(1.0)


func set_virtual_fast_walk(enabled: bool) -> void:
	_virtual_fast_walk = enabled


func apply_camera_look_delta(delta_xy: Vector2, is_touch: bool = true) -> void:
	if _movement_locked:
		return
	camera_controller.apply_look_delta(delta_xy, is_touch)


func request_zoom(delta_steps: float) -> void:
	camera_controller.adjust_zoom(delta_steps)


func request_interact() -> void:
	if _movement_locked:
		return
	if current_state == PlayerState.State.SITTING or current_state == PlayerState.State.LYING:
		exit_seat()
		return
	if interaction_manager != null:
		interaction_manager.try_interact()


func set_movement_locked(locked: bool) -> void:
	_movement_locked = locked
	if locked:
		velocity.x = 0.0
		velocity.z = 0.0
		_virtual_move_input = Vector2.ZERO


func face_world_point(world_pos: Vector3) -> void:
	var to_target := world_pos - global_position
	to_target.y = 0.0
	if to_target.length_squared() > 0.001:
		visual_root.rotation.y = atan2(to_target.x, to_target.z)


# --- Sitting / Lying / Standing State ---

func _set_body_collision_enabled(col_enabled: bool) -> void:
	var col := get_node_or_null("CollisionShape3D") as CollisionShape3D
	if col != null:
		col.set_deferred("disabled", not col_enabled)


func enter_seat(seat_xform: Transform3D, stand_pos: Vector3, seat_node: Node, reclined: bool = false) -> void:
	_stand_restore_pos = stand_pos
	_active_seat = seat_node
	_set_body_collision_enabled(false)
	global_position = seat_xform.origin
	visual_root.rotation = Vector3(0.0, seat_xform.basis.get_euler().y, 0.0)
	# Hips sit at +0.977m in local rig space; offset -0.88m places buttocks flush on seat cushion
	character_model.position = Vector3(0.0, -0.88, 0.04 if reclined else 0.06)
	velocity = Vector3.ZERO
	animation_controller.set_reclined_chair(reclined)
	_set_state(PlayerState.State.SITTING)
	animation_controller.update_state(PlayerState.State.SITTING, 0.0)
	audio_root.play_sit_stand()
	interaction_target_changed.emit("[ E ] Stand Up", null)
	interaction_feedback.emit("Seated. Press [E] or tap Stand Up to get up.")


func enter_bed(bed_xform: Transform3D, stand_pos: Vector3, bed_node: Node) -> void:
	_stand_restore_pos = stand_pos
	_active_seat = bed_node
	_set_body_collision_enabled(false)
	global_position = bed_xform.origin
	# Keep character aligned facing +Z along mattress; Skeleton3D reclines cleanly against the raised backrest with feet inside footboard
	visual_root.rotation = Vector3(0.0, bed_xform.basis.get_euler().y, 0.0)
	character_model.position = Vector3(0.0, -0.88, 0.0)
	velocity = Vector3.ZERO
	animation_controller.set_reclined_chair(false)
	_set_state(PlayerState.State.LYING)
	animation_controller.update_state(PlayerState.State.LYING, 0.0)
	audio_root.play_sit_stand()
	interaction_target_changed.emit("[ E ] Get Up from Bed", null)
	interaction_feedback.emit("Resting on bed. Press [E] or tap Get Up to stand.")


func play_action_animation(action_type: String, duration: float = 1.6) -> void:
	if current_state == PlayerState.State.SITTING or current_state == PlayerState.State.LYING:
		return
	velocity = Vector3.ZERO
	_action_timer = maxf(0.4, duration)
	animation_controller.start_interaction_action(action_type)
	_set_state(PlayerState.State.INTERACTING)
	animation_controller.update_state(PlayerState.State.INTERACTING, 0.0)


func exit_seat() -> void:
	if current_state != PlayerState.State.SITTING and current_state != PlayerState.State.LYING:
		return
	var prev_seat := _active_seat
	_set_state(PlayerState.State.GETTING_UP)
	animation_controller.set_reclined_chair(false)
	visual_root.rotation = Vector3(0.0, visual_root.rotation.y, 0.0)
	character_model.position = Vector3.ZERO
	global_position = _stand_restore_pos
	_set_body_collision_enabled(true)
	_active_seat = null
	audio_root.play_sit_stand()
	_set_state(PlayerState.State.IDLE)
	animation_controller.update_state(PlayerState.State.IDLE, 0.0)
	interaction_target_changed.emit("", null)
	if prev_seat != null and "interaction_id" in prev_seat and str(prev_seat.get("interaction_id")).contains("toilet"):
		InteractionVFX.spawn_toilet_flush(self, (prev_seat as Node3D).global_position + Vector3(0.0, 0.52, 0.08))
		if has_node("/root/AudioManager"):
			AudioManager.play_ui_confirm()
		interaction_feedback.emit("Used restroom and flushed.")
	else:
		interaction_feedback.emit("Stood up.")


func get_save_data() -> Dictionary:
	return {
		"position": [global_position.x, global_position.y, global_position.z],
		"last_safe_position": [last_safe_position.x, last_safe_position.y, last_safe_position.z],
		"facing_yaw": visual_root.rotation.y,
		"camera_yaw": camera_controller.target_yaw_rad,
		"camera_pitch": camera_controller.target_pitch_rad,
		"camera_zoom": camera_controller.desired_zoom,
	}


func restore_save_data(data: Dictionary, default_spawn: Vector3) -> bool:
	var pos_arr: Variant = data.get("position", [])
	var restored_pos := default_spawn
	var used_saved := false
	if typeof(pos_arr) == TYPE_ARRAY and (pos_arr as Array).size() == 3:
		var candidate := Vector3(float(pos_arr[0]), float(pos_arr[1]), float(pos_arr[2]))
		if _is_position_valid(candidate):
			restored_pos = candidate
			used_saved = true
		else:
			var safe_arr: Variant = data.get("last_safe_position", [])
			if typeof(safe_arr) == TYPE_ARRAY and (safe_arr as Array).size() == 3:
				var safe_cand := Vector3(float(safe_arr[0]), float(safe_arr[1]), float(safe_arr[2]))
				if _is_position_valid(safe_cand):
					restored_pos = safe_cand
					used_saved = true

	global_position = restored_pos
	last_safe_position = restored_pos
	if data.has("facing_yaw"):
		visual_root.rotation.y = float(data["facing_yaw"])
	if data.has("camera_yaw"):
		camera_controller.set_orientation(float(data["camera_yaw"]), float(data.get("camera_pitch", -0.22)))
	if data.has("camera_zoom"):
		camera_controller.set_zoom(float(data["camera_zoom"]))
	return used_saved


func _is_position_valid(pos: Vector3) -> bool:
	# Reject NaN, infinite, out-of-world-bounds, or subterranean coordinates
	if not pos.is_finite():
		return false
	if pos.y < -0.5 or pos.y > 10.0:
		return false
	if absf(pos.x) > 38.0 or absf(pos.z) > 34.0:
		return false
	return true


func _set_state(new_state: PlayerState.State) -> void:
	if current_state == new_state:
		return
	current_state = new_state
	state_changed.emit(new_state)


func _on_camera_mode_changed(mode: SettingsManager.CameraMode) -> void:
	visual_root.visible = (mode != SettingsManager.CameraMode.FIRST_PERSON)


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
