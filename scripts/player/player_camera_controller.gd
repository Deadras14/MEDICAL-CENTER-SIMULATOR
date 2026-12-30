class_name PlayerCameraController
extends Node3D
## Third-person (and optional first-person) SpringArm3D camera controller with indoor collision handling.

signal zoom_changed(new_zoom: float)

@export var settings: PlayerCameraSettings = preload("res://resources/player/player_camera_settings.tres")

@onready var spring_arm: SpringArm3D = $SpringArm3D
@onready var camera: Camera3D = $SpringArm3D/Camera3D

var yaw_rad: float = 0.0
var pitch_rad: float = -0.22
var target_yaw_rad: float = 0.0
var target_pitch_rad: float = -0.22
var desired_zoom: float = 3.6
var _is_first_person: bool = false


func _ready() -> void:
	if settings == null:
		settings = PlayerCameraSettings.new()
	desired_zoom = clampf(settings.default_spring_length, settings.min_zoom, settings.max_zoom)
	position.y = settings.camera_height
	spring_arm.spring_length = desired_zoom
	# Exclude parent CharacterBody3D so player capsule never clips the spring arm
	var parent_body := get_parent()
	if parent_body is CollisionObject3D:
		spring_arm.add_excluded_object((parent_body as CollisionObject3D).get_rid())
	if has_node("/root/SettingsManager"):
		SettingsManager.camera_mode_changed.connect(_on_camera_mode_changed)
		_on_camera_mode_changed(SettingsManager.camera_mode)
		apply_user_preferences()


func apply_user_preferences() -> void:
	if not has_node("/root/SettingsManager"):
		return
	settings.mouse_sensitivity = SettingsManager.camera_sensitivity
	settings.touch_sensitivity = SettingsManager.camera_sensitivity * 1.8
	settings.invert_y = SettingsManager.camera_invert_y
	settings.smoothing_speed = SettingsManager.camera_smoothing


func _process(delta: float) -> void:
	var smooth := maxf(1.0, settings.smoothing_speed)
	var t := clampf(smooth * delta, 0.0, 1.0)
	yaw_rad = lerpf(yaw_rad, target_yaw_rad, t)
	pitch_rad = lerpf(pitch_rad, target_pitch_rad, t)
	rotation = Vector3(pitch_rad, yaw_rad, 0.0)

	var target_len := 0.0 if _is_first_person else desired_zoom
	spring_arm.spring_length = lerpf(spring_arm.spring_length, target_len, clampf(settings.indoor_restore_speed * delta, 0.0, 1.0))


func apply_look_delta(delta_xy: Vector2, is_touch: bool = false) -> void:
	var sens := settings.touch_sensitivity if is_touch else settings.mouse_sensitivity
	var y_sign := 1.0 if settings.invert_y else -1.0
	target_yaw_rad -= delta_xy.x * sens
	target_pitch_rad = clampf(
		target_pitch_rad + delta_xy.y * sens * y_sign,
		deg_to_rad(settings.pitch_min_deg),
		deg_to_rad(settings.pitch_max_deg)
	)


func adjust_zoom(delta_steps: float) -> void:
	if _is_first_person:
		return
	desired_zoom = clampf(desired_zoom + delta_steps * settings.zoom_step, settings.min_zoom, settings.max_zoom)
	zoom_changed.emit(desired_zoom)


func set_zoom(length: float) -> void:
	desired_zoom = clampf(length, settings.min_zoom, settings.max_zoom)
	if not _is_first_person and spring_arm != null:
		spring_arm.spring_length = desired_zoom
	zoom_changed.emit(desired_zoom)


func set_orientation(new_yaw: float, new_pitch: float = -0.22) -> void:
	yaw_rad = new_yaw
	target_yaw_rad = new_yaw
	var clamped_p := clampf(new_pitch, deg_to_rad(settings.pitch_min_deg), deg_to_rad(settings.pitch_max_deg))
	pitch_rad = clamped_p
	target_pitch_rad = clamped_p
	rotation = Vector3(pitch_rad, yaw_rad, 0.0)


func get_forward_xz() -> Vector3:
	var fwd := -global_transform.basis.z
	fwd.y = 0.0
	return fwd.normalized() if fwd.length_squared() > 0.0001 else Vector3.FORWARD


func get_right_xz() -> Vector3:
	var rt := global_transform.basis.x
	rt.y = 0.0
	return rt.normalized() if rt.length_squared() > 0.0001 else Vector3.RIGHT


func _on_camera_mode_changed(mode: SettingsManager.CameraMode) -> void:
	_is_first_person = (mode == SettingsManager.CameraMode.FIRST_PERSON)
	position.y = 1.62 if _is_first_person else settings.camera_height

