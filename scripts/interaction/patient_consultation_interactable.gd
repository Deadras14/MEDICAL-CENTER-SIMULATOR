class_name PatientConsultationInteractable
extends Interactable
## Interaction trigger for starting or continuing an assigned consultation encounter with a seated patient.

signal consultation_requested(room_id: String)

@export var room_id: String = "consultation_room_01"


func _ready() -> void:
	super._ready()
	category = InteractableCategory.INFO_SIGN
	display_name = "Consultation"
	action_prompt = "Start"
	opens_info_panel = false


func interact(actor: Node) -> String:
	if not can_interact(actor):
		return ""
	on_interaction_started(actor)
	consultation_requested.emit(room_id)
	on_interaction_finished(actor)
	return "Opened consultation interface for %s" % room_id
