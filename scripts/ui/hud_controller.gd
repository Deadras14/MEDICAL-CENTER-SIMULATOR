extends CanvasLayer
## Phase 1 HUD integrating Facility Status, Mobile Controls, Interaction Prompt, Reusable Info Panel,
## and Accessible Controls/Camera Settings Modal.

signal save_requested()

@onready var facility_label: Label = $TopBar/HBox/FacilityLabel
@onready var stage_label: Label = $TopBar/HBox/StageLabel
@onready var budget_label: Label = $TopBar/HBox/BudgetLabel
@onready var toast_panel: PanelContainer = $ToastPanel
@onready var toast_label: Label = $ToastPanel/ToastLabel
@onready var mobile_controls: MobileControls = $MobileControls
@onready var interaction_prompt: InteractionPromptUI = $InteractionPrompt
@onready var interaction_panel: InteractionPanelUI = $InteractionPanel
@onready var controls_modal: PanelContainer = $ControlsModal

@onready var sens_slider: HSlider = $ControlsModal/VBox/SensSlider
@onready var smooth_slider: HSlider = $ControlsModal/VBox/SmoothSlider
@onready var joy_slider: HSlider = $ControlsModal/VBox/JoySlider
@onready var invert_check: CheckButton = $ControlsModal/VBox/InvertCheck
@onready var left_hand_check: CheckButton = $ControlsModal/VBox/LeftHandCheck
@onready var mobile_vis_check: CheckButton = $ControlsModal/VBox/MobileVisCheck

var _toast_timer: float = 0.0


func _ready() -> void:
	_refresh_status()
	GameManager.budget_changed.connect(func(_b: int) -> void: _refresh_status())
	GameManager.facility_stage_changed.connect(func(_s: GameManager.FacilityStage) -> void: _refresh_status())
	if has_node("/root/TimeManager"):
		TimeManager.minute_changed.connect(func(_d: int, _m: int) -> void: _refresh_status())
		TimeManager.day_changed.connect(func(_d: int) -> void: _refresh_status())

	($TopBar/HBox/CameraBtn as Button).pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		var next_mode := (
			SettingsManager.CameraMode.FIRST_PERSON
			if SettingsManager.camera_mode == SettingsManager.CameraMode.THIRD_PERSON
			else SettingsManager.CameraMode.THIRD_PERSON
		)
		SettingsManager.set_camera_mode(next_mode)
		show_toast("Camera: " + ("First-Person" if next_mode == SettingsManager.CameraMode.FIRST_PERSON else "Third-Person"))
	)
	($TopBar/HBox/SaveBtn as Button).pressed.connect(func() -> void:
		AudioManager.play_ui_confirm()
		save_requested.emit()
	)
	($TopBar/HBox/MenuBtn as Button).pressed.connect(func() -> void:
		AudioManager.play_ui_back()
		SceneManager.go_to_main_menu()
	)

	mobile_controls.settings_pressed.connect(open_controls_modal)
	mobile_controls.pause_pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		open_controls_modal()
	)
	($ControlsModal/VBox/CloseBtn as Button).pressed.connect(_save_and_close_controls)
	_sync_controls_modal()


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			toast_panel.visible = false


func _refresh_status() -> void:
	facility_label.text = GameManager.facility_name
	if has_node("/root/TimeManager"):
		stage_label.text = "Stage %d  •  %s  •  %s" % [int(GameManager.current_stage), TimeManager.get_date_string(), TimeManager.get_time_string()]
	else:
		stage_label.text = "Stage %d: %s | Day %d" % [int(GameManager.current_stage), GameManager.get_stage_display_name(), GameManager.current_day]
	budget_label.text = "₱ %d" % GameManager.current_budget_php


func set_interaction_prompt(text: String, _target: Interactable = null) -> void:
	interaction_prompt.set_prompt(text)
	var mobile_label := text.replace("[ E ] ", "").replace("[ INTERACT ] ", "")
	mobile_controls.set_interaction_target(mobile_label)


func open_interaction_panel(data: Dictionary) -> void:
	interaction_panel.open_panel(data)


func show_toast(message: String, duration: float = 3.0) -> void:
	toast_label.text = message
	toast_panel.visible = true
	_toast_timer = duration


func open_controls_modal() -> void:
	_sync_controls_modal()
	controls_modal.visible = true


func _sync_controls_modal() -> void:
	sens_slider.value = SettingsManager.camera_sensitivity
	smooth_slider.value = SettingsManager.camera_smoothing
	joy_slider.value = SettingsManager.joystick_size
	invert_check.button_pressed = SettingsManager.camera_invert_y
	left_hand_check.button_pressed = SettingsManager.left_handed_layout
	mobile_vis_check.button_pressed = SettingsManager.show_mobile_controls


func _save_and_close_controls() -> void:
	AudioManager.play_ui_confirm()
	SettingsManager.camera_sensitivity = sens_slider.value
	SettingsManager.camera_smoothing = smooth_slider.value
	SettingsManager.joystick_size = joy_slider.value
	SettingsManager.camera_invert_y = invert_check.button_pressed
	SettingsManager.left_handed_layout = left_hand_check.button_pressed
	SettingsManager.show_mobile_controls = mobile_vis_check.button_pressed
	SettingsManager.save_settings()
	controls_modal.visible = false
	show_toast("Control preferences saved.")
