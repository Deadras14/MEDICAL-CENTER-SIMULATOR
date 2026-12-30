class_name LaboratoryStationInteractable
extends Interactable
## Universal interaction bridge for Laboratory workstations (bench, microscope, centrifuge, result desk).

signal laboratory_station_opened(workstation_id: String)

@export var workstation_id: String = "LAB-WS-BENCH-01"
@export var station_type: String = "General Laboratory Bench"
@export var required_stage: int = 1


func _ready() -> void:
	super._ready()
	category = InteractableCategory.COMPUTER
	opens_info_panel = false
	if action_prompt.is_empty():
		action_prompt = "Open Laboratory Station"


func interact(actor: Node) -> String:
	if not can_interact(actor):
		return ""
	var cur_stage := int(GameManager.current_stage) if has_node("/root/GameManager") else 1
	if cur_stage < required_stage:
		return "FACILITY UPGRADE REQUIRED (Stage %d)" % required_stage
	on_interaction_started(actor)
	laboratory_station_opened.emit(workstation_id)
	on_interaction_finished(actor)
	return "Opened %s (%s)" % [display_name, workstation_id]
