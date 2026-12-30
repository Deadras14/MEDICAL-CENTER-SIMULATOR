extends Node
## Manages Master, Music, SFX, and Interface audio channels using offline local audio assets.

const UI_CLICK_PATH: String = "res://assets/audio/interface/click_001.ogg"
const UI_BACK_PATH: String = "res://assets/audio/interface/back_001.ogg"
const UI_CONFIRM_PATH: String = "res://assets/audio/interface/confirmation_001.ogg"
const UI_HOVER_PATH: String = "res://assets/audio/interface/tick_001.ogg"

var _ui_player: AudioStreamPlayer
var _sfx_player: AudioStreamPlayer
var _ambience_player: AudioStreamPlayer
var _music_player: AudioStreamPlayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ui_player = AudioStreamPlayer.new()
	_ui_player.name = "UIAudioPlayer"
	add_child(_ui_player)

	_sfx_player = AudioStreamPlayer.new()
	_sfx_player.name = "SFXAudioPlayer"
	add_child(_sfx_player)

	_ambience_player = AudioStreamPlayer.new()
	_ambience_player.name = "AmbienceAudioPlayer"
	add_child(_ambience_player)

	_music_player = AudioStreamPlayer.new()
	_music_player.name = "MusicAudioPlayer"
	add_child(_music_player)

	apply_settings()


func apply_settings() -> void:
	if _ui_player == null:
		return
	var master_idx := AudioServer.get_bus_index("Master")
	if master_idx >= 0:
		AudioServer.set_bus_volume_db(master_idx, linear_to_db(maxf(0.0001, SettingsManager.master_volume)))
	_ui_player.volume_db = linear_to_db(maxf(0.0001, SettingsManager.ui_volume))
	_sfx_player.volume_db = linear_to_db(maxf(0.0001, SettingsManager.sfx_volume))
	_music_player.volume_db = linear_to_db(maxf(0.0001, SettingsManager.music_volume))
	_ambience_player.volume_db = linear_to_db(maxf(0.0001, SettingsManager.sfx_volume * 0.6))


func play_ui_sound(path: String) -> void:
	if not ResourceLoader.exists(path):
		return
	var stream := load(path) as AudioStream
	if stream != null:
		_ui_player.stream = stream
		_ui_player.play()


func play_ui_click() -> void:
	play_ui_sound(UI_CLICK_PATH)


func play_ui_back() -> void:
	play_ui_sound(UI_BACK_PATH)


func play_ui_confirm() -> void:
	play_ui_sound(UI_CONFIRM_PATH)


func play_sfx(path: String) -> void:
	if not ResourceLoader.exists(path):
		return
	var stream := load(path) as AudioStream
	if stream != null:
		_sfx_player.stream = stream
		_sfx_player.play()


func play_ambience(path: String) -> void:
	if not ResourceLoader.exists(path):
		return
	var stream := load(path) as AudioStream
	if stream != null:
		_ambience_player.stream = stream
		_ambience_player.play()


func stop_ambience() -> void:
	_ambience_player.stop()
