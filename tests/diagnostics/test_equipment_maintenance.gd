extends RefCounted
static func run(dm: DiagnosticOrderManager, assert_fn: Callable) -> void:
	dm.clear_all(1)
	dm.maintenance_mgr.flag_maintenance_required("EQ-ECG-01")
	var blocked := dm.equipment_mgr.reserve_equipment("EQ-ECG-01", "DIA-MNT-1", 1)
	assert_fn.call(not bool(blocked.get("ok", false)), "DiagMaint: equipment unavailable while maintenance required")
	var sched := dm.maintenance_mgr.schedule_maintenance("EQ-ECG-01")
	assert_fn.call(bool(sched.get("ok", false)), "DiagMaint: schedules abstract maintenance task")
	dm.maintenance_mgr.complete_maintenance("EQ-ECG-01")
	var ok := dm.equipment_mgr.reserve_equipment("EQ-ECG-01", "DIA-MNT-2", 1)
	assert_fn.call(bool(ok.get("ok", false)), "DiagMaint: returns equipment to AVAILABLE after maintenance")
	dm.equipment_mgr.release_equipment("EQ-ECG-01", "DIA-MNT-2", false)
