class_name PharmacyShelfInteractable
extends Interactable
## Interactive pharmacy shelf displaying assigned storage location capacity and opening inventory view.

signal shelf_inspected(location_id: String)

@export var location_id: String = "PHARMACY-SHELF-01"


func _ready() -> void:
	super._ready()
	category = InteractableCategory.STORAGE_CABINET
	action_prompt = "Inspect"
	opens_info_panel = false


func interact(actor: Node) -> String:
	if not can_interact(actor):
		return ""
	on_interaction_started(actor)
	_trigger_action_vfx_and_anim(actor)
	shelf_inspected.emit(location_id)
	on_interaction_finished(actor)
	return "Inspecting shelf location %s." % location_id
