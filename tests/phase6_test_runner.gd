extends Node
## Headless Phase 6 Automated Test Runner (24 modules + 20-item & 100-item performance benchmarks + UI checks).

var _passed: int = 0
var _failed: int = 0


func _assert(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
		print("[PASS] " + label)
	else:
		_failed += 1
		push_error("[FAIL] " + label)
		print("[FAIL] " + label)


func _ready() -> void:
	print("=== MEDICAL CENTER SIMULATOR — PHASE 6 TEST SUITE ===")
	var rhu_ps := load("res://scenes/facilities/rhu/rhu_main.tscn") as PackedScene
	var rhu := rhu_ps.instantiate()
	add_child(rhu)
	await get_tree().process_frame

	var pm := rhu.get_node_or_null("PharmacyManager") as PharmacyManager
	var em := rhu.get_node_or_null("EmployeeManager") as EmployeeManager
	var rm := rhu.get_node_or_null("ReceptionManager") as ReceptionManager
	_assert(pm != null and em != null and rm != null, "Phase6Setup: rhu_main.tscn mounts PharmacyManager cleanly")

	# 11 Inventory Tests
	load("res://tests/inventory/test_item_catalog.gd").run(pm, _assert)
	load("res://tests/inventory/test_unique_sku.gd").run(pm, _assert)
	load("res://tests/inventory/test_stock_initialization.gd").run(pm, _assert)
	load("res://tests/inventory/test_stock_transactions.gd").run(pm, _assert)
	load("res://tests/inventory/test_stock_reservation.gd").run(pm, _assert)
	load("res://tests/inventory/test_stock_release.gd").run(pm, _assert)
	load("res://tests/inventory/test_negative_stock_prevention.gd").run(pm, _assert)
	load("res://tests/inventory/test_batch_management.gd").run(pm, _assert)
	load("res://tests/inventory/test_expiration_simulation.gd").run(pm, _assert)
	load("res://tests/inventory/test_stock_locations.gd").run(pm, _assert)
	load("res://tests/inventory/test_low_stock_alerts.gd").run(pm, _assert)

	# 6 Purchasing & Delivery Tests
	load("res://tests/purchasing/test_supplier_catalog.gd").run(pm, _assert)
	load("res://tests/purchasing/test_purchase_order.gd").run(pm, _assert)
	load("res://tests/purchasing/test_purchase_order_cancellation.gd").run(pm, _assert)
	load("res://tests/purchasing/test_delivery_arrival.gd").run(pm, _assert)
	load("res://tests/purchasing/test_goods_receiving.gd").run(pm, _assert)
	load("res://tests/purchasing/test_duplicate_delivery.gd").run(pm, _assert)

	# 7 Pharmacy Service Order, Pharmacist, Handover & Persistence Tests
	load("res://tests/pharmacy/test_service_order_creation.gd").run(pm, _assert)
	load("res://tests/pharmacy/test_stock_fulfillment.gd").run(pm, _assert)
	load("res://tests/pharmacy/test_partial_fulfillment.gd").run(pm, _assert)
	load("res://tests/pharmacy/test_order_cancellation.gd").run(pm, _assert)
	load("res://tests/pharmacy/test_pharmacist_assignment.gd").run(pm, em, _assert)
	load("res://tests/pharmacy/test_patient_handover.gd").run(pm, rm, _assert)
	load("res://tests/pharmacy/test_inventory_save_load.gd").run(pm, _assert)

	# Performance Benchmark: 100 inventory items + multiple batches + expiration & summary evaluation
	pm.clear_all()
	pm.inv_mgr.location_mgr.register_location("PHARMACY-BULK-TEST", "Bulk Test Rack", InventoryItemData.StorageClass.GENERAL_SHELF, 10000, "PharmacyRoom")
	var t0 := Time.get_ticks_usec()
	for i in range(1, 101):
		var sku := "PHR-%06d" % i
		pm.inv_mgr.register_item({"sku": sku, "display_name": "Perf Care Pack %d" % i, "default_location_id": "PHARMACY-BULK-TEST"})
		pm.inv_mgr.add_stock(sku, 20, "PHARMACY-BULK-TEST", 25 + (i % 15))
	var summary := pm.stats_mgr.get_summary()
	pm.inv_mgr.run_expiration_check(10)
	var elapsed_ms := float(Time.get_ticks_usec() - t0) / 1000.0
	print("[PERF] 100 SKUs + 100 Batches + Summary + Expiration Check: %.2f ms" % elapsed_ms)
	_assert(int(summary.get("total_skus", 0)) == 100 and elapsed_ms < 250.0, "PharmacyPerf: 100 SKUs + batches under 250ms (%.2f ms)" % elapsed_ms)

	# UI & Debugger Mount Checks
	var hud := rhu.get_node_or_null("HUD")
	var phdash := hud.get_node_or_null("PharmacyDashboard") as PharmacyDashboardUI if hud != null else null
	var phdbg := hud.get_node_or_null("PharmacyDebugger") as PharmacyDebugger if hud != null else null
	_assert(phdash != null, "Phase6UI: PharmacyDashboard mounted in HUD")
	if phdash != null:
		phdash.open_dashboard(0)
		_assert(phdash.is_open and phdash.visible, "Phase6UI: PharmacyDashboard opens cleanly")
		phdash.close_dashboard()
		_assert(not phdash.is_open and not phdash.visible, "Phase6UI: PharmacyDashboard closes cleanly")
	_assert(phdbg != null, "Phase6UI: PharmacyDebugger mounted in HUD")

	# Clean up test data and restore starter catalog for clean gameplay
	pm.clear_all()
	pm.inv_mgr.initialize_starter_catalog(true)
	pm.save_all_pharmacy_data()

	print("=== PHASE 6 SUMMARY: %d passed, %d failed ===" % [_passed, _failed])
	rhu.queue_free()
	await get_tree().process_frame
	get_tree().quit(0 if _failed == 0 else 1)
