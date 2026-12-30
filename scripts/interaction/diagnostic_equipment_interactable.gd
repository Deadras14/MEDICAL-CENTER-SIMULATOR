class_name DiagnosticEquipmentInteractable
extends Interactable
## Universal interaction bridge for Diagnostic equipment (ECG, Patient Monitor, Ultrasound, X-Ray, CT).
## Strictly non-clinical administrative status & station reservation — no real operating/imaging controls.

signal diagnostic_equipment_opened(equipment_id: String)

@export var equipment_id: String = "EQ-ECG-01"
@export var department_id: String = "diagnostic"
@export var required_stage: int = 1
@export var maintenance_required: bool = false


func _ready() -> void:
	super._ready()
	category = InteractableCategory.MEDICAL_EQUIPMENT
	opens_info_panel = false
	if action_prompt.is_empty():
		action_prompt = "Inspect / Open Diagnostic Station"


func interact(actor: Node) -> String:
	if not can_interact(actor):
		return ""
	var cur_stage := int(GameManager.current_stage) if has_node("/root/GameManager") else 1
	if cur_stage < required_stage:
		return "FACILITY UPGRADE REQUIRED"
	if maintenance_required:
		return "EQUIPMENT UNAVAILABLE — MAINTENANCE REQUIRED"
	on_interaction_started(actor)
	diagnostic_equipment_opened.emit(equipment_id)
	on_interaction_finished(actor)
	return "Opened %s (%s)" % [display_name, equipment_id]
