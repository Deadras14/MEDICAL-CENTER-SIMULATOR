class_name DentalDepartmentData
extends Resource
## Configuration resource for the RHU Dental Department (resources/departments/dental_department.tres).

@export var department_id: String = "dental"
@export var department_name: String = "RHU Dental Department"
@export var unlock_facility_stage: int = 1
@export var enabled: bool = true
@export var room_ids: Array[String] = ["dental_room_01"]
@export var assigned_dentist_roles: Array[String] = ["dentist"]
@export var workstation_ids: Array[String] = ["DentalWorkstation_01"]
@export var ticket_prefix: String = "DEN"
@export var max_concurrent_encounters: int = 1
@export var storage_location_ids: Array[String] = ["DENTAL-CABINET-01", "DENTAL-DRAWER-01", "DENTAL-STORAGE-01"]
@export var require_dentist_on_duty: bool = true
@export var require_supply_stock: bool = true


func is_unlocked_for_stage(facility_stage: int) -> bool:
	return enabled and facility_stage >= unlock_facility_stage


func to_dict() -> Dictionary:
	return {
		"department_id": department_id,
		"department_name": department_name,
		"unlock_facility_stage": unlock_facility_stage,
		"enabled": enabled,
		"max_concurrent_encounters": max_concurrent_encounters,
		"require_dentist_on_duty": require_dentist_on_duty,
		"require_supply_stock": require_supply_stock,
	}


func apply_dict(d: Dictionary) -> void:
	enabled = bool(d.get("enabled", enabled))
	require_dentist_on_duty = bool(d.get("require_dentist_on_duty", require_dentist_on_duty))
	require_supply_stock = bool(d.get("require_supply_stock", require_supply_stock))
