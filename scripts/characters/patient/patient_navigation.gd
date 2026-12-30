class_name PatientNavigation
extends Node
## Drives CharacterBody3D movement using NavigationAgent3D with map-sync safety, stuck detection, and smooth turning.

signal destination_reached()
signal navigation_failed(reason: String)

@export var arrival_tolerance: float = 0.45
@export var stuck_timeout_sec: float = 6.0
@export var turn_speed: float = 7.5
@export var acceleration: float = 8.0

var _body: CharacterBody3D = null
var _agent: NavigationAgent3D = null
var _visual_root: Node3D = null
var _has_target: bool = false
var _target_pos: Vector3 = Vector3.ZERO
var _stuck_timer: float = 0.0
var _last_check_pos: Vector3 = Vector3.ZERO
var _nav_ready_frames: int = 0
var last_error: String = ""


func setup(body: CharacterBody3D, agent: NavigationAgent3D, visual_root: Node3D) -> void:
	_body = body
	_agent = agent
	_visual_root = visual_root
	if _agent != null:
		_agent.path_desired_distance = 0.4
		_agent.target_desired_distance = arrival_tolerance
		_agent.path_max_distance = 1.5
		_agent.radius = 0.36
		_agent.height = 1.72
		_agent.neighbor_distance = 1.6


func set_destination(world_pos: Vector3) -> void:
	if _agent == null:
		return
	if _has_target and _target_pos.distance_squared_to(world_pos) < 0.04:
		return
	_target_pos = world_pos
	_has_target = true
	_stuck_timer = 0.0
	last_error = ""
	if _body != null:
		_last_check_pos = _body.global_position
	_agent.target_position = world_pos


func clear_destination() -> void:
	_has_target = false
	_stuck_timer = 0.0
	if _body != null:
		_body.velocity.x = 0.0
		_body.velocity.z = 0.0


func has_active_destination() -> bool:
	return _has_target


func is_map_synchronized() -> bool:
	if _agent == null or not _body.is_inside_tree():
		return false
	var map_rid := _agent.get_navigation_map()
	if not map_rid.is_valid():
		return false
	return NavigationServer3D.map_get_iteration_id(map_rid) > 0


func step_navigation(delta: float, move_speed: float, gravity: float) -> float:
	if _body == null or _agent == null:
		return 0.0

	if not _body.is_on_floor():
		_body.velocity.y -= gravity * delta

	if not _has_target:
		_body.velocity.x = move_toward(_body.velocity.x, 0.0, acceleration * delta)
		_body.velocity.z = move_toward(_body.velocity.z, 0.0, acceleration * delta)
		_body.move_and_slide()
		return Vector2(_body.velocity.x, _body.velocity.z).length()

	# Wait for navigation server map sync before querying paths
	if not is_map_synchronized():
		_nav_ready_frames += 1
		if _nav_ready_frames < 4:
			return 0.0

	# Check direct arrival distance in XZ plane
	var to_final := _target_pos - _body.global_position
	to_final.y = 0.0
	if to_final.length() <= arrival_tolerance or _agent.is_navigation_finished():
		_has_target = false
		_body.velocity.x = 0.0
		_body.velocity.z = 0.0
		_body.move_and_slide()
		destination_reached.emit()
		return 0.0

	var next_pt := _agent.get_next_path_position()
	var dir := next_pt - _body.global_position
	dir.y = 0.0

	if dir.length_squared() < 0.0004:
		# Fallback toward final target if nav path returned current point
		dir = to_final
	if dir.length_squared() > 0.0001:
		dir = dir.normalized()

	var desired_vel := dir * move_speed
	_body.velocity.x = move_toward(_body.velocity.x, desired_vel.x, acceleration * delta)
	_body.velocity.z = move_toward(_body.velocity.z, desired_vel.z, acceleration * delta)
	_body.move_and_slide()

	# Smoothly rotate visual root toward travel direction
	var horiz_speed := Vector2(_body.velocity.x, _body.velocity.z).length()
	if _visual_root != null and horiz_speed > 0.08:
		var yaw := atan2(_body.velocity.x, _body.velocity.z)
		_visual_root.rotation.y = lerp_angle(_visual_root.rotation.y, yaw, clampf(turn_speed * delta, 0.0, 1.0))

	# Stuck detection
	if _body.global_position.distance_squared_to(_last_check_pos) > 0.09:
		_last_check_pos = _body.global_position
		_stuck_timer = 0.0
	else:
		_stuck_timer += delta
		if _stuck_timer >= stuck_timeout_sec:
			last_error = "Navigation stuck timeout toward %s" % str(_target_pos)
			_has_target = false
			navigation_failed.emit(last_error)

	return horiz_speed
