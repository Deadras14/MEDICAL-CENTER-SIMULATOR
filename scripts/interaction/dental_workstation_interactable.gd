class_name DentalWorkstationInteractable
extends Interactable
## Interactive dental workstation opening the Dental Department Dashboard or active Dental Service Screen.

signal dental_dashboard_requested(initial_tab: int)

@export var room_id: String = "dental_room_01"
@export var default_tab: int = 0


func _ready() -> void:
	super._ready()
	category = InteractableCategory.COMPUTER
	display_name = "Dental Workstation"
	action_prompt = "Open"
	opens_info_panel = false


func interact(actor: Node) -> String:
	if not can_interact(actor):
		return ""
	on_interaction_started(actor)
	if has_node("/root/AudioManager"):
		AudioManager.play_ui_confirm()
	dental_dashboard_requested.emit(default_tab)
	on_interaction_finished(actor)
	return "Opened Dental Department Dashboard."
