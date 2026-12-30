class_name ChairInteractable
extends Interactable
## Generic chair / seat interaction allowing the player to sit cleanly at a configured Marker3D and stand up.

@export var seat_marker_path: NodePath = NodePath("SeatPoint")
@export var stand_marker_path: NodePath = NodePath("StandPoint")
@export var seat_offset: Vector3 = Vector3(0.0, 0.42, 0.15)
@export var stand_offset: Vector3 = Vector3(0.0, 0.05, 0.85)


func _ready() -> void:
	super._ready()
	category = InteractableCategory.CHAIR
	action_prompt = "Sit on"
	opens_info_panel = false


func get_seat_transform() -> Transform3D:
	var marker := get_node_or_null(seat_marker_path) as Marker3D
	if marker != null:
		return marker.global_transform
	return Transform3D(global_transform.basis, global_transform * seat_offset)


func get_stand_position() -> Vector3:
	var marker := get_node_or_null(stand_marker_path) as Marker3D
	if marker != null:
		return marker.global_position
	return global_transform * stand_offset


func interact(actor: Node) -> String:
	if not can_interact(actor):
		return ""
	on_interaction_started(actor)
	if actor.has_method("enter_seat"):
		actor.call("enter_seat", get_seat_transform(), get_stand_position(), self)
		on_interaction_finished(actor)
		return "Seated on %s" % display_name
	on_interaction_finished(actor)
	return "Inspected %s" % display_name

