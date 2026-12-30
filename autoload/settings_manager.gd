extends Node
## Manages offline persistent settings: audio, graphics quality (LOW/MEDIUM/HIGH), camera, mobile controls, and accessibility.

signal settings_changed()
signal quality_changed(preset: QualityPreset)
signal camera_mode_changed(mode: CameraMode)
signal language_changed(locale_code: String)

enum QualityPreset {
	LOW = 0,
	MEDIUM = 1,
	HIGH = 2,
}

enum CameraMode {
	FIRST_PERSON = 0,
	THIRD_PERSON = 1,
}

const CONFIG_PATH: String = "user://settings.cfg"

var master_volume: float = 0.85
var music_volume: float = 0.65
var sfx_volume: float = 0.85
var ui_volume: float = 0.80
var quality_preset: QualityPreset = QualityPreset.HIGH
var camera_mode: CameraMode = CameraMode.THIRD_PERSON
var language: String = "en"
var vsync_enabled: bool = true

# Phase 1 Camera & Control Accessibility Settings
var camera_sensitivity: float = 0.0035
var camera_invert_y: bool = false
var camera_smoothing: float = 12.0
var camera_zoom_default: float = 3.6
var movement_sensitivity: float = 1.0
var joystick_size: float = 1.0
var left_handed_layout: bool = false
var ui_scale: float = 1.0
var show_mobile_controls: bool = true


func _ready() -> void:
	var is_mobile := OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios")
	quality_preset = QualityPreset.MEDIUM if is_mobile else QualityPreset.HIGH
	show_mobile_controls = is_mobile or true
	load_settings()
	apply_all()


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(CONFIG_PATH) != OK:
		return
	master_volume = clampf(float(cfg.get_value("audio", "master_volume", 0.85)), 0.0, 1.0)
	music_volume = clampf(float(cfg.get_value("audio", "music_volume", 0.65)), 0.0, 1.0)
	sfx_volume = clampf(float(cfg.get_value("audio", "sfx_volume", 0.85)), 0.0, 1.0)
	ui_volume = clampf(float(cfg.get_value("audio", "ui_volume", 0.80)), 0.0, 1.0)
	quality_preset = clampi(int(cfg.get_value("graphics", "quality_preset", QualityPreset.MEDIUM)), 0, 2) as QualityPreset
	vsync_enabled = bool(cfg.get_value("graphics", "vsync_enabled", true))
	camera_mode = clampi(int(cfg.get_value("gameplay", "camera_mode", CameraMode.THIRD_PERSON)), 0, 1) as CameraMode
	language = str(cfg.get_value("gameplay", "language", "en"))

	camera_sensitivity = clampf(float(cfg.get_value("controls", "camera_sensitivity", 0.0035)), 0.001, 0.012)
	camera_invert_y = bool(cfg.get_value("controls", "camera_invert_y", false))
	camera_smoothing = clampf(float(cfg.get_value("controls", "camera_smoothing", 12.0)), 3.0, 25.0)
	camera_zoom_default = clampf(float(cfg.get_value("controls", "camera_zoom_default", 3.6)), 1.5, 5.0)
	movement_sensitivity = clampf(float(cfg.get_value("controls", "movement_sensitivity", 1.0)), 0.5, 1.5)
	joystick_size = clampf(float(cfg.get_value("controls", "joystick_size", 1.0)), 0.75, 1.4)
	left_handed_layout = bool(cfg.get_value("controls", "left_handed_layout", false))
	ui_scale = clampf(float(cfg.get_value("controls", "ui_scale", 1.0)), 0.85, 1.25)
	show_mobile_controls = bool(cfg.get_value("controls", "show_mobile_controls", true))


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "master_volume", master_volume)
	cfg.set_value("audio", "music_volume", music_volume)
	cfg.set_value("audio", "sfx_volume", sfx_volume)
	cfg.set_value("audio", "ui_volume", ui_volume)
	cfg.set_value("graphics", "quality_preset", int(quality_preset))
	cfg.set_value("graphics", "vsync_enabled", vsync_enabled)
	cfg.set_value("gameplay", "camera_mode", int(camera_mode))
	cfg.set_value("gameplay", "language", language)

	cfg.set_value("controls", "camera_sensitivity", camera_sensitivity)
	cfg.set_value("controls", "camera_invert_y", camera_invert_y)
	cfg.set_value("controls", "camera_smoothing", camera_smoothing)
	cfg.set_value("controls", "camera_zoom_default", camera_zoom_default)
	cfg.set_value("controls", "movement_sensitivity", movement_sensitivity)
	cfg.set_value("controls", "joystick_size", joystick_size)
	cfg.set_value("controls", "left_handed_layout", left_handed_layout)
	cfg.set_value("controls", "ui_scale", ui_scale)
	cfg.set_value("controls", "show_mobile_controls", show_mobile_controls)
	cfg.save(CONFIG_PATH)
	settings_changed.emit()


func apply_all() -> void:
	apply_graphics_quality(quality_preset)
	TranslationServer.set_locale(language)
	if has_node("/root/AudioManager"):
		get_node("/root/AudioManager").apply_settings()


func apply_graphics_quality(preset: QualityPreset) -> void:
	quality_preset = preset
	var vp := get_viewport()
	if vp != null:
		match preset:
			QualityPreset.LOW:
				vp.scaling_3d_scale = 0.75
				vp.msaa_3d = Viewport.MSAA_DISABLED
				vp.positional_shadow_atlas_size = 1024
			QualityPreset.MEDIUM:
				vp.scaling_3d_scale = 0.90
				vp.msaa_3d = Viewport.MSAA_2X
				vp.positional_shadow_atlas_size = 2048
			QualityPreset.HIGH:
				vp.scaling_3d_scale = 1.0
				vp.msaa_3d = Viewport.MSAA_4X
				vp.positional_shadow_atlas_size = 4096
	quality_changed.emit(preset)


func set_camera_mode(mode: CameraMode) -> void:
	camera_mode = mode
	camera_mode_changed.emit(mode)
	save_settings()


func set_language(locale_code: String) -> void:
	language = locale_code
	TranslationServer.set_locale(locale_code)
	language_changed.emit(locale_code)
	save_settings()
