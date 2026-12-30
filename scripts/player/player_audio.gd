class_name PlayerAudio
extends Node3D
## Player audio event hooks (footsteps, door, interaction, sit/stand).
## Uses verified Kenney CC0 UI OGGs where available; documents missing footstep/door SFX cleanly.

const STEP_INTERVAL_WALK: float = 0.46
const STEP_INTERVAL_FAST: float = 0.34

var _step_timer: float = 0.0
var last_surface_type: String = "clean_concrete"


func update_footsteps(delta: float, is_moving: bool, is_on_floor: bool, is_fast_walk: bool, surface: String = "clean_concrete") -> void:
	last_surface_type = surface
	if not is_moving or not is_on_floor:
		_step_timer = 0.0
		return
	_step_timer += delta
	var interval := STEP_INTERVAL_FAST if is_fast_walk else STEP_INTERVAL_WALK
	if _step_timer >= interval:
		_step_timer = 0.0
		play_footstep(surface)


func play_footstep(_surface: String = "clean_concrete") -> void:
	# Dedicated footstep OGGs are logged in MISSING_ASSETS.md; hook is ready when added.
	var path := "res://assets/audio/footsteps/step_%s.ogg" % _surface
	if ResourceLoader.exists(path) and has_node("/root/AudioManager"):
		AudioManager.play_sfx(path)


func play_door_open() -> void:
	if has_node("/root/AudioManager"):
		if ResourceLoader.exists("res://assets/audio/doors/door_open.ogg"):
			AudioManager.play_sfx("res://assets/audio/doors/door_open.ogg")
		else:
			AudioManager.play_ui_sound("res://assets/audio/interface/open_001.ogg")


func play_door_close() -> void:
	if has_node("/root/AudioManager"):
		if ResourceLoader.exists("res://assets/audio/doors/door_close.ogg"):
			AudioManager.play_sfx("res://assets/audio/doors/door_close.ogg")
		else:
			AudioManager.play_ui_sound("res://assets/audio/interface/close_001.ogg")


func play_interaction_confirm() -> void:
	if has_node("/root/AudioManager"):
		AudioManager.play_ui_confirm()


func play_sit_stand() -> void:
	if has_node("/root/AudioManager"):
		AudioManager.play_ui_click()

