class_name PlayerAnimationController
extends Node
## Manages verified player animations mapped to PlayerState without forcing incompatible clips onto static meshes.

var _anim_player: AnimationPlayer = null
var _skeleton: Skeleton3D = null
var _available_clips: PackedStringArray = PackedStringArray()
var _current_clip: String = ""
var has_valid_rig: bool = false


func bind_model(model_root: Node) -> void:
	_anim_player = _find_node_of_class(model_root, "AnimationPlayer") as AnimationPlayer
	_skeleton = _find_node_of_class(model_root, "Skeleton3D") as Skeleton3D
	_available_clips = _anim_player.get_animation_list() if _anim_player != null else PackedStringArray()
	has_valid_rig = (_skeleton != null and _anim_player != null and not _available_clips.is_empty())
	_current_clip = ""
	if has_valid_rig:
		update_state(PlayerState.State.IDLE, 0.0)


func get_available_clips() -> PackedStringArray:
	return _available_clips


func update_state(state: PlayerState.State, horizontal_speed: float) -> void:
	if not has_valid_rig or _anim_player == null:
		return

	var desired := _resolve_clip_for_state(state)
	if desired.is_empty():
		return

	if desired != _current_clip:
		var anim := _anim_player.get_animation(desired)
		if anim != null:
			anim.loop_mode = Animation.LOOP_LINEAR
		_anim_player.play(desired, 0.18)
		_current_clip = desired

	# Synchronize locomotion playback speed with real ground velocity
	if state == PlayerState.State.WALKING:
		_anim_player.speed_scale = clampf(horizontal_speed / 3.2, 0.65, 1.35)
	elif state == PlayerState.State.FAST_WALKING:
		_anim_player.speed_scale = clampf(horizontal_speed / 4.6, 0.85, 1.45)
	else:
		_anim_player.speed_scale = 1.0


func _resolve_clip_for_state(state: PlayerState.State) -> String:
	var candidates: Array[String] = []
	match state:
		PlayerState.State.IDLE:
			candidates = ["Idle", "idle"]
		PlayerState.State.WALKING:
			candidates = ["Walk", "walk"]
		PlayerState.State.FAST_WALKING:
			candidates = ["Run", "run", "Walk", "walk"]
		PlayerState.State.SITTING:
			candidates = ["Sitting Idle", "Sit Idle", "Idle"]
		PlayerState.State.INTERACTING:
			candidates = ["Pick Up", "Wave", "Idle"]
		PlayerState.State.GETTING_UP:
			candidates = ["Stand Up", "Idle"]
	for c in candidates:
		if _anim_player.has_animation(c):
			return c
	return ""


func _find_node_of_class(node: Node, cls: String) -> Node:
	if node == null:
		return null
	if node.is_class(cls):
		return node
	for child in node.get_children():
		var found := _find_node_of_class(child, cls)
		if found != null:
			return found
	return null

