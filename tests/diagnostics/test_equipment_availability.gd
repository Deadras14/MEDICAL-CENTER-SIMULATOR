extends RefCounted
static func run(dm: DiagnosticOrderManager, assert_fn: Callable) -> void:
	dm.clear_all(1)
	var locked_ct := dm.equipment_mgr.reserve_equipment("EQ-CT-01", "DIA-CT-1", 1)
	assert_fn.call(not bool(locked_ct.get("ok", false)), "EquipAvail: CT Scanner locked at Stage 1 RHU")
	dm.equipment_mgr.sync_unlocks_for_stage(5)
	var ok_ct := dm.equipment_mgr.reserve_equipment("EQ-CT-01", "DIA-CT-1", 5)
	assert_fn.call(bool(ok_ct.get("ok", false)), "EquipAvail: CT Scanner unlocks at Stage 5 Hospital")
	dm.equipment_mgr.release_equipment("EQ-CT-01", "DIA-CT-1", false)
	dm.clear_all(1)
