class_name PharmacyPickupInteractable
extends Interactable
## Interactive patient pickup counter for completing simulated pharmacy service order handovers.

signal pickup_counter_opened()


func _ready() -> void:
	super._ready()
	category = InteractableCategory.PHARMACY_COUNTER
	display_name = "Patient Pickup Counter"
	action_prompt = "Handover Orders at"
	opens_info_panel = false


func interact(actor: Node) -> String:
	if not can_interact(actor):
		return ""
	on_interaction_started(actor)
	if has_node("/root/AudioManager"):
		AudioManager.play_ui_confirm()
	pickup_counter_opened.emit()
	on_interaction_finished(actor)
	return "Opened Patient Pickup & Handover."
