class_name RHUNavigationRegion
extends NavigationRegion3D
## Manages RHU walkable NavigationMesh baking from static colliders and provides reachability diagnostics.

signal navigation_ready()

var is_baked_and_ready: bool = false


func _ready() -> void:
	if navigation_mesh == null:
		navigation_mesh = load("res://resources/navigation/rhu_navigation_mesh.tres") as NavigationMesh
	bake_finished.connect(_on_bake_finished)
	call_deferred("_trigger_initial_bake")


func _trigger_initial_bake() -> void:
	if navigation_mesh == null:
		return
	# Bake from the RHU root's static geometry if mesh has no polygons yet
	if navigation_mesh.get_polygon_count() == 0:
		bake_navigation_mesh(true)
	else:
		is_baked_and_ready = true
		navigation_ready.emit()


func _on_bake_finished() -> void:
	is_baked_and_ready = true
	navigation_ready.emit()


func is_point_reachable(from_pos: Vector3, to_pos: Vector3) -> bool:
	var map_rid := get_world_3d().navigation_map
	if not map_rid.is_valid():
		return false
	var path := NavigationServer3D.map_get_path(map_rid, from_pos, to_pos, true)
	return path.size() >= 2
