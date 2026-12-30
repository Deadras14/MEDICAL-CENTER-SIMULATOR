extends RefCounted
static func run(dm: DiagnosticOrderManager, assert_fn: Callable) -> void:
	dm.clear_all(1)
	var r1 := dm.equipment_mgr.reserve_equipment("EQ-ECG-01", "DIA-000001", 1)
	assert_fn.call(bool(r1.get("ok", false)), "EquipRes: reserves EQ-ECG-01")
	var r2 := dm.equipment_mgr.reserve_equipment("EQ-ECG-01", "DIA-000002", 1)
	assert_fn.call(not bool(r2.get("ok", false)), "EquipRes: blocks double reservation on single-capacity ECG")
	dm.equipment_mgr.release_equipment("EQ-ECG-01", "DIA-000001", false)
	var r3 := dm.equipment_mgr.reserve_equipment("EQ-ECG-01", "DIA-000002", 1)
	assert_fn.call(bool(r3.get("ok", false)), "EquipRes: allows reservation after release")
	dm.equipment_mgr.release_equipment("EQ-ECG-01", "DIA-000002", false)
