extends RefCounted
static func run(dm: DiagnosticOrderManager, assert_fn: Callable) -> void:
	dm.clear_all(1)
	var c1 := dm.create_order("RHU-000010", "Elena Navarro", "VIS-D101", "DIA-ECG", "", 1)
	assert_fn.call(bool(c1.get("ok", false)), "DiagOrderCreate: creates Stage 1 DIA-ECG order")
	var o1: DiagnosticOrderData = c1["order"]
	assert_fn.call(o1.order_id == "DIA-000001", "DiagOrderCreate: sequential DIA-000001 ID")
	var dup := dm.create_order("RHU-000010", "Elena Navarro", "VIS-D101", "DIA-ECG", "", 1)
	assert_fn.call(not bool(dup.get("ok", false)), "DiagOrderCreate: blocks duplicate active diagnostic order for same visit")
	var locked := dm.create_order("RHU-000010", "Elena Navarro", "VIS-D102", "DIA-CT", "", 1)
	assert_fn.call(not bool(locked.get("ok", false)), "DiagOrderCreate: blocks locked Stage 5 CT order at Stage 1 RHU")
