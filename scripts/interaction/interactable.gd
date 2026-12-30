class_name Interactable
extends StaticBody3D
## Universal Phase 1 interactable base interface for doors, chairs, reception desks, medical equipment,
## cabinets, beds, pharmacy counters, and lighting controls.

signal interacted(actor: Node)
signal interaction_started(actor: Node)
signal interaction_finished(actor: Node)
signal panel_requested(panel_data: Dictionary)

enum InteractableCategory {
	RECEPTION_DESK,
	MEDICAL_EQUIPMENT,
	DOOR,
	COMPUTER,
	STORAGE_CABINET,
	BED,
	CHAIR,
	PHARMACY_COUNTER,
	CONSTRUCTION_STATION,
	INFO_SIGN,
	LIGHT_SWITCH,
}

@export var interaction_id: String = ""
@export var display_name: String = "Object"
@export var action_prompt: String = "Inspect"
@export var max_interaction_distance: float = 2.6
@export var category: InteractableCategory = InteractableCategory.MEDICAL_EQUIPMENT
@export var facility_stage_required: int = 1
@export var interaction_description: String = ""
@export var availability_text: String = "Operational — Stage 1 RHU"
@export var opens_info_panel: bool = true
@export var enabled: bool = true
@export var icon_path: String = ""

var use_count: int = 0
var is_in_use_mode: bool = false


func _ready() -> void:
	if interaction_id.is_empty():
		interaction_id = name.to_snake_case()
	add_to_group("interactables")


func can_interact(actor: Node) -> bool:
	if not enabled or not is_visible_in_tree():
		return false
	if actor is Node3D:
		var dist := (actor as Node3D).global_position.distance_to(global_position)
		if dist > max_interaction_distance + 1.2:
			return false
	return true


func get_interaction_text() -> String:
	return "%s %s" % [action_prompt, display_name]


func get_interaction_name() -> String:
	return display_name


func get_prompt_text(is_mobile: bool = false) -> String:
	var prefix := "[ INTERACT ]" if is_mobile else "[ E ]"
	return "%s %s" % [prefix, get_interaction_text()]


func get_category_label() -> String:
	return InteractableCategory.keys()[clampi(int(category), 0, InteractableCategory.size() - 1)].replace("_", " ").capitalize()


func get_panel_data() -> Dictionary:
	var status_line := availability_text
	if use_count > 0:
		status_line = "%s (Used %dx today)" % [availability_text, use_count]
	return {
		"id": interaction_id,
		"name": get_interaction_name(),
		"category": get_category_label(),
		"description": interaction_description if not interaction_description.is_empty() else ("%s — Available in Stage %d." % [display_name, facility_stage_required]),
		"availability": status_line,
		"action_label": "Use %s" % display_name if opens_info_panel else "",
		"source": self,
	}


func execute_secondary_action(actor: Node) -> void:
	use_count += 1
	is_in_use_mode = not is_in_use_mode
	if has_node("/root/AudioManager"):
		AudioManager.play_ui_confirm()
	if actor != null and actor.has_signal("interaction_feedback"):
		actor.emit_signal("interaction_feedback", "Used %s — status checked and ready." % display_name)


func on_interaction_started(actor: Node) -> void:
	interaction_started.emit(actor)


func on_interaction_finished(actor: Node) -> void:
	interaction_finished.emit(actor)


func interact(actor: Node) -> String:
	if not can_interact(actor):
		return ""
	on_interaction_started(actor)
	if has_node("/root/AudioManager"):
		AudioManager.play_ui_click()
	interacted.emit(actor)
	if opens_info_panel:
		panel_requested.emit(get_panel_data())
	on_interaction_finished(actor)
	if not interaction_description.is_empty():
		return interaction_description
	return "Interacted with %s" % display_name
