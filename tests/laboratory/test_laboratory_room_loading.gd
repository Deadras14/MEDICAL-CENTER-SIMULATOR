extends RefCounted
static func run(assert_fn: Callable) -> void:
	var ps := load("res://scenes/facilities/rooms/laboratory_room.tscn") as PackedScene
	assert_fn.call(ps != null, "LabRoomLoad: laboratory_room.tscn loads cleanly")
	if ps == null:
		return
	var room := ps.instantiate()
	assert_fn.call(room.get_node_or_null("NavigationRegion3D") != null, "LabRoomLoad: NavigationRegion3D present")
	assert_fn.call(room.get_node_or_null("LaboratoryBenchStation") != null, "LabRoomLoad: LaboratoryBenchStation present")
	assert_fn.call(room.get_node_or_null("MicroscopeStation") != null and room.get_node_or_null("CentrifugeStation") != null, "LabRoomLoad: Microscope & Centrifuge stations present")
	assert_fn.call(room.get_node_or_null("LaboratoryEntranceMarker") != null and room.get_node_or_null("PatientExitMarker") != null, "LabRoomLoad: Entrance & Exit markers present")
	room.queue_free()
