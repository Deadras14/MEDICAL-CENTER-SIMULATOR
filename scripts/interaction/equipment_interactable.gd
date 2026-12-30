class_name EquipmentInteractable
extends Interactable
## Interactive medical equipment, beds, dental chair, and storage cabinets with reusable info panels.

@export var equipment_department: String = "General Clinic"
@export var supports_seat_action: bool = false
@export var seat_offset: Vector3 = Vector3(0.0, 0.55, 0.0)
@export var stand_offset: Vector3 = Vector3(0.0, 0.05, 1.0)
@export var unlock_stage_label: String = "Stage 1 — Small Rural Health Unit"


func get_panel_data() -> Dictionary:
	var desc := interaction_description
	if desc.is_empty():
		desc = "%s assigned to %s.\n\n[b]Facility Tier:[/b] %s\n[color=gray]Clinical procedure workflows are simplified entertainment interactions scheduled for future phases.[/color]" % [
			display_name, equipment_department, unlock_stage_label
		]
	return {
		"id": interaction_id,
		"name": display_name,
		"category": "%s (%s)" % [get_category_label(), equipment_department],
		"availability": availability_text,
		"description": desc,
		"action_label": "Sit / Try Station" if supports_seat_action else "",
		"source": self,
	}


func execute_secondary_action(actor: Node) -> void:
	if supports_seat_action and actor != null and actor.has_method("enter_seat"):
		var seat_xform := Transform3D(global_transform.basis, global_transform * seat_offset)
		var stand_pos := global_transform * stand_offset
		actor.call("enter_seat", seat_xform, stand_pos, self)

