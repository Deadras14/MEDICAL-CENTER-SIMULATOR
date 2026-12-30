class_name MobileControls
extends Control
## Multitouch Android/iOS control layer: virtual joystick, camera swipe/pinch region, dynamic interact button,
## quick-walk toggle, zoom controls, settings/pause hooks, and left/right-handed layout support.

signal move_input_changed(move_vec: Vector2)
signal camera_dragged(delta: Vector2)
signal zoom_requested(delta_steps: float)
signal interact_pressed()
signal fast_walk_toggled(active: bool)
signal pause_pressed()
signal settings_pressed()

@export var dead_zone: float = 0.14
@export var max_radius: float = 64.0

@onready var joystick_area: Control = $JoystickArea
@onready var joystick_base: Panel = $JoystickArea/Base
@onready var joystick_knob: Panel = $JoystickArea/Base/Knob
@onready var camera_touch_area: Control = $CameraTouchArea
@onready var right_buttons: VBoxContainer = $RightButtons
@onready var interact_btn: Button = $RightButtons/InteractBtn
@onready var quick_walk_btn: Button = $RightButtons/QuickWalkBtn
@onready var zoom_in_btn: Button = $RightButtons/ZoomRow/ZoomInBtn
@onready var zoom_out_btn: Button = $RightButtons/ZoomRow/ZoomOutBtn
@onready var pause_btn: Button = $TopRightUtility/PauseBtn
@onready var settings_btn: Button = $TopRightUtility/SettingsBtn

var _joy_finger: int = -1
var _cam_finger: int = -1
var _pinch_finger: int = -1
var _cam_positions: Dictionary = {}
var _last_pinch_dist: float = 0.0
var current_move_vector: Vector2 = Vector2.ZERO


func _ready() -> void:
	interact_btn.visible = false
	interact_btn.pressed.connect(func() -> void: interact_pressed.emit())
	quick_walk_btn.toggled.connect(func(v: bool) -> void: fast_walk_toggled.emit(v))
	zoom_in_btn.pressed.connect(func() -> void: zoom_requested.emit(-1.0))
	zoom_out_btn.pressed.connect(func() -> void: zoom_requested.emit(1.0))
	pause_btn.pressed.connect(func() -> void: pause_pressed.emit())
	settings_btn.pressed.connect(func() -> void: settings_pressed.emit())

	if has_node("/root/SettingsManager"):
		SettingsManager.settings_changed.connect(apply_layout_settings)
		apply_layout_settings()


func apply_layout_settings() -> void:
	if not has_node("/root/SettingsManager"):
		return
	visible = SettingsManager.show_mobile_controls
	var jscale := SettingsManager.joystick_size
	joystick_base.scale = Vector2.ONE * jscale

	# Support left-handed vs right-handed control mirroring
	if SettingsManager.left_handed_layout:
		joystick_area.anchor_left = 1.0
		joystick_area.anchor_right = 1.0
		joystick_area.offset_left = -220.0
		joystick_area.offset_right = -24.0
		right_buttons.anchor_left = 0.0
		right_buttons.anchor_right = 0.0
		right_buttons.offset_left = 24.0
		right_buttons.offset_right = 210.0
	else:
		joystick_area.anchor_left = 0.0
		joystick_area.anchor_right = 0.0
		joystick_area.offset_left = 24.0
		joystick_area.offset_right = 220.0
		right_buttons.anchor_left = 1.0
		right_buttons.anchor_right = 1.0
		right_buttons.offset_left = -210.0
		right_buttons.offset_right = -24.0


func set_interaction_target(label_text: String) -> void:
	var clean := label_text.strip_edges()
	interact_btn.visible = not clean.is_empty()
	if interact_btn.visible:
		interact_btn.text = clean


func _input(event: InputEvent) -> void:
	if not visible:
		return

	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		_handle_screen_touch(st)
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		_handle_screen_drag(sd)


func _handle_screen_touch(st: InputEventScreenTouch) -> void:
	if st.pressed:
		if _joy_finger == -1 and joystick_area.get_global_rect().has_point(st.position):
			_joy_finger = st.index
			_update_joystick(st.position)
		elif camera_touch_area.get_global_rect().has_point(st.position) and not _is_over_button(st.position):
			_cam_positions[st.index] = st.position
			if _cam_finger == -1:
				_cam_finger = st.index
			elif _pinch_finger == -1:
				_pinch_finger = st.index
				_last_pinch_dist = _cam_positions[_cam_finger].distance_to(_cam_positions[_pinch_finger])
	else:
		if st.index == _joy_finger:
			_joy_finger = -1
			reset_joystick()
		if st.index == _cam_finger:
			_cam_finger = -1
		if st.index == _pinch_finger:
			_pinch_finger = -1
		_cam_positions.erase(st.index)


func _handle_screen_drag(sd: InputEventScreenDrag) -> void:
	if sd.index == _joy_finger:
		_update_joystick(sd.position)
	elif sd.index == _cam_finger or sd.index == _pinch_finger:
		_cam_positions[sd.index] = sd.position
		if _cam_finger != -1 and _pinch_finger != -1 and _cam_positions.has(_cam_finger) and _cam_positions.has(_pinch_finger):
			var dist: float = _cam_positions[_cam_finger].distance_to(_cam_positions[_pinch_finger])
			var diff: float = _last_pinch_dist - dist
			if absf(diff) > 6.0:
				zoom_requested.emit(signf(diff) * 0.35)
				_last_pinch_dist = dist
		elif sd.index == _cam_finger:
			camera_dragged.emit(sd.relative)


func _update_joystick(global_touch_pos: Vector2) -> void:
	var base_center := joystick_base.get_global_rect().get_center()
	var offset := global_touch_pos - base_center
	var radius := maxf(16.0, max_radius * joystick_base.scale.x)
	var clamped := offset.limit_length(radius)
	var norm := clamped / radius

	# Apply deadzone smoothly
	if norm.length() < dead_zone:
		current_move_vector = Vector2.ZERO
	else:
		var scaled_mag := (norm.length() - dead_zone) / (1.0 - dead_zone)
		current_move_vector = norm.normalized() * clampf(scaled_mag, 0.0, 1.0)

	# Move visual knob relative to base center
	var local_center := joystick_base.size * 0.5
	joystick_knob.position = local_center + (clamped / maxf(0.1, joystick_base.scale.x)) - (joystick_knob.size * 0.5)
	move_input_changed.emit(current_move_vector)


func reset_joystick() -> void:
	current_move_vector = Vector2.ZERO
	if joystick_base != null and joystick_knob != null:
		joystick_knob.position = (joystick_base.size - joystick_knob.size) * 0.5
	move_input_changed.emit(Vector2.ZERO)


func _is_over_button(pos: Vector2) -> bool:
	for btn in [interact_btn, quick_walk_btn, zoom_in_btn, zoom_out_btn, pause_btn, settings_btn]:
		if btn != null and btn.visible and btn.get_global_rect().has_point(pos):
			return true
	return false

