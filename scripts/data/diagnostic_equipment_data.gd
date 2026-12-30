class_name DiagnosticEquipmentData
extends Resource
## Authoritative state record for a laboratory or diagnostic equipment unit.

enum EquipmentStatus {
	AVAILABLE,
	RESERVED,
	IN_USE,
	MAINTENANCE_REQUIRED,
	MAINTENANCE_IN_PROGRESS,
	UNAVAILABLE,
	LOCKED,
}

@export var equipment_id: String = ""
@export var display_name: String = ""
@export var asset_scene_path: String = ""
@export var department_id: String = "diagnostic"
@export var room_id: String = "DIAG-ROOM-01"
@export var required_facility_stage: int = 1
@export var status: EquipmentStatus = EquipmentStatus.AVAILABLE
@export var reserved_by_order_id: String = ""
@export var maintenance_task_id: String = ""
@export var uses_since_maintenance: int = 0
@export var maintenance_interval_uses: int = 8


func get_status_label() -> String:
	return EquipmentStatus.keys()[int(status)]


func is_unlocked(current_stage: int) -> bool:
	return current_stage >= required_facility_stage


func to_dict() -> Dictionary:
	return {
		"equipment_id": equipment_id,
		"display_name": display_name,
		"asset_scene_path": asset_scene_path,
		"department_id": department_id,
		"room_id": room_id,
		"required_facility_stage": required_facility_stage,
		"status": int(status),
		"reserved_by_order_id": reserved_by_order_id,
		"maintenance_task_id": maintenance_task_id,
		"uses_since_maintenance": uses_since_maintenance,
		"maintenance_interval_uses": maintenance_interval_uses,
	}


static func from_dict(d: Dictionary) -> DiagnosticEquipmentData:
	var e := DiagnosticEquipmentData.new()
	e.equipment_id = str(d.get("equipment_id", ""))
	e.display_name = str(d.get("display_name", ""))
	e.asset_scene_path = str(d.get("asset_scene_path", ""))
	e.department_id = str(d.get("department_id", "diagnostic"))
	e.room_id = str(d.get("room_id", "DIAG-ROOM-01"))
	e.required_facility_stage = int(d.get("required_facility_stage", 1))
	e.status = int(d.get("status", EquipmentStatus.AVAILABLE)) as EquipmentStatus
	e.reserved_by_order_id = str(d.get("reserved_by_order_id", ""))
	e.maintenance_task_id = str(d.get("maintenance_task_id", ""))
	e.uses_since_maintenance = int(d.get("uses_since_maintenance", 0))
	e.maintenance_interval_uses = int(d.get("maintenance_interval_uses", 8))
	return e
