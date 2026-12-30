extends RefCounted
static func run(assert_fn: Callable) -> void:
	var paths: Array[String] = [
		"res://scenes/equipment/diagnostic/ecg_machine.tscn",
		"res://scenes/equipment/diagnostic/patient_monitor.tscn",
		"res://scenes/equipment/diagnostic/ultrasound_machine.tscn",
		"res://scenes/equipment/diagnostic/xray_machine.tscn",
		"res://scenes/equipment/diagnostic/ct_scanner.tscn",
		"res://scenes/facilities/rooms/diagnostic_room.tscn",
	]
	for p in paths:
		var ps := load(p) as PackedScene
		assert_fn.call(ps != null, "DiagEquipImport: loads %s" % p.get_file())
