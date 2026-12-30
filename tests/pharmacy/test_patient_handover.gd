extends RefCounted
static func run(pm: PharmacyManager, rm: ReceptionManager, assert_fn: Callable) -> void:
	pm.clear_all()
	pm.inv_mgr.initialize_starter_catalog(true)
	var reg: Dictionary = rm.register_walkin("Carlos Vega", "Adult", "general_consultation")
	assert_fn.call(bool(reg.get("ok", false)), "PatientHandover: registers walk-in patient visit")
	var prof: PatientProfileData = reg["profile"]
	var vis: PatientVisitData = reg["visit"]
	var r := pm.so_mgr.create_service_order(prof.patient_id, prof.display_name, vis.visit_id, [{"item_id": "PHR-000001", "quantity": 1}])
	var oid := (r["order"] as PharmacyServiceOrderData).service_order_id
	pm.so_mgr.prepare_order(oid, false)
	var hand := pm.so_mgr.complete_handover(oid)
	assert_fn.call(hand["ok"], "PatientHandover: handover succeeds")
	assert_fn.call(vis.status == PatientVisitData.VisitStatus.COMPLETED, "PatientHandover: synchronizes linked PatientVisitData to COMPLETED")
