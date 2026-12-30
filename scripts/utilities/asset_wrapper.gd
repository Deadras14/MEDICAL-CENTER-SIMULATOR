class_name AssetWrapper
extends Node3D
## Reusable wrapper for imported GLB/glTF assets.
## Ensures consistent real-world scale, flush Y=0 ground alignment, and optional interaction metadata.

@export var asset_id: String = ""
@export var display_name: String = ""
@export var asset_category: String = ""
@export var facility_stage: int = 1
@export var is_rigged_character: bool = false
@export var target_height_m: float = 0.0 ## If > 0, uniformly scales the Model child to match this height in meters.
@export var align_bottom_to_floor: bool = true
@export var auto_play_idle: bool = false


func _ready() -> void:
	var model := get_node_or_null("Model") as Node3D
	if model == null:
		return

	if target_height_m > 0.0:
		_normalize_scale(model, target_height_m)

	if align_bottom_to_floor:
		_align_to_floor(model)

	if auto_play_idle and is_rigged_character:
		var anim_player := _find_animation_player(model)
		if anim_player != null:
			for candidate in ["Idle", "idle", "Armature|Idle"]:
				if anim_player.has_animation(candidate):
					anim_player.play(candidate)
					break


func _normalize_scale(model: Node3D, desired_height: float) -> void:
	var bounds := _compute_local_aabb(model)
	if bounds.size.y > 0.001:
		var factor: float = desired_height / bounds.size.y
		model.scale = Vector3.ONE * factor


func _align_to_floor(model: Node3D) -> void:
	var bounds := _compute_local_aabb(model)
	if bounds.size != Vector3.ZERO:
		var scaled_min_y: float = bounds.position.y * model.scale.y
		model.position.y = -scaled_min_y


func _compute_local_aabb(root: Node3D) -> AABB:
	var combined := AABB()
	var has_mesh := false
	var root_inv := root.global_transform.affine_inverse() if root.is_inside_tree() else Transform3D.IDENTITY
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var current: Node = stack.pop_back()
		if current is MeshInstance3D:
			var mi := current as MeshInstance3D
			var aabb := mi.get_aabb()
			if aabb.size != Vector3.ZERO:
				var rel_xform: Transform3D = root_inv * mi.global_transform if root.is_inside_tree() else mi.transform
				var transformed := _transform_aabb(aabb, rel_xform)
				if not has_mesh:
					combined = transformed
					has_mesh = true
				else:
					combined = combined.merge(transformed)
		for child in current.get_children():
			stack.append(child)
	return combined


func _transform_aabb(aabb: AABB, xform: Transform3D) -> AABB:
	var corners: Array[Vector3] = [
		aabb.position,
		aabb.position + Vector3(aabb.size.x, 0, 0),
		aabb.position + Vector3(0, aabb.size.y, 0),
		aabb.position + Vector3(0, 0, aabb.size.z),
		aabb.position + Vector3(aabb.size.x, aabb.size.y, 0),
		aabb.position + Vector3(aabb.size.x, 0, aabb.size.z),
		aabb.position + Vector3(0, aabb.size.y, aabb.size.z),
		aabb.position + aabb.size,
	]
	var out := AABB(xform * corners[0], Vector3.ZERO)
	for i in range(1, corners.size()):
		out = out.expand(xform * corners[i])
	return out


func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for child in node.get_children():
		var found := _find_animation_player(child)
		if found != null:
			return found
	return null
