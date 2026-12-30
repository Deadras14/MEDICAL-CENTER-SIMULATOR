class_name PlayerAnimationController
extends Node
## Manages verified player animations mapped to PlayerState, plus procedural Skeleton3D sitting & lying poses
## so the character genuinely sits on chairs and lies flat on beds.

var _anim_player: AnimationPlayer = null
var _skeleton: Skeleton3D = null
var _available_clips: PackedStringArray = PackedStringArray()
var _current_clip: String = ""
var _active_state: PlayerState.State = PlayerState.State.IDLE
var has_valid_rig: bool = false

# Cached bone indices for procedural sitting & lying posture
var _bone_ul_l: int = -1
var _bone_ul_r: int = -1
var _bone_ll_l: int = -1
var _bone_ll_r: int = -1
var _bone_ua_l: int = -1
var _bone_ua_r: int = -1
var _bone_la_l: int = -1
var _bone_la_r: int = -1
var _bone_spine: int = -1


func bind_model(model_root: Node) -> void:
	_anim_player = _find_node_of_class(model_root, "AnimationPlayer") as AnimationPlayer
	_skeleton = _find_node_of_class(model_root, "Skeleton3D") as Skeleton3D
	_available_clips = _anim_player.get_animation_list() if _anim_player != null else PackedStringArray()
	has_valid_rig = (_skeleton != null and _anim_player != null and not _available_clips.is_empty())
	_current_clip = ""

	if _skeleton != null:
		_bone_ul_l = _skeleton.find_bone("UpperLeg_L")
		_bone_ul_r = _skeleton.find_bone("UpperLeg_R")
		_bone_ll_l = _skeleton.find_bone("LowerLeg_L")
		_bone_ll_r = _skeleton.find_bone("LowerLeg_R")
		_bone_ua_l = _skeleton.find_bone("UpperArm_L")
		_bone_ua_r = _skeleton.find_bone("UpperArm_R")
		_bone_la_l = _skeleton.find_bone("LowerArm_L")
		_bone_la_r = _skeleton.find_bone("LowerArm_R")
		_bone_spine = _skeleton.find_bone("Spine")

	if has_valid_rig:
		update_state(PlayerState.State.IDLE, 0.0)


func get_available_clips() -> PackedStringArray:
	return _available_clips


func _process(_delta: float) -> void:
	if not has_valid_rig or _skeleton == null:
		return
	if _active_state == PlayerState.State.SITTING:
		_apply_sitting_pose()
	elif _active_state == PlayerState.State.LYING:
		_apply_lying_pose()


func update_state(state: PlayerState.State, horizontal_speed: float) -> void:
	var prev_state := _active_state
	_active_state = state
	if not has_valid_rig or _anim_player == null:
		return

	# Reset procedural bone pose overrides when returning to standing/walking
	if (prev_state == PlayerState.State.SITTING or prev_state == PlayerState.State.LYING) and (
		state != PlayerState.State.SITTING and state != PlayerState.State.LYING
	) and _skeleton != null:
		_skeleton.reset_bone_poses()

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
	elif state == PlayerState.State.SITTING or state == PlayerState.State.LYING:
		_anim_player.speed_scale = 0.55
	else:
		_anim_player.speed_scale = 1.0

	if state == PlayerState.State.SITTING:
		_apply_sitting_pose()
	elif state == PlayerState.State.LYING:
		_apply_lying_pose()


func _apply_sitting_pose() -> void:
	if _skeleton == null:
		return
	# Bend thighs forward ~88 deg and knees downward ~88 deg for natural seated posture
	_set_bone_rest_offset_deg(_bone_ul_l, Vector3(-88.0, 0.0, 4.0))
	_set_bone_rest_offset_deg(_bone_ul_r, Vector3(-88.0, 0.0, -4.0))
	_set_bone_rest_offset_deg(_bone_ll_l, Vector3(88.0, 0.0, 0.0))
	_set_bone_rest_offset_deg(_bone_ll_r, Vector3(88.0, 0.0, 0.0))
	# Relax arms gently forward toward lap
	_set_bone_rest_offset_deg(_bone_ua_l, Vector3(-22.0, 0.0, 8.0))
	_set_bone_rest_offset_deg(_bone_ua_r, Vector3(-22.0, 0.0, -8.0))
	_set_bone_rest_offset_deg(_bone_la_l, Vector3(-38.0, 0.0, 0.0))
	_set_bone_rest_offset_deg(_bone_la_r, Vector3(-38.0, 0.0, 0.0))
	_set_bone_rest_offset_deg(_bone_spine, Vector3(5.0, 0.0, 0.0))


func _apply_lying_pose() -> void:
	if _skeleton == null:
		return
	# Relax legs flat & straight and arms resting comfortably alongside torso on the bed
	_set_bone_rest_offset_deg(_bone_ul_l, Vector3(4.0, 0.0, 3.0))
	_set_bone_rest_offset_deg(_bone_ul_r, Vector3(4.0, 0.0, -3.0))
	_set_bone_rest_offset_deg(_bone_ll_l, Vector3(5.0, 0.0, 0.0))
	_set_bone_rest_offset_deg(_bone_ll_r, Vector3(5.0, 0.0, 0.0))
	_set_bone_rest_offset_deg(_bone_ua_l, Vector3(0.0, 0.0, 12.0))
	_set_bone_rest_offset_deg(_bone_ua_r, Vector3(0.0, 0.0, -12.0))
	_set_bone_rest_offset_deg(_bone_la_l, Vector3(-10.0, 0.0, 0.0))
	_set_bone_rest_offset_deg(_bone_la_r, Vector3(-10.0, 0.0, 0.0))


func _set_bone_rest_offset_deg(bone_idx: int, euler_deg: Vector3) -> void:
	if bone_idx < 0 or _skeleton == null:
		return
	var rest_rot := _skeleton.get_bone_rest(bone_idx).basis.get_rotation_quaternion()
	var offset_rot := Quaternion.from_euler(Vector3(deg_to_rad(euler_deg.x), deg_to_rad(euler_deg.y), deg_to_rad(euler_deg.z)))
	_skeleton.set_bone_pose_rotation(bone_idx, rest_rot * offset_rot)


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
		PlayerState.State.LYING:
			candidates = ["Lying Idle", "Lay Idle", "Idle"]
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
