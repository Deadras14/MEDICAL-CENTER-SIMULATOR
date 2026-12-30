class_name DepartmentDefinition
extends Resource
## Configurable facility department definition supporting Stage 1 RHU and future hospital expansion.

@export var department_id: String = ""
@export var display_name: String = ""
@export var ticket_prefix: String = "GEN"
@export var enabled: bool = true
@export var slot_capacity: int = 1
@export var facility_stage_required: int = 1
