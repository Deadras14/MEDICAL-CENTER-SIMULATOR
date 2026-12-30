class_name DoorInteractable
extends Interactable
## Smooth Tween-animated hinged door with CLOSED, OPENING, OPEN, CLOSING states.

signal door_state_changed(new_state: DoorState)

enum DoorState {
	CLOSED,
	OPENING,
	OPEN,
	CLOSING,
}

@export var hinge_pivot_path: NodePath = NodePath("..")
@export var open_angle_deg: float = 92.0
@export var open_duration: float = 0.45
@export var is_locked: bool = false

var door_state: DoorState = DoorState.CLOSED
var _closed_yaw: float = 0.0
var _tween: Tween = null


func _ready() -> void:
	super._ready()
	category = InteractableCategory.DOOR
	opens_info_panel = false
	var pivot := get_node_or_null(hinge_pivot_path) as Node3D
	if pivot != null:
		_closed_yaw = pivot.rotation_degrees.y


func can_interact(actor: Node) -> bool:
	if is_locked or door_state == DoorState.OPENING or door_state == DoorState.CLOSING:
		return false
	return super.can_interact(actor)


func get_interaction_text() -> String:
	if is_locked:
		return "%s (Locked)" % display_name
	return ("Close %s" if door_state == DoorState.OPEN else "Open %s") % display_name


func interact(actor: Node) -> String:
	if not can_interact(actor):
		return ""
	on_interaction_started(actor)
	if door_state == DoorState.CLOSED:
		open_door(actor)
		return "Opened %s" % display_name
	else:
		close_door(actor)
		return "Closed %s" % display_name


func open_door(actor: Node = null) -> void:
	var pivot := get_node_or_null(hinge_pivot_path) as Node3D
	door_state = DoorState.OPENING
	door_state_changed.emit(door_state)
	if actor != null and actor.has_node("AudioRoot"):
		actor.get_node("AudioRoot").call("play_door_open")
	elif has_node("/root/AudioManager"):
		AudioManager.play_ui_sound("res://assets/audio/interface/open_001.ogg")

	if pivot == null or not is_inside_tree():
		door_state = DoorState.OPEN
		door_state_changed.emit(door_state)
		on_interaction_finished(actor)
		return

	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween.tween_property(pivot, "rotation_degrees:y", _closed_yaw + open_angle_deg, open_duration)
	_tween.finished.connect(func() -> void:
		door_state = DoorState.OPEN
		door_state_changed.emit(door_state)
		on_interaction_finished(actor)
	)


func close_door(actor: Node = null) -> void:
	var pivot := get_node_or_null(hinge_pivot_path) as Node3D
	door_state = DoorState.CLOSING
	door_state_changed.emit(door_state)
	if actor != null and actor.has_node("AudioRoot"):
		actor.get_node("AudioRoot").call("play_door_close")
	elif has_node("/root/AudioManager"):
		AudioManager.play_ui_sound("res://assets/audio/interface/close_001.ogg")

	if pivot == null or not is_inside_tree():
		door_state = DoorState.CLOSED
		door_state_changed.emit(door_state)
		on_interaction_finished(actor)
		return

	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(pivot, "rotation_degrees:y", _closed_yaw, open_duration)
	_tween.finished.connect(func() -> void:
		door_state = DoorState.CLOSED
		door_state_changed.emit(door_state)
		on_interaction_finished(actor)
	)

