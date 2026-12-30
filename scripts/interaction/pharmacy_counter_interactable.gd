class_name PharmacyCounterInteractable
extends Interactable
## Interactive RHU Pharmacy Dispensing Counter that opens the Pharmacy Management Dashboard.

signal pharmacy_dashboard_requested(initial_tab: int)

@export var default_tab: int = 0


func _ready() -> void:
	super._ready()
	category = InteractableCategory.PHARMACY_COUNTER
	display_name = "Pharmacy Dispensing Counter"
	action_prompt = "Open"
	opens_info_panel = false


func interact(actor: Node) -> String:
	if not can_interact(actor):
		return ""
	on_interaction_started(actor)
	if has_node("/root/AudioManager"):
		AudioManager.play_ui_confirm()
	pharmacy_dashboard_requested.emit(default_tab)
	on_interaction_finished(actor)
	return "Opened Pharmacy Management."
