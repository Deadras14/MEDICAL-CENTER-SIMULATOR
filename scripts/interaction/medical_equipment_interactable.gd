class_name MedicalEquipmentInteractable
extends EquipmentInteractable
## Phase 4 medical equipment interactable with reservation and availability states.

enum EquipmentState {
	AVAILABLE,
	RESERVED,
	IN_USE,
	NEEDS_MAINTENANCE,
	UNAVAILABLE,
}

@export var equipment_id: String = ""
@export var assigned_room_id: String = "consultation_room_01"
@export var equipment_state: EquipmentState = EquipmentState.AVAILABLE


func get_state_label() -> String:
	return EquipmentState.keys()[clampi(int(equipment_state), 0, EquipmentState.size() - 1)].replace("_", " ")


func get_panel_data() -> Dictionary:
	var base := super.get_panel_data()
	base["availability"] = "%s — Room: %s" % [get_state_label(), assigned_room_id]
	base["equipment_id"] = equipment_id
	base["equipment_state"] = int(equipment_state)
	return base
