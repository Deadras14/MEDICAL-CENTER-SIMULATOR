extends RefCounted
static func run(dm: DiagnosticOrderManager, assert_fn: Callable) -> void:
	dm.clear_all()
	var c1 := dm.lab_order_mgr.create_order("RHU-000001", "Maria Santos", "VIS-L001", "LAB-GENERAL")
	assert_fn.call(bool(c1.get("ok", false)), "LabOrderCreate: creates LAB-000001")
	var o1: LaboratoryOrderData = c1["order"]
	assert_fn.call(o1.order_id == "LAB-000001", "LabOrderCreate: sequential LAB-000001 ID")
	var dup := dm.lab_order_mgr.create_order("RHU-000001", "Maria Santos", "VIS-L001", "LAB-GENERAL")
	assert_fn.call(not bool(dup.get("ok", false)), "LabOrderCreate: prevents duplicate active lab order for same visit")
