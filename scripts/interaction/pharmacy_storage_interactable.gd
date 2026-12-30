class_name PharmacyStorageInteractable
extends Interactable
## Interactive storage drawer, cabinet, fridge, or receiving counter opening location/receiving UI.

signal storage_opened(location_id: String, is_receiving: bool)

@export var location_id: String = "PHARMACY-DRAWER-01"
@export var is_receiving_counter: bool = false


func _ready() -> void:
	super._ready()
	category = InteractableCategory.STORAGE_CABINET
	action_prompt = "Receive Deliveries at" if is_receiving_counter else "Inspect"
	opens_info_panel = false


func interact(actor: Node) -> String:
	if not can_interact(actor):
		return ""
	on_interaction_started(actor)
	_trigger_action_vfx_and_anim(actor)
	storage_opened.emit(location_id, is_receiving_counter)
	on_interaction_finished(actor)
	return "Opened %s." % display_name
