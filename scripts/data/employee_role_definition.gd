class_name EmployeeRoleDefinition
extends Resource
## Configurable employee role metadata, department eligibility, stage unlock, and appearance mapping.

@export var role_id: String = ""
@export var display_name: String = ""
@export var description: String = ""
@export var eligible_department: String = ""
@export var required_facility_stage: int = 1
@export var required_workstation_type: String = ""
@export var default_salary_php: int = 18000
@export var appearance_paths: Array[String] = []
@export var is_rigged_appearance: bool = false
@export var enabled: bool = true
