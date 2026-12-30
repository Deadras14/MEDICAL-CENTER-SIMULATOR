class_name LaboratoryOrderManager
extends Node
## Manages fictional Laboratory service orders (LAB-000001+), workstation reservations,
## technician assignment, Phase 6 InventoryManager stock reservations/deductions, and fictional results.

signal laboratory_order_updated(order: LaboratoryOrderData)
signal laboratory_notice(message: String)

const LAB_SERVICES: Dictionary = {
	"LAB-GENERAL": {"name": "General Laboratory Service", "sku": "PHR-000006", "fee": 250},
	"LAB-BASIC": {"name": "Basic Diagnostic Lab Support", "sku": "PHR-000006", "fee": 220},
	"LAB-FOLLOWUP": {"name": "Follow-Up Laboratory Service", "sku": "PHR-000008", "fee": 180},
	"LAB-SUPPORT": {"name": "Laboratory Support Service", "sku": "PHR-000004", "fee": 200},
}

var workstation_mgr: LaboratoryWorkstationManager = null
var result_mgr: DiagnosticResultManager = null
var stats_mgr: LaboratoryStatisticsManager = null
var _emp_mgr: EmployeeManager = null
var _rec_mgr: ReceptionManager = null
var _inv_mgr: InventoryManager = null

var _orders: Dictionary = {} # order_id -> LaboratoryOrderData
var next_order_number: int = 1


func bind_managers(ws_mgr: LaboratoryWorkstationManager, res_mgr: DiagnosticResultManager, st_mgr: LaboratoryStatisticsManager, emp_mgr: EmployeeManager, rec_mgr: ReceptionManager, inv_mgr: InventoryManager) -> void:
	workstation_mgr = ws_mgr
	result_mgr = res_mgr
	stats_mgr = st_mgr
	_emp_mgr = emp_mgr
	_rec_mgr = rec_mgr
	_inv_mgr = inv_mgr
	if _inv_mgr != null and _inv_mgr.location_mgr != null:
		_inv_mgr.location_mgr.register_location("LAB-STORAGE-01", "Laboratory Storage Fridge", InventoryItemData.StorageClass.COLD_STORAGE, 180, "LaboratoryRoom")
		_inv_mgr.location_mgr.register_location("LAB-DRAWER-01", "Laboratory Prep Drawer", InventoryItemData.StorageClass.DRAWER_STORAGE, 150, "LaboratoryRoom")


func create_order(patient_id: String, patient_name: String, visit_id: String, service_id: String = "LAB-GENERAL", encounter_id: String = "") -> Dictionary:
	if patient_id.strip_edges().is_empty() or visit_id.strip_edges().is_empty():
		return {"ok": false, "error": "Laboratory order requires valid patient_id and visit_id."}
	if not LAB_SERVICES.has(service_id):
		return {"ok": false, "error": "Unknown laboratory service category: %s" % service_id}

	# Prevent duplicate active lab order for same visit & service
	for oid in _orders:
		var existing: LaboratoryOrderData = _orders[oid]
		if existing.visit_id == visit_id and existing.service_id == service_id and existing.is_active():
			return {"ok": false, "error": "Active laboratory order already exists for visit %s (%s)." % [visit_id, existing.order_id]}

	var spec: Dictionary = LAB_SERVICES[service_id]
	var new_id := "LAB-%06d" % next_order_number
	next_order_number += 1

	var o := LaboratoryOrderData.new()
	o.order_id = new_id
	o.patient_id = patient_id
	o.patient_name = patient_name
	o.visit_id = visit_id
	o.encounter_id = encounter_id
	o.service_id = service_id
	o.service_name = str(spec["name"])
	o.supply_sku = str(spec["sku"])
	o.state = LaboratoryOrderData.OrderState.QUEUED
	o.created_day = TimeManager.current_day if has_node("/root/TimeManager") else 1
	o.created_minute = TimeManager.current_minute if has_node("/root/TimeManager") else 480

	_orders[new_id] = o
	if stats_mgr != null:
		stats_mgr.record_order_created()
	laboratory_order_updated.emit(o)
	return {"ok": true, "error": "", "order": o}


func assign_technician(order_id: String) -> Dictionary:
	var o := get_order(order_id)
	if o == null or not o.is_active():
		return {"ok": false, "error": "Active laboratory order not found."}
	if _emp_mgr == null:
		return {"ok": false, "error": "NO QUALIFIED TECHNICIAN AVAILABLE"}

	var chosen: EmployeeData = null
	for emp in _emp_mgr.get_all_employees(false):
		if emp.role_id == "lab_technician" and emp.is_available_for_work() and emp.current_task_id.is_empty():
			chosen = emp
			break
	if chosen == null:
		laboratory_notice.emit("NO QUALIFIED TECHNICIAN AVAILABLE for %s" % order_id)
		return {"ok": false, "error": "NO QUALIFIED TECHNICIAN AVAILABLE"}

	var task: Dictionary = _emp_mgr.task_mgr.create_task("LABORATORY_SERVICE", "lab_technician", Vector3.ZERO, "LAB-ROOM-01", 2, order_id)
	var ares: Dictionary = _emp_mgr.task_mgr.assign_task(str(task["task_id"]), chosen)
	if not bool(ares.get("ok", false)):
		return {"ok": false, "error": str(ares.get("error", "Failed to assign technician."))}

	o.technician_id = chosen.employee_id
	o.task_id = str(task["task_id"])
	o.state = LaboratoryOrderData.OrderState.ASSIGNED
	laboratory_order_updated.emit(o)
	return {"ok": true, "error": "", "technician": chosen}


func prepare_and_reserve(order_id: String, preferred_ws_id: String = "") -> Dictionary:
	var o := get_order(order_id)
	if o == null or not o.is_active():
		return {"ok": false, "error": "Active laboratory order not found."}
	if o.technician_id.is_empty():
		return {"ok": false, "error": "Assign a laboratory technician first."}

	var ws_id := preferred_ws_id if not preferred_ws_id.is_empty() else (workstation_mgr.find_available_station(o.service_id) if workstation_mgr != null else "")
	if ws_id.is_empty():
		return {"ok": false, "error": "No available laboratory workstation."}
	var wres := workstation_mgr.reserve_station(ws_id, order_id, o.technician_id)
	if not bool(wres.get("ok", false)):
		return wres

	# Reserve fictional lab supply via Phase 6 InventoryManager
	if _inv_mgr != null and not o.supply_sku.is_empty() and o.supply_allocations.is_empty():
		var sres := _inv_mgr.reserve_stock(o.supply_sku, 1, order_id)
		if not bool(sres.get("ok", false)):
			workstation_mgr.release_station(ws_id, order_id)
			return {"ok": false, "error": "Insufficient laboratory supply (%s): %s" % [o.supply_sku, str(sres.get("error", ""))]}
		var allocs: Variant = sres.get("allocations", [])
		o.supply_allocations = allocs if allocs is Array else []

	o.workstation_id = ws_id
	o.state = LaboratoryOrderData.OrderState.READY
	laboratory_order_updated.emit(o)
	return {"ok": true, "error": "", "workstation_id": ws_id}


func start_service(order_id: String) -> Dictionary:
	var o := get_order(order_id)
	if o == null or o.state != LaboratoryOrderData.OrderState.READY:
		return {"ok": false, "error": "Laboratory order must be READY to start."}
	if workstation_mgr != null:
		workstation_mgr.mark_in_use(o.workstation_id, order_id)
	if _emp_mgr != null and not o.task_id.is_empty():
		_emp_mgr.task_mgr.set_task_in_progress(o.task_id)
	o.state = LaboratoryOrderData.OrderState.IN_PROGRESS
	o.progress_pct = 0.0
	laboratory_order_updated.emit(o)
	return {"ok": true, "error": ""}


func advance_progress(order_id: String, step_pct: float = 25.0) -> Dictionary:
	var o := get_order(order_id)
	if o == null or o.state != LaboratoryOrderData.OrderState.IN_PROGRESS:
		return {"ok": false, "error": "Laboratory order is not IN_PROGRESS."}
	o.progress_pct = clampf(o.progress_pct + step_pct, 0.0, 100.0)
	if o.progress_pct >= 100.0:
		o.state = LaboratoryOrderData.OrderState.RESULT_PENDING
	laboratory_order_updated.emit(o)
	return {"ok": true, "progress_pct": o.progress_pct}


func complete_order(order_id: String) -> Dictionary:
	var o := get_order(order_id)
	if o == null:
		return {"ok": false, "error": "Laboratory order not found."}
	if o.state == LaboratoryOrderData.OrderState.COMPLETED:
		return {"ok": false, "error": "Laboratory order already completed."}
	if o.state == LaboratoryOrderData.OrderState.CANCELLED:
		return {"ok": false, "error": "Cannot complete a cancelled laboratory order."}
	if o.state not in [LaboratoryOrderData.OrderState.IN_PROGRESS, LaboratoryOrderData.OrderState.RESULT_PENDING, LaboratoryOrderData.OrderState.RESULT_RECORDED]:
		return {"ok": false, "error": "Laboratory order must be in progress before completion."}

	# Deduct reserved supply exactly once
	if _inv_mgr != null and not o.supply_deducted and not o.supply_allocations.is_empty():
		var dres := _inv_mgr.deduct_reserved_stock(o.supply_sku, o.supply_allocations, o.order_id, o.technician_id if not o.technician_id.is_empty() else "PLAYER")
		o.supply_deducted = true
		o.supply_allocations = []
		if stats_mgr != null:
			stats_mgr.record_supply_consumed(int(dres.get("deducted", 0)))

	# Generate fictional administrative result-status record
	var res_obj: DiagnosticResultData = null
	if result_mgr != null:
		var rres := result_mgr.create_result(o.order_id, o.patient_id, o.patient_name, o.visit_id, "laboratory", o.service_id, o.service_name, o.technician_id)
		if bool(rres.get("ok", false)):
			res_obj = rres["result"] as DiagnosticResultData
			o.result_id = res_obj.result_id

	# Release workstation & technician
	if workstation_mgr != null and not o.workstation_id.is_empty():
		workstation_mgr.release_station(o.workstation_id, o.order_id)
	if _emp_mgr != null and not o.technician_id.is_empty():
		var emp := _emp_mgr.get_employee(o.technician_id)
		if not o.task_id.is_empty():
			_emp_mgr.task_mgr.complete_task(o.task_id, emp)
		if emp != null and _emp_mgr.performance_mgr != null:
			_emp_mgr.performance_mgr.record_task_completed(emp, 20)

	# Sync linked Phase 3 visit cleanly
	if _rec_mgr != null and _rec_mgr.visit_mgr != null and not o.visit_id.is_empty():
		var v := _rec_mgr.visit_mgr.get_visit(o.visit_id)
		if v != null and v.status not in [PatientVisitData.VisitStatus.COMPLETED, PatientVisitData.VisitStatus.DEPARTED]:
			if v.status == PatientVisitData.VisitStatus.WAITING:
				_rec_mgr.visit_mgr.transition_visit(o.visit_id, PatientVisitData.VisitStatus.CALLED)
			if v.status == PatientVisitData.VisitStatus.CALLED:
				_rec_mgr.visit_mgr.transition_visit(o.visit_id, PatientVisitData.VisitStatus.IN_SERVICE)
			if v.status == PatientVisitData.VisitStatus.IN_SERVICE:
				_rec_mgr.visit_mgr.transition_visit(o.visit_id, PatientVisitData.VisitStatus.COMPLETED)

	o.progress_pct = 100.0
	o.completion_minute = TimeManager.current_minute if has_node("/root/TimeManager") else 500
	o.state = LaboratoryOrderData.OrderState.COMPLETED
	if stats_mgr != null:
		var spec: Dictionary = LAB_SERVICES.get(o.service_id, {"fee": 250})
		stats_mgr.record_order_completed(o.order_id, int(spec.get("fee", 250)))
	laboratory_order_updated.emit(o)
	return {"ok": true, "error": "", "order": o, "result": res_obj}


func cancel_order(order_id: String) -> Dictionary:
	var o := get_order(order_id)
	if o == null or not o.is_active():
		return {"ok": false, "error": "Active laboratory order not found."}
	if _inv_mgr != null and not o.supply_deducted and not o.supply_allocations.is_empty():
		_inv_mgr.release_reserved_stock(o.supply_sku, o.supply_allocations, o.order_id)
		o.supply_allocations = []
	if workstation_mgr != null and not o.workstation_id.is_empty():
		workstation_mgr.release_station(o.workstation_id, o.order_id)
	if _emp_mgr != null and not o.technician_id.is_empty():
		var emp := _emp_mgr.get_employee(o.technician_id)
		if not o.task_id.is_empty():
			_emp_mgr.task_mgr.cancel_task(o.task_id, emp)
	o.state = LaboratoryOrderData.OrderState.CANCELLED
	if stats_mgr != null:
		stats_mgr.record_order_cancelled()
	laboratory_order_updated.emit(o)
	return {"ok": true, "error": ""}


func get_order(order_id: String) -> LaboratoryOrderData:
	return _orders.get(order_id, null) as LaboratoryOrderData


func get_all_orders() -> Array[LaboratoryOrderData]:
	var out: Array[LaboratoryOrderData] = []
	var keys := _orders.keys()
	keys.sort()
	for k in keys:
		out.append(_orders[k] as LaboratoryOrderData)
	return out


func to_dict() -> Dictionary:
	var rows: Array = []
	for o in get_all_orders():
		rows.append(o.to_dict())
	return {"next_order_number": next_order_number, "orders": rows}


func load_from_dict(d: Dictionary) -> void:
	_orders.clear()
	next_order_number = maxi(1, int(d.get("next_order_number", 1)))
	var rows: Variant = d.get("orders", [])
	if rows is Array:
		for raw in rows:
			if raw is Dictionary:
				var o := LaboratoryOrderData.from_dict(raw)
				if not o.order_id.is_empty():
					# Safe recovery: never auto-complete interrupted active orders
					if o.state in [LaboratoryOrderData.OrderState.IN_PROGRESS, LaboratoryOrderData.OrderState.RESULT_PENDING]:
						o.state = LaboratoryOrderData.OrderState.READY
					_orders[o.order_id] = o


func clear_all() -> void:
	_orders.clear()
	next_order_number = 1
