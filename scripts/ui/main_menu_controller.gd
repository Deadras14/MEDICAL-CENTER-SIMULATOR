extends Control
## Main Menu controller for Medical Center Simulator with New Game, Continue, Settings, QA tools, and smooth transitions.

@onready var main_card: PanelContainer = $CenterWrap/MainCard
@onready var continue_btn: Button = $CenterWrap/MainCard/VBox/ContinueBtn
@onready var new_game_btn: Button = $CenterWrap/MainCard/VBox/NewGameBtn
@onready var settings_btn: Button = $CenterWrap/MainCard/VBox/SettingsBtn
@onready var gallery_btn: Button = $CenterWrap/MainCard/VBox/DevRow/GalleryBtn
@onready var anim_lab_btn: Button = $CenterWrap/MainCard/VBox/DevRow/AnimLabBtn
@onready var exit_btn: Button = $CenterWrap/MainCard/VBox/ExitBtn

@onready var modal_dimmer: ColorRect = $ModalDimmer
@onready var new_game_modal: PanelContainer = $NewGameModal
@onready var facility_name_input: LineEdit = $NewGameModal/VBox/FacilityNameInput
@onready var settings_modal: PanelContainer = $SettingsModal
@onready var quality_option: OptionButton = $SettingsModal/VBox/QualityOption
@onready var camera_option: OptionButton = $SettingsModal/VBox/CameraOption
@onready var lang_option: OptionButton = $SettingsModal/VBox/LanguageOption
@onready var master_slider: HSlider = $SettingsModal/VBox/MasterSlider


func _ready() -> void:
	GameManager.set_game_state(GameManager.GameState.MAIN_MENU)
	var has_save := SaveManager.has_any_save()
	continue_btn.disabled = not has_save
	if not has_save:
		continue_btn.text = "Continue Facility (No Save Yet)"

	continue_btn.pressed.connect(_on_continue)
	new_game_btn.pressed.connect(_on_open_new_game)
	settings_btn.pressed.connect(_on_open_settings)
	gallery_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		SceneManager.go_to_asset_gallery()
	)
	anim_lab_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		SceneManager.go_to_animation_lab()
	)
	exit_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_back()
		get_tree().quit()
	)

	($NewGameModal/VBox/Actions/StartBtn as Button).pressed.connect(_on_start_new_game)
	($NewGameModal/VBox/Actions/CancelBtn as Button).pressed.connect(func() -> void:
		AudioManager.play_ui_back()
		_close_modals()
	)
	($SettingsModal/VBox/CloseBtn as Button).pressed.connect(_on_save_and_close_settings)

	_populate_settings_ui()

	# Smooth entrance fade for the menu card
	if DisplayServer.get_name() != "headless":
		main_card.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_property(main_card, "modulate:a", 1.0, 0.32).set_trans(Tween.TRANS_SINE)


func _close_modals() -> void:
	new_game_modal.visible = false
	settings_modal.visible = false
	if modal_dimmer:
		modal_dimmer.visible = false


func _populate_settings_ui() -> void:
	quality_option.clear()
	quality_option.add_item("LOW (Mobile Battery Saver)", 0)
	quality_option.add_item("MEDIUM (Balanced Mobile)", 1)
	quality_option.add_item("HIGH (Flagship / Desktop)", 2)
	quality_option.selected = int(SettingsManager.quality_preset)

	camera_option.clear()
	camera_option.add_item("First-Person", 0)
	camera_option.add_item("Third-Person", 1)
	camera_option.selected = int(SettingsManager.camera_mode)

	lang_option.clear()
	lang_option.add_item("English (en)", 0)
	lang_option.add_item("Filipino (fil)", 1)
	lang_option.selected = 1 if SettingsManager.language == "fil" else 0

	master_slider.value = SettingsManager.master_volume


func _on_continue() -> void:
	AudioManager.play_ui_confirm()
	var data := SaveManager.load_game(SaveManager.DEFAULT_SLOT)
	if not data.is_empty():
		SceneManager.go_to_rhu()


func _on_open_new_game() -> void:
	AudioManager.play_ui_click()
	facility_name_input.text = "Barangay San Isidro Rural Health Unit"
	if modal_dimmer:
		modal_dimmer.visible = true
	new_game_modal.visible = true
	settings_modal.visible = false


func _on_start_new_game() -> void:
	AudioManager.play_ui_confirm()
	_close_modals()
	GameManager.start_new_game(facility_name_input.text)
	SaveManager.save_game(SaveManager.DEFAULT_SLOT)
	SceneManager.go_to_rhu()


func _on_open_settings() -> void:
	AudioManager.play_ui_click()
	_populate_settings_ui()
	if modal_dimmer:
		modal_dimmer.visible = true
	settings_modal.visible = true
	new_game_modal.visible = false


func _on_save_and_close_settings() -> void:
	AudioManager.play_ui_confirm()
	SettingsManager.master_volume = master_slider.value
	SettingsManager.apply_graphics_quality(quality_option.selected as SettingsManager.QualityPreset)
	SettingsManager.set_camera_mode(camera_option.selected as SettingsManager.CameraMode)
	SettingsManager.set_language("fil" if lang_option.selected == 1 else "en")
	SettingsManager.save_settings()
	AudioManager.apply_settings()
	_close_modals()
