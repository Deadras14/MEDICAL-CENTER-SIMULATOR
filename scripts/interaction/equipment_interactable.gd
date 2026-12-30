class_name EquipmentInteractable
extends Interactable
## Interactive medical equipment, beds, dental chair, and storage cabinets with real sit/lay/operate actions.

@export var equipment_department: String = "General Clinic"
@export var supports_seat_action: bool = false
@export var supports_reclined_seat: bool = false
@export var supports_lay_action: bool = false
@export var seat_offset: Vector3 = Vector3(0.0, 0.55, 0.0)
@export var seat_yaw_offset_deg: float = 0.0
@export var stand_offset: Vector3 = Vector3(0.0, 0.05, 1.0)
@export var unlock_stage_label: String = "Stage 1 — Small Rural Health Unit"


func _is_bed_station() -> bool:
	return supports_lay_action or category == InteractableCategory.BED


func get_panel_data() -> Dictionary:
	var desc := interaction_description
	if desc.is_empty():
		desc = "%s assigned to %s.\n\n[b]Facility Tier:[/b] %s\n[b]Station Status:[/b] %s" % [
			display_name,
			equipment_department,
			unlock_stage_label,
			"Active / Checked (%dx)" % use_count if use_count > 0 else "Standby — Ready to Operate",
		]
	var act_label := "Operate %s" % display_name
	if _is_bed_station():
		act_label = "Lay on %s" % display_name
	elif supports_seat_action:
		act_label = "Sit on %s" % display_name
	return {
		"id": interaction_id,
		"name": display_name,
		"category": "%s (%s)" % [get_category_label(), equipment_department],
		"availability": "%s (Used %dx)" % [availability_text, use_count] if use_count > 0 else availability_text,
		"description": desc,
		"action_label": act_label,
		"source": self,
	}


func execute_secondary_action(actor: Node) -> void:
	use_count += 1
	var station_basis := global_transform.basis.rotated(Vector3.UP, deg_to_rad(seat_yaw_offset_deg))
	if _is_bed_station() and actor != null and actor.has_method("enter_bed"):
		var bed_xform := Transform3D(station_basis, global_transform * seat_offset)
		var stand_pos := global_transform * stand_offset
		actor.call("enter_bed", bed_xform, stand_pos, self)
		return
	if supports_seat_action and actor != null and actor.has_method("enter_seat"):
		var seat_xform := Transform3D(station_basis, global_transform * seat_offset)
		var stand_pos := global_transform * stand_offset
		actor.call("enter_seat", seat_xform, stand_pos, self, supports_reclined_seat)
		return
	_trigger_action_vfx_and_anim(actor)
	if has_node("/root/AudioManager"):
		AudioManager.play_ui_confirm()
	if actor != null and actor.has_signal("interaction_feedback"):
		actor.emit_signal("interaction_feedback", "Operated %s (%s) — equipment calibrated and ready." % [display_name, equipment_department])
