class_name ServiceDefinition
extends Resource
## Configurable clinical service definition (slot duration, capacity, ticket prefix, stage unlock).

@export var service_id: String = ""
@export var display_name: String = ""
@export var department_id: String = ""
@export var enabled: bool = true
@export var slot_duration_minutes: int = 15
@export var max_slot_capacity: int = 1
@export var ticket_prefix: String = "GEN"
@export var required_room: String = "consultation_room"
@export var facility_stage_required: int = 1
