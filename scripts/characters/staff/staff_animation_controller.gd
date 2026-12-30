class_name StaffAnimationController
extends Node
## Plays verified animations on rigged staff models; keeps static medical staff models completely stable without deformation.

var _anim_player: AnimationPlayer = null
var _skeleton: Skeleton3D = null
var _clips: PackedStringArray = PackedStringArray()
var _current_clip: String = ""
var has_valid_rig: bool = false


func bind_model(model_root: Node) -> void:
	_anim_player = _find_by_class(model_root, "AnimationPlayer") as AnimationPlayer
	_skeleton = _find_by_class(model_root, "Skeleton3D") as Skeleton3D
	_clips = _anim_player.get_animation_list() if _anim_player != null else PackedStringArray()
	has_valid_rig = (_skeleton != null and _anim_player != null and not _clips.is_empty())
	_current_clip = ""
	if has_valid_rig:
		play_clip("Idle")


func get_available_clips() -> PackedStringArray:
	return _clips


func update_for_state(st: StaffStateMachine.State, horiz_speed: float) -> void:
	if not has_valid_rig or _anim_player == null:
		return
	var moving := st in [
		StaffStateMachine.State.WALKING_TO_WORKSTATION,
		StaffStateMachine.State.MOVING_TO_ASSIGNED_TASK,
		StaffStateMachine.State.RETURNING_FROM_BREAK,
		StaffStateMachine.State.WALKING_TO_EXIT,
	]
	if moving and horiz_speed > 0.08:
		play_clip("Walk", clampf(horiz_speed / 1.35, 0.7, 1.4))
	else:
		play_clip("Idle", 1.0)


func play_clip(clip_name: String, speed_scale: float = 1.0) -> bool:
	if _anim_player == null or not _anim_player.has_animation(clip_name):
		return false
	if _current_clip != clip_name:
		var a := _anim_player.get_animation(clip_name)
		if a != null:
			a.loop_mode = Animation.LOOP_LINEAR
		_anim_player.play(clip_name, 0.2)
		_current_clip = clip_name
	_anim_player.speed_scale = speed_scale
	return true


func _find_by_class(node: Node, cls: String) -> Node:
	if node == null:
		return null
	if node.is_class(cls):
		return node
	for c in node.get_children():
		var f := _find_by_class(c, cls)
		if f != null:
			return f
	return null
