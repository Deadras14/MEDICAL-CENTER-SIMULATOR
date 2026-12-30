class_name PlayerAnimationController
extends Node
## Manages verified player animations mapped to PlayerState, plus anatomically calibrated Skeleton3D
## sitting (with natural hand-on-lap placement and lifelike idle gestures) and lying poses.

var _anim_player: AnimationPlayer = null
var _skeleton: Skeleton3D = null
var _available_clips: PackedStringArray = PackedStringArray()
var _current_clip: String = ""
var _active_state: PlayerState.State = PlayerState.State.IDLE
var _is_reclined_chair: bool = false
var _action_type: String = ""
var _action_time: float = 0.0
var _pose_time: float = 0.0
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
var _bone_hand_l: int = -1
var _bone_hand_r: int = -1
var _bone_spine: int = -1
var _bone_chest: int = -1
var _bone_head: int = -1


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
		_bone_hand_l = _skeleton.find_bone("Hand_L")
		_bone_hand_r = _skeleton.find_bone("Hand_R")
		_bone_spine = _skeleton.find_bone("Spine")
		_bone_chest = _skeleton.find_bone("Chest")
		_bone_head = _skeleton.find_bone("Head")

	if has_valid_rig:
		update_state(PlayerState.State.IDLE, 0.0)


func get_available_clips() -> PackedStringArray:
	return _available_clips


func _process(delta: float) -> void:
	if not has_valid_rig or _skeleton == null:
		return
	if _active_state == PlayerState.State.SITTING:
		_pose_time += delta
		_apply_sitting_pose(_pose_time)
	elif _active_state == PlayerState.State.LYING:
		_pose_time += delta
		_apply_lying_pose(_pose_time)
	elif _active_state == PlayerState.State.INTERACTING and not _action_type.is_empty():
		_action_time += delta
		_apply_interaction_action_pose(_action_type, _action_time)


func update_state(state: PlayerState.State, horizontal_speed: float) -> void:
	var prev_state := _active_state
	_active_state = state
	if not has_valid_rig or _anim_player == null:
		return

	if prev_state != state and (state == PlayerState.State.SITTING or state == PlayerState.State.LYING):
		_pose_time = 0.0

	# Reset procedural bone pose overrides when returning to standing/walking
	if (prev_state == PlayerState.State.SITTING or prev_state == PlayerState.State.LYING or prev_state == PlayerState.State.INTERACTING) and (
		state != PlayerState.State.SITTING and state != PlayerState.State.LYING and state != PlayerState.State.INTERACTING
	) and _skeleton != null:
		_action_type = ""
		_skeleton.reset_bone_poses()

	if state == PlayerState.State.SITTING or state == PlayerState.State.LYING or (state == PlayerState.State.INTERACTING and not _action_type.is_empty()):
		# Stop Idle track from fighting procedural Skeleton3D poses; breathing & gestures run smoothly in _process
		if _anim_player.is_playing():
			_anim_player.stop()
		_current_clip = ""
		if state == PlayerState.State.SITTING:
			_apply_sitting_pose(_pose_time)
		elif state == PlayerState.State.LYING:
			_apply_lying_pose(_pose_time)
		else:
			_apply_interaction_action_pose(_action_type, _action_time)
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
	elif state == PlayerState.State.SITTING or state == PlayerState.State.LYING:
		_anim_player.speed_scale = 0.25
	else:
		_anim_player.speed_scale = 1.0

	if state == PlayerState.State.SITTING:
		_apply_sitting_pose(_pose_time)
	elif state == PlayerState.State.LYING:
		_apply_lying_pose(_pose_time)


func set_reclined_chair(reclined: bool) -> void:
	_is_reclined_chair = reclined


func start_interaction_action(action_type: String) -> void:
	_action_type = action_type
	_action_time = 0.0
	if _skeleton != null:
		_skeleton.reset_bone_poses()


func clear_interaction_action() -> void:
	_action_type = ""
	if _skeleton != null:
		_skeleton.reset_bone_poses()


func _apply_interaction_action_pose(action: String, t: float) -> void:
	if _skeleton == null:
		return
	match action:
		"sanitize":
			# Phase 1 (0..0.45s): pump dispenser with right hand; Phase 2 (0.45s+): briskly rub hands together
			if t < 0.45:
				var pump := sin((t / 0.45) * PI)
				_set_bone_rest_offset_deg(_bone_spine, Vector3(6.0 * pump, 0.0, 0.0))
				_set_bone_rest_offset_deg(_bone_ua_r, Vector3(-52.0 * pump, -12.0, 22.0))
				_set_bone_rest_offset_deg(_bone_la_r, Vector3(-35.0 * pump, 10.0, 8.0))
				_set_bone_rest_offset_deg(_bone_ua_l, Vector3(-28.0, 12.0, -24.0))
				_set_bone_rest_offset_deg(_bone_la_l, Vector3(-55.0, -24.0, -14.0))
			else:
				var rub := sin((t - 0.45) * 14.0)
				_set_bone_rest_offset_deg(_bone_spine, Vector3(4.0, 0.0, 0.0))
				_set_bone_rest_offset_deg(_bone_head, Vector3(12.0, 0.0, 0.0))
				_set_bone_rest_offset_deg(_bone_ua_l, Vector3(-34.0 + rub * 6.0, 14.0, -24.0))
				_set_bone_rest_offset_deg(_bone_la_l, Vector3(-68.0 - rub * 10.0, -32.0, -16.0))
				_set_bone_rest_offset_deg(_bone_ua_r, Vector3(-34.0 - rub * 6.0, -14.0, 24.0))
				_set_bone_rest_offset_deg(_bone_la_r, Vector3(-68.0 + rub * 10.0, 32.0, 16.0))
		"wash_hands":
			# Lean slightly forward over the sink and wash/rub hands under running water
			var scrub := sin(t * 11.0)
			_set_bone_rest_offset_deg(_bone_spine, Vector3(14.0, 0.0, 0.0))
			_set_bone_rest_offset_deg(_bone_chest, Vector3(6.0, 0.0, 0.0))
			_set_bone_rest_offset_deg(_bone_head, Vector3(18.0, sin(t * 2.0) * 5.0, 0.0))
			_set_bone_rest_offset_deg(_bone_ua_l, Vector3(-48.0 + scrub * 5.0, 16.0, -22.0))
			_set_bone_rest_offset_deg(_bone_la_l, Vector3(-46.0 - scrub * 12.0, -28.0, -12.0))
			_set_bone_rest_offset_deg(_bone_ua_r, Vector3(-48.0 - scrub * 5.0, -16.0, 22.0))
			_set_bone_rest_offset_deg(_bone_la_r, Vector3(-46.0 + scrub * 12.0, 28.0, 12.0))
		"weigh":
			# Look down at weight scale readout and nod gently
			_set_bone_rest_offset_deg(_bone_spine, Vector3(6.0, 0.0, 0.0))
			_set_bone_rest_offset_deg(_bone_head, Vector3(24.0 + sin(t * 4.0) * 4.0, 0.0, 0.0))
			_set_bone_rest_offset_deg(_bone_ua_l, Vector3(-8.0, 0.0, -28.0))
			_set_bone_rest_offset_deg(_bone_ua_r, Vector3(-8.0, 0.0, 28.0))
		_:
			# Default "operate": raise hands to tap/adjust medical equipment or inspect cabinet
			var tap := sin(t * 8.0)
			_set_bone_rest_offset_deg(_bone_spine, Vector3(6.0, 0.0, 0.0))
			_set_bone_rest_offset_deg(_bone_head, Vector3(8.0, sin(t * 2.5) * 6.0, 0.0))
			_set_bone_rest_offset_deg(_bone_ua_r, Vector3(-48.0 + tap * 8.0, -10.0, 22.0))
			_set_bone_rest_offset_deg(_bone_la_r, Vector3(-44.0 - tap * 12.0, 14.0, 10.0))
			_set_bone_rest_offset_deg(_bone_ua_l, Vector3(-26.0, 8.0, -26.0))
			_set_bone_rest_offset_deg(_bone_la_l, Vector3(-36.0, -14.0, -8.0))


func _apply_sitting_pose(t: float) -> void:
	if _skeleton == null:
		return
	if _is_reclined_chair:
		# Reclined dental chair posture: upper body & head rest back on the dental backrest,
		# thighs horizontal on seat cushion and calves resting cleanly ON TOP of the dental legrest
		var d_breath := sin(t * 1.6) * 1.2
		_set_bone_rest_offset_deg(_bone_ul_l, Vector3(-88.0, 4.0, 2.0))
		_set_bone_rest_offset_deg(_bone_ul_r, Vector3(-88.0, -4.0, -2.0))
		_set_bone_rest_offset_deg(_bone_ll_l, Vector3(22.0, 0.0, 0.0))
		_set_bone_rest_offset_deg(_bone_ll_r, Vector3(22.0, 0.0, 0.0))
		_set_bone_rest_offset_deg(_bone_spine, Vector3(-24.0, 0.0, 0.0))
		_set_bone_rest_offset_deg(_bone_chest, Vector3(-14.0 + d_breath, 0.0, 0.0))
		_set_bone_rest_offset_deg(_bone_head, Vector3(10.0, sin(t * 0.4) * 6.0, 0.0))
		_set_bone_rest_offset_deg(_bone_ua_l, Vector3(-10.0, 4.0, -28.0))
		_set_bone_rest_offset_deg(_bone_la_l, Vector3(-42.0, -16.0, -10.0))
		_set_bone_rest_offset_deg(_bone_hand_l, Vector3(6.0, 0.0, -4.0))
		_set_bone_rest_offset_deg(_bone_ua_r, Vector3(-10.0, -4.0, 28.0))
		_set_bone_rest_offset_deg(_bone_la_r, Vector3(-42.0, 16.0, 10.0))
		_set_bone_rest_offset_deg(_bone_hand_r, Vector3(6.0, 0.0, 4.0))
		return

	# Standard upright chair posture: thighs horizontal along seat (+Z forward), shins vertical down to floor
	_set_bone_rest_offset_deg(_bone_ul_l, Vector3(-89.0, 4.0, 2.0))
	_set_bone_rest_offset_deg(_bone_ul_r, Vector3(-89.0, -4.0, -2.0))
	_set_bone_rest_offset_deg(_bone_ll_l, Vector3(89.0, 0.0, 0.0))
	_set_bone_rest_offset_deg(_bone_ll_r, Vector3(89.0, 0.0, 0.0))

	# Lifelike breathing & subtle clinic waiting gestures
	var breath := sin(t * 1.8) * 1.4
	var glance_yaw := sin(t * 0.55) * 14.0
	var glance_pitch := sin(t * 0.9) * 3.5

	# Periodic subtle right-hand check-watch / resting gesture every ~8s
	var gesture_phase := fmod(t, 8.0)
	var watch_lift := 0.0
	if gesture_phase > 3.5 and gesture_phase < 6.0:
		watch_lift = sin(((gesture_phase - 3.5) / 2.5) * PI)

	# Spine, chest & head
	_set_bone_rest_offset_deg(_bone_spine, Vector3(4.0 + breath * 0.3, 0.0, 0.0))
	_set_bone_rest_offset_deg(_bone_chest, Vector3(2.0 + breath, 0.0, 0.0))
	_set_bone_rest_offset_deg(_bone_head, Vector3(glance_pitch + watch_lift * 12.0, glance_yaw - watch_lift * 10.0, 0.0))

	# Arms brought INWARD from A-pose (-Z for L, +Z for R) so elbows stay beside torso and hands rest on lap/thighs
	_set_bone_rest_offset_deg(_bone_ua_l, Vector3(-20.0, 6.0, -28.0))
	_set_bone_rest_offset_deg(_bone_la_l, Vector3(-48.0, -18.0, -12.0))
	_set_bone_rest_offset_deg(_bone_hand_l, Vector3(8.0, 0.0, -6.0))

	# Right arm rests on right thigh, occasionally lifting slightly to check watch/notes
	_set_bone_rest_offset_deg(_bone_ua_r, Vector3(-20.0 - watch_lift * 18.0, -6.0, 28.0))
	_set_bone_rest_offset_deg(_bone_la_r, Vector3(-48.0 - watch_lift * 34.0, 18.0 + watch_lift * 16.0, 12.0))
	_set_bone_rest_offset_deg(_bone_hand_r, Vector3(8.0 - watch_lift * 12.0, 0.0, 6.0))


func _apply_lying_pose(t: float) -> void:
	if _skeleton == null:
		return
	var breath := sin(t * 1.4) * 1.4
	var head_rest := sin(t * 0.45) * 9.0

	# Semi-Fowler's hospital bed / exam table reclined posture:
	# Thighs & shins stay horizontal ON TOP of the mattress (-92 deg hip pitch, +4 deg knee) so feet NEVER drop through the bed
	_set_bone_rest_offset_deg(_bone_ul_l, Vector3(-92.0, 3.0, 2.0))
	_set_bone_rest_offset_deg(_bone_ul_r, Vector3(-92.0, -3.0, -2.0))
	_set_bone_rest_offset_deg(_bone_ll_l, Vector3(4.0, 0.0, 0.0))
	_set_bone_rest_offset_deg(_bone_ll_r, Vector3(4.0, 0.0, 0.0))

	# Upper torso reclined cleanly against the front of the raised hospital backrest (~36 deg total)
	_set_bone_rest_offset_deg(_bone_spine, Vector3(-24.0, 0.0, 0.0))
	_set_bone_rest_offset_deg(_bone_chest, Vector3(-12.0 + breath, 0.0, 0.0))
	_set_bone_rest_offset_deg(_bone_head, Vector3(14.0, head_rest, 0.0))

	# Arms resting naturally alongside torso / on lap on the mattress
	_set_bone_rest_offset_deg(_bone_ua_l, Vector3(-12.0, 4.0, -30.0))
	_set_bone_rest_offset_deg(_bone_la_l, Vector3(-26.0, -10.0, -8.0))
	_set_bone_rest_offset_deg(_bone_ua_r, Vector3(-12.0, -4.0, 30.0))
	_set_bone_rest_offset_deg(_bone_la_r, Vector3(-26.0, 10.0, 8.0))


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
