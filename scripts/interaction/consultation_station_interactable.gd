class_name ConsultationStationInteractable
extends Interactable
## Room workstation interactable opening the Consultation or Treatment screen for its assigned room.

signal station_opened(room_id: String, is_treatment: bool)

@export var room_id: String = "consultation_room_01"
@export var is_treatment_station: bool = false


func _ready() -> void:
	super._ready()
	category = InteractableCategory.COMPUTER
	display_name = "Treatment Station" if is_treatment_station else "Consultation Station"
	action_prompt = "Open"
	opens_info_panel = false


func interact(actor: Node) -> String:
	if not can_interact(actor):
		return ""
	on_interaction_started(actor)
	station_opened.emit(room_id, is_treatment_station)
	on_interaction_finished(actor)
	return "Opened %s" % display_name
