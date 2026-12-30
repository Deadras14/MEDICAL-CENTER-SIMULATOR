extends RefCounted
static func run(rhu: Node, assert_fn: Callable) -> void:
	var room := rhu.get_node_or_null("RHUInterior/Rooms/DentalRoom")
	assert_fn.call(room != null, "DentalRoomLoad: DentalRoom mounted inside RHUInterior")
	var chair := room.get_node_or_null("DentalChair/Interactable") if room != null else null
	var seat := room.get_node_or_null("DentalPatientSeat") if room != null else null
	assert_fn.call(chair is DentalChairInteractable, "DentalRoomLoad: DentalChairInteractable present")
	assert_fn.call(seat is Marker3D, "DentalRoomLoad: DentalPatientSeat Marker3D present")
