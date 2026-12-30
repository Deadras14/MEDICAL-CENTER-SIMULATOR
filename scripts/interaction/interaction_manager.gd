class_name InteractionManager
extends Node
## Detects valid interactables via camera raycast + smart proximity fallback without penetrating solid walls.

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

	# 1. Primary: direct camera crosshair raycast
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

	# 2. Smart third-person fallback: nearest interactable within reach & front cone with line-of-sight
	if candidate == null and is_inside_tree():
		candidate = _find_nearest_visible_interactable()

	if candidate != current_target:
		current_target = candidate
		var is_mob := OS.has_feature("mobile")
		var prompt := current_target.get_prompt_text(is_mob) if current_target != null else ""
		target_changed.emit(prompt, current_target)


func _find_nearest_visible_interactable() -> Interactable:
	var best: Interactable = null
	var best_score: float = INF
	var origin_pos := _actor.global_position + Vector3(0.0, 1.15, 0.0)
	var look_fwd := -_camera.global_transform.basis.z if _camera != null else -_actor.global_transform.basis.z
	look_fwd.y = 0.0
	if look_fwd.length_squared() > 0.001:
		look_fwd = look_fwd.normalized()

	var world := _actor.get_world_3d()
	var space := world.direct_space_state if world != null else null

	for node in get_tree().get_nodes_in_group("interactables"):
		if not (node is Interactable):
			continue
		var inter := node as Interactable
		if not inter.can_interact(_actor):
			continue
		var target_pos := inter.global_position + Vector3(0.0, 0.45, 0.0)
		var to_obj := target_pos - origin_pos
		var dist := to_obj.length()
		var max_d := minf(settings.max_distance, inter.max_interaction_distance)
		if dist > max_d or dist < 0.01:
			continue

		var flat_dir := Vector3(to_obj.x, 0.0, to_obj.z)
		if flat_dir.length_squared() > 0.001:
			flat_dir = flat_dir.normalized()
			var dot := look_fwd.dot(flat_dir)
			if dot < -0.15:
				continue
			# Verify no solid wall blocks line of sight
			if space != null:
				var q := PhysicsRayQueryParameters3D.create(origin_pos, target_pos, 1)
				q.exclude = [_actor.get_rid()] if _actor is CollisionObject3D else []
				var hit := space.intersect_ray(q)
				if not hit.is_empty():
					var hit_collider: Object = hit.get("collider", null)
					var hit_inter := _resolve_interactable(hit_collider)
					if hit_inter != inter:
						continue
			var score := dist * (1.35 - 0.5 * clampf(dot, 0.0, 1.0))
			if score < best_score:
				best_score = score
				best = inter

	return best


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
		captured_panel.merge(data, true)
	current_target.panel_requested.connect(cb, CONNECT_ONE_SHOT)

	var msg := current_target.interact(_actor)

	if current_target.panel_requested.is_connected(cb):
		current_target.panel_requested.disconnect(cb)

	if not captured_panel.is_empty():
		panel_requested.emit(captured_panel)
	if not msg.is_empty():
		feedback_emitted.emit(msg)

	# Do not overwrite "[ E ] Stand Up" / "[ E ] Get Up from Bed" prompt if the interaction just seated or laid down the player
	var actor_stationed := false
	if "current_state" in _actor:
		var st := int(_actor.get("current_state"))
		actor_stationed = (st == PlayerState.State.SITTING or st == PlayerState.State.LYING)
	if actor_stationed:
		current_target = null
		return true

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
