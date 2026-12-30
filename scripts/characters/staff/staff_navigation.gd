class_name StaffNavigation
extends Node
## Drives rigged staff CharacterBody3D movement using NavigationAgent3D with map-sync and stuck safety.

signal destination_reached()
signal navigation_failed(reason: String)

@export var arrival_tolerance: float = 0.5
@export var stuck_timeout_sec: float = 6.0
@export var move_speed: float = 1.45

var _body: CharacterBody3D = null
var _agent: NavigationAgent3D = null
var _visual_root: Node3D = null
var _has_target: bool = false
var _target_pos: Vector3 = Vector3.ZERO
var _stuck_timer: float = 0.0
var _last_pos: Vector3 = Vector3.ZERO


func setup(body: CharacterBody3D, agent: NavigationAgent3D, visual_root: Node3D) -> void:
	_body = body
	_agent = agent
	_visual_root = visual_root
	if _agent != null:
		_agent.radius = 0.36
		_agent.height = 1.72
		_agent.target_desired_distance = arrival_tolerance


func set_destination(world_pos: Vector3) -> void:
	if _agent == null:
		return
	if _has_target and _target_pos.distance_squared_to(world_pos) < 0.04:
		return
	_target_pos = world_pos
	_has_target = true
	_stuck_timer = 0.0
	if _body != null:
		_last_pos = _body.global_position
	_agent.target_position = world_pos


func clear_destination() -> void:
	_has_target = false
	if _body != null:
		_body.velocity.x = 0.0
		_body.velocity.z = 0.0


func has_active_destination() -> bool:
	return _has_target


func step_navigation(delta: float, gravity: float) -> float:
	if _body == null or _agent == null:
		return 0.0
	if not _body.is_on_floor():
		_body.velocity.y -= gravity * delta
	if not _has_target:
		_body.velocity.x = move_toward(_body.velocity.x, 0.0, 10.0 * delta)
		_body.velocity.z = move_toward(_body.velocity.z, 0.0, 10.0 * delta)
		_body.move_and_slide()
		return 0.0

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
		dir = to_final
	dir = dir.normalized()

	_body.velocity.x = move_toward(_body.velocity.x, dir.x * move_speed, 8.0 * delta)
	_body.velocity.z = move_toward(_body.velocity.z, dir.z * move_speed, 8.0 * delta)
	_body.move_and_slide()

	var spd := Vector2(_body.velocity.x, _body.velocity.z).length()
	if _visual_root != null and spd > 0.08:
		_visual_root.rotation.y = lerp_angle(_visual_root.rotation.y, atan2(_body.velocity.x, _body.velocity.z), clampf(8.0 * delta, 0.0, 1.0))

	if _body.global_position.distance_squared_to(_last_pos) > 0.09:
		_last_pos = _body.global_position
		_stuck_timer = 0.0
	else:
		_stuck_timer += delta
		if _stuck_timer >= stuck_timeout_sec:
			_has_target = false
			navigation_failed.emit("Staff navigation stuck toward %s" % str(_target_pos))
	return spd
