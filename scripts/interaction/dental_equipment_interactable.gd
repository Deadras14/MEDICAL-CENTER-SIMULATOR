class_name DentalEquipmentInteractable
extends EquipmentInteractable
## Interactive dental storage cabinet, instrument tray, and inspect-only dental X-ray prop.

signal dental_storage_inspected(location_id: String)

@export var storage_location_id: String = ""
@export var inspect_only: bool = false


func get_panel_data() -> Dictionary:
	var data := super.get_panel_data()
	if inspect_only:
		data["action_label"] = ""
		data["description"] = "%s (Inspect-Only Prop).\n\n[b]Department:[/b] %s\n[color=gray]Reserved for future advanced imaging workflows. No clinical imaging procedure is active in Stage 1.[/color]" % [display_name, equipment_department]
	elif not storage_location_id.is_empty():
		data["action_label"] = "Open Dental Supplies"
	return data


func execute_secondary_action(actor: Node) -> void:
	if inspect_only:
		return
	if not storage_location_id.is_empty():
		_trigger_action_vfx_and_anim(actor)
		dental_storage_inspected.emit(storage_location_id)
		return
	super.execute_secondary_action(actor)
