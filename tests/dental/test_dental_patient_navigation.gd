extends RefCounted
static func run(rhu: Node, assert_fn: Callable) -> void:
	var ent := rhu.get_node_or_null("RHUInterior/Rooms/DentalRoom/DentalPatientEntrance") as Marker3D
	var ext := rhu.get_node_or_null("RHUInterior/Rooms/DentalRoom/DentalPatientExit") as Marker3D
	var nav := rhu.get_node_or_null("RHUNavigation")
	assert_fn.call(ent != null and ext != null and nav != null, "DentalNav: entrance/exit markers & shared RHUNavigation ready")
