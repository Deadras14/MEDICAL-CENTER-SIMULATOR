class_name InteractionManager
extends Node
## Detects valid interactables via camera raycast + player reach distance without penetrating solid walls.

signal target_changed(prompt_text: String, target: Interactable)
signal panel_requested(panel_data: Dictionary)
signal feedback_emitted(message: String)

@export var settings: PlayerInteractionSettings = preload("res://resources/player/player_interaction_settings.tres")

var _actor: Node3D = null
var _camera: Camera3D = null
var _ray: RayCast3D = null
var current_target: Interactable = null


func setup(actor: Node3D, camera: Camera3D, ray: RayCast3D) -> void:
	_actor = actor
	_camera = camera
	_ray = ray
	if settings == null:
		settings = PlayerInteractionSettings.new()


func update_detection() -> void:
	if _actor == null or _ray == null:
		return

	_ray.force_raycast_update()
	var candidate: Interactable = null

	if _ray.is_colliding():
		var hit_obj := _ray.get_collider()
		var hit_point := _ray.get_collision_point()
		var resolved := _resolve_interactable(hit_obj)
		if resolved != null and resolved.can_interact(_actor):
			var origin_pos := _actor.global_position + Vector3(0.0, 1.35, 0.0)
			var dist := origin_pos.distance_to(hit_point)
			var max_d := minf(settings.max_distance, resolved.max_interaction_distance)
			if dist <= max_d:
				candidate = resolved

	if candidate != current_target:
		current_target = candidate
		var is_mob := OS.has_feature("mobile")
		var prompt := current_target.get_prompt_text(is_mob) if current_target != null else ""
		target_changed.emit(prompt, current_target)


func try_interact() -> bool:
	if current_target == null or _actor == null:
		return false
	if not current_target.can_interact(_actor):
		clear_target()
		return false

	if _actor.has_method("face_world_point"):
		_actor.call("face_world_point", current_target.global_position)

	var captured_panel: Dictionary = {}
	var cb := func(data: Dictionary) -> void:
		captured_panel = data
	current_target.panel_requested.connect(cb, CONNECT_ONE_SHOT)

	var msg := current_target.interact(_actor)

	if current_target.panel_requested.is_connected(cb):
		current_target.panel_requested.disconnect(cb)

	if not captured_panel.is_empty():
		panel_requested.emit(captured_panel)
	if not msg.is_empty():
		feedback_emitted.emit(msg)

	# Refresh prompt text immediately (e.g., Open Door -> Close Door)
	if current_target != null and current_target.can_interact(_actor):
		target_changed.emit(current_target.get_prompt_text(OS.has_feature("mobile")), current_target)
	else:
		clear_target()
	return true


func clear_target() -> void:
	if current_target != null:
		current_target = null
		target_changed.emit("", null)


func _resolve_interactable(obj: Object) -> Interactable:
	if obj is Interactable:
		return obj as Interactable
	if obj is Node:
		var p := (obj as Node).get_parent()
		if p is Interactable:
			return p as Interactable
	return null

