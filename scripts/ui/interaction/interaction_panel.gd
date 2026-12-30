class_name InteractionPanelUI
extends Control
## Reusable medical-styled modal information panel for Reception Desk, Equipment, Cabinets, and Stations.

signal panel_opened()
signal panel_closed()
signal secondary_action_triggered(source: Object)

@onready var card: PanelContainer = $Center/Card
@onready var title_label: Label = $Center/Card/VBox/TitleLabel
@onready var category_label: Label = $Center/Card/VBox/CategoryLabel
@onready var availability_label: Label = $Center/Card/VBox/AvailabilityLabel
@onready var desc_label: RichTextLabel = $Center/Card/VBox/DescriptionLabel
@onready var action_btn: Button = $Center/Card/VBox/ButtonRow/ActionBtn
@onready var close_btn: Button = $Center/Card/VBox/ButtonRow/CloseBtn

var _active_source: Object = null
var is_open: bool = false


func _ready() -> void:
	visible = false
	close_btn.pressed.connect(close_panel)
	action_btn.pressed.connect(_on_action_pressed)


func _unhandled_input(event: InputEvent) -> void:
	if not is_open:
		return
	if event.is_action_pressed("ui_cancel"):
		close_panel()
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	# Handle Android hardware/system back button gracefully
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_open:
		close_panel()


func open_panel(data: Dictionary) -> void:
	if is_open:
		return
	_active_source = data.get("source", null)
	title_label.text = str(data.get("name", "Object Information"))
	category_label.text = "Category: " + str(data.get("category", "Facility"))
	availability_label.text = "Status: " + str(data.get("availability", "Available"))
	desc_label.text = str(data.get("description", ""))

	var act_label := str(data.get("action_label", ""))
	action_btn.visible = not act_label.is_empty()
	if action_btn.visible:
		action_btn.text = act_label

	visible = true
	is_open = true
	if has_node("/root/AudioManager"):
		AudioManager.play_ui_confirm()
	panel_opened.emit()


func close_panel() -> void:
	if not is_open:
		return
	visible = false
	is_open = false
	_active_source = null
	if has_node("/root/AudioManager"):
		AudioManager.play_ui_back()
	panel_closed.emit()


func _on_action_pressed() -> void:
	var src := _active_source
	close_panel()
	if src != null:
		secondary_action_triggered.emit(src)

