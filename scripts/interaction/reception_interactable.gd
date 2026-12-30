class_name ReceptionInteractable
extends Interactable
## Reception desk interaction displaying facility name, department, stage, and Phase 1 orientation info.

signal reception_dashboard_requested()

@export var department_name: String = "Reception & Registration"


func _ready() -> void:
	super._ready()
	category = InteractableCategory.RECEPTION_DESK
	display_name = "Reception Desk"
	action_prompt = "Inspect"
	opens_info_panel = true


func interact(actor: Node) -> String:
	reception_dashboard_requested.emit()
	return super.interact(actor)


func get_panel_data() -> Dictionary:
	var fac_name := GameManager.facility_name if has_node("/root/GameManager") else "Barangay San Isidro Rural Health Unit"
	var stage_name := GameManager.get_stage_display_name() if has_node("/root/GameManager") else "Small Rural Health Unit"
	return {
		"id": interaction_id,
		"name": display_name,
		"category": department_name,
		"availability": "Active — " + stage_name,
		"description": (
			"[b]Facility:[/b] %s\n"
			+ "[b]Department:[/b] %s\n"
			+ "[b]Current Stage:[/b] %s\n\n"
			+ "Welcome to the front desk. In Phase 1, explore the Waiting Area, Consultation Room, Treatment Room, Dental Room, Pharmacy, Staff Office, and Restroom.\n\n"
			+ "[color=gray]Patient check-in and queue management will be activated in Phase 2.[/color]"
		) % [fac_name, department_name, stage_name],
		"action_label": "Call Next Patient",
		"source": self,
	}
