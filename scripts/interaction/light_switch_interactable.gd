class_name LightSwitchInteractable
extends Interactable
## Toggles a specific room's OmniLight3D / SpotLight3D group without affecting global sunlight.

signal lights_toggled(is_on: bool)

@export var target_lights: Array[NodePath] = []
@export var lights_on: bool = true
@export var indicator_mesh_path: NodePath = NodePath("Indicator")


func _ready() -> void:
	super._ready()
	category = InteractableCategory.LIGHT_SWITCH
	opens_info_panel = false
	_apply_light_state()


func get_interaction_text() -> String:
	return ("Turn Off %s" if lights_on else "Turn On %s") % display_name


func interact(actor: Node) -> String:
	if not can_interact(actor):
		return ""
	on_interaction_started(actor)
	lights_on = not lights_on
	_apply_light_state()
	if has_node("/root/AudioManager"):
		AudioManager.play_ui_click()
	lights_toggled.emit(lights_on)
	on_interaction_finished(actor)
	return "%s switched %s." % [display_name, "ON" if lights_on else "OFF"]


func _apply_light_state() -> void:
	for p in target_lights:
		var node := get_node_or_null(p)
		if node is Light3D:
			(node as Light3D).visible = lights_on
	var ind := get_node_or_null(indicator_mesh_path) as MeshInstance3D
	if ind != null:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.18, 0.85, 0.45, 1) if lights_on else Color(0.65, 0.25, 0.25, 1)
		mat.emission_enabled = lights_on
		mat.emission = Color(0.18, 0.85, 0.45, 1)
		ind.material_override = mat

