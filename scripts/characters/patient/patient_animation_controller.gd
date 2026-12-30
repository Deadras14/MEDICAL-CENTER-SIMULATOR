class_name PatientAnimationController
extends Node
## Controls verified patient NPC animations with velocity sync and randomized idle variation.
## Never forces incompatible skeletons or nonexistent clips onto characters.

var _anim_player: AnimationPlayer = null
var _skeleton: Skeleton3D = null
var _available_clips: PackedStringArray = PackedStringArray()
var _current_clip: String = ""
var has_valid_rig: bool = false
var _idle_variation_timer: float = 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_idle_variation_timer = _rng.randf_range(3.0, 8.0)


func bind_model(model_root: Node) -> void:
	_anim_player = _find_by_class(model_root, "AnimationPlayer") as AnimationPlayer
	_skeleton = _find_by_class(model_root, "Skeleton3D") as Skeleton3D
	_available_clips = _anim_player.get_animation_list() if _anim_player != null else PackedStringArray()
	has_valid_rig = (_skeleton != null and _anim_player != null and not _available_clips.is_empty())
	_current_clip = ""
	if has_valid_rig:
		play_clip("Idle", 1.0)


func get_available_clips() -> PackedStringArray:
	return _available_clips


func update_for_state(state: PatientStateMachine.State, horizontal_speed: float, delta: float) -> void:
	if not has_valid_rig or _anim_player == null:
		return

	var is_walking_state := state in [
		PatientStateMachine.State.ENTERING_FACILITY,
		PatientStateMachine.State.WALKING_TO_RECEPTION,
		PatientStateMachine.State.WALKING_TO_SEAT,
		PatientStateMachine.State.WALKING_TO_CONSULTATION,
		PatientStateMachine.State.WALKING_TO_EXIT,
		PatientStateMachine.State.LEAVING,
	]

	if is_walking_state and horizontal_speed > 0.08:
		var spd := clampf(horizontal_speed / 1.25, 0.65, 1.45)
		play_clip("Walk", spd)
		return

	if state == PatientStateMachine.State.SITTING or state == PatientStateMachine.State.WAITING_FOR_SERVICE:
		if _anim_player.has_animation("Sitting Idle"):
			play_clip("Sitting Idle", 1.0)
		else:
			# Verified everyday patient models only have Idle/Walk/Run; play subtle Idle with varied speed
			_idle_variation_timer -= delta
			if _idle_variation_timer <= 0.0:
				_idle_variation_timer = _rng.randf_range(4.0, 9.0)
				if _anim_player.has_animation("Look Around"):
					play_clip("Look Around", 0.9)
					return
			play_clip("Idle", _rng.randf_range(0.88, 1.05) if _current_clip != "Idle" else _anim_player.speed_scale)
		return

	play_clip("Idle", 1.0)


func play_clip(clip_name: String, speed_scale: float = 1.0) -> bool:
	if _anim_player == null or not _anim_player.has_animation(clip_name):
		return false
	if _current_clip != clip_name:
		var anim := _anim_player.get_animation(clip_name)
		if anim != null:
			anim.loop_mode = Animation.LOOP_LINEAR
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
		var found := _find_by_class(c, cls)
		if found != null:
			return found
	return null
