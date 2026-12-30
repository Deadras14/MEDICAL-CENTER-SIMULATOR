extends RefCounted
static func run(dm: DiagnosticOrderManager, assert_fn: Callable) -> void:
	dm.workstation_mgr.clear_all()
	var r1 := dm.workstation_mgr.reserve_station("LAB-WS-BENCH-01", "LAB-000001", "EMP-000001")
	assert_fn.call(bool(r1.get("ok", false)), "LabWorkstation: reserves LAB-WS-BENCH-01")
	var r2 := dm.workstation_mgr.reserve_station("LAB-WS-BENCH-01", "LAB-000002", "EMP-000002")
	assert_fn.call(not bool(r2.get("ok", false)), "LabWorkstation: blocks double reservation on single-capacity bench")
	dm.workstation_mgr.release_station("LAB-WS-BENCH-01", "LAB-000001")
	var r3 := dm.workstation_mgr.reserve_station("LAB-WS-BENCH-01", "LAB-000002", "EMP-000002")
	assert_fn.call(bool(r3.get("ok", false)), "LabWorkstation: allows new reservation after release")
	dm.workstation_mgr.release_station("LAB-WS-BENCH-01", "LAB-000002")
