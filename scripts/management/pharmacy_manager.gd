class_name PharmacyManager
extends Node
## Unified Phase 6 pharmacy coordinator mounted in rhu_main.tscn.
## Connects InventoryManager, Purchasing, Deliveries, Goods Receiving, Service Orders, Statistics,
## Phase 3 Visits, Phase 4 Consultations, Phase 5 Pharmacist Staff, TimeManager, and offline persistence.

signal pharmacy_state_changed()
signal pharmacy_notice(message: String)

var inv_mgr: InventoryManager
var sup_mgr: SupplierManager
var po_mgr: PurchaseOrderManager
var del_mgr: DeliveryManager
var recv_mgr: GoodsReceivingManager
var so_mgr: PharmacyServiceOrderManager
var stats_mgr: PharmacyStatisticsManager

var _emp_mgr: EmployeeManager = null
var _rec_mgr: ReceptionManager = null
var _cons_mgr: ConsultationManager = null


func _ready() -> void:
	inv_mgr = InventoryManager.new()
	inv_mgr.name = "InventoryManager"
	add_child(inv_mgr)

	sup_mgr = SupplierManager.new()
	sup_mgr.name = "SupplierManager"
	add_child(sup_mgr)

	po_mgr = PurchaseOrderManager.new()
	po_mgr.name = "PurchaseOrderManager"
	add_child(po_mgr)
	po_mgr.bind_managers(inv_mgr, sup_mgr)

	del_mgr = DeliveryManager.new()
	del_mgr.name = "DeliveryManager"
	add_child(del_mgr)
	del_mgr.bind_po_manager(po_mgr)

	recv_mgr = GoodsReceivingManager.new()
	recv_mgr.name = "GoodsReceivingManager"
	add_child(recv_mgr)
	recv_mgr.bind_managers(inv_mgr, po_mgr, del_mgr)

	so_mgr = PharmacyServiceOrderManager.new()
	so_mgr.name = "PharmacyServiceOrderManager"
	add_child(so_mgr)
	so_mgr.bind_managers(inv_mgr)

	stats_mgr = PharmacyStatisticsManager.new()
	stats_mgr.name = "PharmacyStatisticsManager"
	add_child(stats_mgr)
	stats_mgr.bind_managers(inv_mgr, po_mgr, del_mgr, recv_mgr, so_mgr)

	# Forward key state changes
	inv_mgr.inventory_changed.connect(func(_id: String) -> void: pharmacy_state_changed.emit())
	inv_mgr.pharmacy_notice.connect(func(msg: String) -> void: pharmacy_notice.emit(msg))
	del_mgr.delivery_arrived.connect(func(del: Dictionary) -> void:
		pharmacy_notice.emit("Delivery %s from %s arrived at Pharmacy Receiving!" % [str(del["delivery_id"]), str(del["supplier_name"])])
		pharmacy_state_changed.emit()
	)
	recv_mgr.goods_received.connect(func(_d: String, _p: String, _u: int) -> void: pharmacy_state_changed.emit())
	so_mgr.service_order_updated.connect(func(_o: PharmacyServiceOrderData) -> void: pharmacy_state_changed.emit())

	if has_node("/root/TimeManager"):
		TimeManager.minute_changed.connect(_on_minute_changed)


func bind_world_managers(emp_mgr: EmployeeManager, rec_mgr: ReceptionManager, cons_mgr: ConsultationManager = null) -> void:
	_emp_mgr = emp_mgr
	_rec_mgr = rec_mgr
	_cons_mgr = cons_mgr
	so_mgr.bind_managers(inv_mgr, emp_mgr, rec_mgr)

	# Automatically generate a fictional pharmacy service order when a Phase 4 consultation completes with a pharmacy/care pack outcome
	if _cons_mgr != null and _cons_mgr.has_signal("encounter_completed"):
		if not _cons_mgr.encounter_completed.is_connected(_on_consultation_completed):
			_cons_mgr.encounter_completed.connect(_on_consultation_completed)


func _on_consultation_completed(enc: ConsultationData) -> void:
	if enc == null or enc.visit_id.is_empty():
		return
	var starter := inv_mgr.get_item("PHR-000001")
	if starter == null:
		return
	var pname := enc.patient_id
	if _rec_mgr != null and _rec_mgr.directory_mgr != null:
		var prof: PatientProfileData = _rec_mgr.directory_mgr.get_profile(enc.patient_id)
		if prof != null:
			pname = prof.display_name
	var res := so_mgr.create_service_order(enc.patient_id, pname, enc.visit_id, [{"item_id": "PHR-000001", "quantity": 1}], enc.encounter_id)
	if res["ok"]:
		pharmacy_notice.emit("New Pharmacy Service Order %s created for %s." % [(res["order"] as PharmacyServiceOrderData).service_order_id, pname])


func _on_minute_changed(day: int, minute: int) -> void:
	del_mgr.update_time_tick(day, minute)


func ensure_initialized() -> void:
	if inv_mgr.get_all_items().is_empty():
		inv_mgr.initialize_starter_catalog(true)


func create_and_dispatch_po(supplier_id: String, lines: Array[Dictionary]) -> Dictionary:
	var po_res := po_mgr.create_purchase_order(supplier_id, lines, true)
	if not po_res["ok"]:
		return po_res
	var po: PurchaseOrderData = po_res["po"]
	var del_res := del_mgr.schedule_delivery_for_po(po)
	if not del_res["ok"]:
		return del_res
	pharmacy_state_changed.emit()
	return {"ok": true, "error": "", "po": po, "delivery": del_res["delivery"]}


func clear_all() -> void:
	inv_mgr.clear_all()
	sup_mgr.register_default_suppliers()
	po_mgr.clear_all()
	del_mgr.clear_all()
	recv_mgr.total_units_received = 0
	so_mgr.clear_all()
	pharmacy_state_changed.emit()


func save_all_pharmacy_data() -> bool:
	var ok := inv_mgr.save_inventory_files()
	ok = inv_mgr._write_json("suppliers.json", sup_mgr.serialize()) and ok
	ok = inv_mgr._write_json("purchase_orders.json", po_mgr.serialize()) and ok
	ok = inv_mgr._write_json("deliveries.json", del_mgr.serialize()) and ok
	ok = inv_mgr._write_json("pharmacy_service_orders.json", so_mgr.serialize()) and ok
	ok = inv_mgr._write_json("pharmacy_statistics.json", stats_mgr.serialize()) and ok
	return ok


func load_all_pharmacy_data() -> bool:
	if not inv_mgr.load_inventory_files():
		ensure_initialized()
		return false
	sup_mgr.deserialize(inv_mgr._read_json("suppliers.json"))
	po_mgr.deserialize(inv_mgr._read_json("purchase_orders.json"))
	del_mgr.deserialize(inv_mgr._read_json("deliveries.json"))
	so_mgr.deserialize(inv_mgr._read_json("pharmacy_service_orders.json"))
	inv_mgr.recalculate_all_balances()
	pharmacy_state_changed.emit()
	return true
