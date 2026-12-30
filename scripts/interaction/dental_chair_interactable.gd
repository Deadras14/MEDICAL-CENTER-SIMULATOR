class_name DentalChairInteractable
extends EquipmentInteractable
## Interactive dental patient chair supporting player reclined seating and encounter reservation inspection.

signal dental_chair_service_requested(room_id: String)

@export var room_id: String = "dental_room_01"
@export var chair_id: String = "DENTAL-CHAIR-01"
@export var chair_light_enabled: bool = true

var reserved_by_encounter_id: String = ""


func is_reserved() -> bool:
	return not reserved_by_encounter_id.is_empty()


func get_panel_data() -> Dictionary:
	var d := super.get_panel_data()
	d["availability"] = ("Reserved (%s)" % reserved_by_encounter_id) if is_reserved() else "Available — Ready for Dental Visit"
	d["action_label"] = "Open Dental Service" if is_reserved() else "Sit on Dental Chair"
	return d


func execute_secondary_action(actor: Node) -> void:
	if is_reserved():
		dental_chair_service_requested.emit(room_id)
		return
	super.execute_secondary_action(actor)
