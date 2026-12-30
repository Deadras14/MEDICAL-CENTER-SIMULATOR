class_name DentalEquipmentData
extends Resource
## Tracks operational & reservation status of dental room equipment (chair, cabinet, x-ray prop).

enum EquipmentState {
	AVAILABLE,
	RESERVED,
	IN_USE,
	NEEDS_MAINTENANCE,
	UNAVAILABLE,
}

@export var equipment_id: String = ""
@export var display_name: String = ""
@export var equipment_type: String = "chair"
@export var room_id: String = "dental_room_01"
@export var state: EquipmentState = EquipmentState.AVAILABLE
@export var reserved_by_encounter_id: String = ""
@export var inspect_only: bool = false


func get_state_label() -> String:
	return EquipmentState.keys()[clampi(int(state), 0, EquipmentState.size() - 1)]


func is_available() -> bool:
	return state == EquipmentState.AVAILABLE and reserved_by_encounter_id.is_empty()


func to_dict() -> Dictionary:
	return {
		"equipment_id": equipment_id,
		"display_name": display_name,
		"equipment_type": equipment_type,
		"room_id": room_id,
		"state": int(state),
		"reserved_by_encounter_id": reserved_by_encounter_id,
		"inspect_only": inspect_only,
	}


static func from_dict(d: Dictionary) -> DentalEquipmentData:
	var eq := DentalEquipmentData.new()
	eq.equipment_id = str(d.get("equipment_id", ""))
	eq.display_name = str(d.get("display_name", ""))
	eq.equipment_type = str(d.get("equipment_type", "chair"))
	eq.room_id = str(d.get("room_id", "dental_room_01"))
	eq.state = clampi(int(d.get("state", 0)), 0, EquipmentState.size() - 1) as EquipmentState
	eq.reserved_by_encounter_id = str(d.get("reserved_by_encounter_id", ""))
	eq.inspect_only = bool(d.get("inspect_only", false))
	return eq
