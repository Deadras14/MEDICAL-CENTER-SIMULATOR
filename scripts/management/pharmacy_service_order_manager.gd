class_name PharmacyServiceOrderManager
extends Node
## Manages fictional pharmacy service orders (PSO-000001+) linked to patient visits & pharmacist staff tasks.
## Handles stock reservation during preparation, partial/full fulfillment, handover deduction, and cancellation release.

signal service_order_created(order: PharmacyServiceOrderData)
signal service_order_updated(order: PharmacyServiceOrderData)
signal service_order_completed(order: PharmacyServiceOrderData)

var _orders: Dictionary = {} # service_order_id -> PharmacyServiceOrderData
var next_order_number: int = 1

var _inv_mgr: InventoryManager = null
var _emp_mgr: EmployeeManager = null
var _rec_mgr: ReceptionManager = null


func bind_managers(inv_mgr: InventoryManager, emp_mgr: EmployeeManager = null, rec_mgr: ReceptionManager = null) -> void:
	_inv_mgr = inv_mgr
	_emp_mgr = emp_mgr
	_rec_mgr = rec_mgr


func create_service_order(
	patient_id: String,
	patient_name: String,
	visit_id: String,
	requested_items: Array[Dictionary],
	encounter_id: String = ""
) -> Dictionary:
	if _inv_mgr == null:
		return {"ok": false, "error": "PharmacyServiceOrderManager not bound."}
	if patient_id.is_empty() or visit_id.is_empty():
		return {"ok": false, "error": "Valid patient_id and visit_id are required."}
	if requested_items.is_empty():
		return {"ok": false, "error": "Service order requires at least one fictional inventory item."}

	# Prevent duplicate active service order for the same visit
	for existing in _orders.values():
		var eo := existing as PharmacyServiceOrderData
		if eo.visit_id == visit_id and eo.is_active():
			return {"ok": false, "error": "Active pharmacy service order already exists for visit %s." % visit_id}

	var normalized: Array[Dictionary] = []
	for raw in requested_items:
		var iid := str(raw.get("item_id", ""))
		var qty := int(raw.get("quantity", 0))
		var item := _inv_mgr.get_item(iid)
		if item == null or not item.is_active:
			return {"ok": false, "error": "Unknown or inactive inventory item: %s" % iid}
		if qty <= 0:
			return {"ok": false, "error": "Requested quantity must be positive for %s." % iid}
		normalized.append({
			"item_id": iid,
			"quantity": qty,
			"reserved": 0,
			"fulfilled": 0,
			"allocations": [],
		})

	var order := PharmacyServiceOrderData.new()
	order.service_order_id = "PSO-%06d" % next_order_number
	next_order_number += 1
	order.patient_id = patient_id
	order.patient_name = patient_name
	order.visit_id = visit_id
	order.encounter_id = encounter_id
	order.items = normalized
	order.created_day = TimeManager.current_day if has_node("/root/TimeManager") else 1
	order.created_minute = TimeManager.current_minute if has_node("/root/TimeManager") else 480
	order.status = PharmacyServiceOrderData.OrderStatus.QUEUED

	_orders[order.service_order_id] = order
	service_order_created.emit(order)
	return {"ok": true, "error": "", "order": order}


func assign_pharmacist(order_id: String) -> Dictionary:
	var order := get_order(order_id)
	if order == null:
		return {"ok": false, "error": "Service order not found."}
	if not order.is_active():
		return {"ok": false, "error": "Order %s is not active." % order_id}
	if _emp_mgr == null:
		return {"ok": false, "error": "NO PHARMACIST AVAILABLE"}

	var pharmacist: EmployeeData = null
	for e in _emp_mgr.get_all_employees(false):
		if e.role_id == "pharmacist" and e.is_available_for_work() and e.current_task_id.is_empty():
			pharmacist = e
			break

	if pharmacist == null:
		return {"ok": false, "error": "NO PHARMACIST AVAILABLE"}

	# Reserve pharmacy workstation if available
	if _emp_mgr.workstation_mgr != null:
		_emp_mgr.workstation_mgr.assign_employee("PharmacyCounter_01", pharmacist, int(GameManager.current_stage) if has_node("/root/GameManager") else 1)

	# Create and assign staff task in EmployeeTaskManager
	var task := _emp_mgr.task_mgr.create_task("PHARMACY_DISPENSE", "pharmacist", Vector3(2.0, 0.05, -4.6), "PharmacyCounter_01", 2, order_id)
	var ares := _emp_mgr.task_mgr.assign_task(str(task["task_id"]), pharmacist)
	if not ares["ok"]:
		return ares

	order.assigned_pharmacist_id = pharmacist.employee_id
	order.task_id = str(task["task_id"])
	order.status = PharmacyServiceOrderData.OrderStatus.ASSIGNED
	service_order_updated.emit(order)
	return {"ok": true, "error": "", "order": order, "pharmacist": pharmacist, "task": task}


func prepare_order(order_id: String, allow_partial: bool = false, actor: String = "PLAYER") -> Dictionary:
	var order := get_order(order_id)
	if order == null:
		return {"ok": false, "error": "Service order not found."}
	if order.status in [PharmacyServiceOrderData.OrderStatus.COMPLETED, PharmacyServiceOrderData.OrderStatus.HANDED_OVER, PharmacyServiceOrderData.OrderStatus.CANCELLED]:
		return {"ok": false, "error": "Order %s is already %s." % [order_id, order.get_status_label()]}
	if order.status == PharmacyServiceOrderData.OrderStatus.READY_FOR_PICKUP:
		return {"ok": true, "error": "", "order": order, "partial": false}

	# Check availability first if partial is disallowed
	if not allow_partial:
		for l in order.items:
			var iid := str(l["item_id"])
			var need := int(l["quantity"]) - int(l["reserved"])
			if need <= 0:
				continue
			var item := _inv_mgr.get_item(iid)
			if item == null or item.get_available_stock() < need:
				var have := item.get_available_stock() if item != null else 0
				return {"ok": false, "error": "Insufficient valid stock for %s (need %d, available %d)." % [iid, need, have]}

	var any_reserved := false
	var any_short := false
	var reserved_rollback: Array[Dictionary] = []

	for l in order.items:
		var iid := str(l["item_id"])
		var need := int(l["quantity"]) - int(l["reserved"])
		if need <= 0:
			continue
		var item := _inv_mgr.get_item(iid)
		var avail := item.get_available_stock() if item != null else 0
		var take := mini(need, avail) if allow_partial else need
		if take <= 0:
			any_short = true
			continue
		var r := _inv_mgr.reserve_stock(iid, take, order_id, actor)
		if not r["ok"]:
			# Roll back earlier lines if strict full mode failed mid-way
			for rb in reserved_rollback:
				_inv_mgr.release_reserved_stock(str(rb["item_id"]), rb["allocations"], order_id, actor)
			return r
		l["reserved"] = int(l["reserved"]) + take
		var allocs: Array = l["allocations"]
		allocs.append_array(r["allocations"])
		reserved_rollback.append({"item_id": iid, "allocations": r["allocations"]})
		any_reserved = true
		if int(l["reserved"]) < int(l["quantity"]):
			any_short = true

	if not any_reserved:
		order.status = PharmacyServiceOrderData.OrderStatus.UNAVAILABLE
		service_order_updated.emit(order)
		return {"ok": false, "error": "No eligible stock available to prepare %s." % order_id}

	order.status = PharmacyServiceOrderData.OrderStatus.PARTIALLY_FULFILLED if any_short else PharmacyServiceOrderData.OrderStatus.READY_FOR_PICKUP
	if _emp_mgr != null and not order.task_id.is_empty():
		_emp_mgr.task_mgr.set_task_in_progress(order.task_id)
	service_order_updated.emit(order)
	return {"ok": true, "error": "", "order": order, "partial": any_short}


func complete_handover(order_id: String, actor: String = "PLAYER") -> Dictionary:
	var order := get_order(order_id)
	if order == null:
		return {"ok": false, "error": "Service order not found."}
	if order.handover_confirmed or order.status in [PharmacyServiceOrderData.OrderStatus.COMPLETED, PharmacyServiceOrderData.OrderStatus.HANDED_OVER]:
		return {"ok": false, "error": "Order %s has already been handed over (duplicate blocked)." % order_id}
	if order.status not in [PharmacyServiceOrderData.OrderStatus.READY_FOR_PICKUP, PharmacyServiceOrderData.OrderStatus.PARTIALLY_FULFILLED]:
		return {"ok": false, "error": "Order %s must be prepared before handover (current: %s)." % [order_id, order.get_status_label()]}

	var total_value := 0
	var total_units := 0
	for l in order.items:
		var iid := str(l["item_id"])
		var allocs: Array = l["allocations"]
		if allocs.is_empty():
			continue
		var d := _inv_mgr.deduct_reserved_stock(iid, allocs, order_id, actor)
		var ded := int(d.get("deducted", 0))
		l["fulfilled"] = int(l["fulfilled"]) + ded
		l["reserved"] = 0
		l["allocations"] = []
		total_units += ded
		var item := _inv_mgr.get_item(iid)
		if item != null:
			total_value += ded * item.selling_value_php

	order.handover_confirmed = true
	order.completed_day = TimeManager.current_day if has_node("/root/TimeManager") else 1
	order.completed_minute = TimeManager.current_minute if has_node("/root/TimeManager") else 480
	order.status = PharmacyServiceOrderData.OrderStatus.COMPLETED

	# Complete assigned pharmacist task & award XP
	if _emp_mgr != null and not order.assigned_pharmacist_id.is_empty():
		var ph := _emp_mgr.get_employee(order.assigned_pharmacist_id)
		if not order.task_id.is_empty():
			_emp_mgr.task_mgr.complete_task(order.task_id, ph)
		if ph != null and _emp_mgr.performance_mgr != null:
			_emp_mgr.performance_mgr.record_task_completed(ph, 20)

	# Sync visit record through valid Phase 3 visit transitions if ReceptionManager / PatientVisitManager is bound
	if _rec_mgr != null and _rec_mgr.visit_mgr != null and not order.visit_id.is_empty():
		var v := _rec_mgr.visit_mgr.get_visit(order.visit_id)
		if v != null and v.status != PatientVisitData.VisitStatus.COMPLETED and v.status != PatientVisitData.VisitStatus.DEPARTED:
			if v.status == PatientVisitData.VisitStatus.WAITING:
				_rec_mgr.visit_mgr.transition_visit(order.visit_id, PatientVisitData.VisitStatus.CALLED)
			if v.status == PatientVisitData.VisitStatus.CALLED:
				_rec_mgr.visit_mgr.transition_visit(order.visit_id, PatientVisitData.VisitStatus.IN_SERVICE)
			if v.status == PatientVisitData.VisitStatus.IN_SERVICE:
				_rec_mgr.visit_mgr.transition_visit(order.visit_id, PatientVisitData.VisitStatus.COMPLETED)

	_inv_mgr.pharmacy_order_fulfilled.emit(order_id, total_value)
	service_order_completed.emit(order)
	service_order_updated.emit(order)
	return {"ok": true, "error": "", "order": order, "units_fulfilled": total_units, "value_php": total_value}


func cancel_order(order_id: String, actor: String = "PLAYER") -> Dictionary:
	var order := get_order(order_id)
	if order == null:
		return {"ok": false, "error": "Service order not found."}
	if order.status in [PharmacyServiceOrderData.OrderStatus.COMPLETED, PharmacyServiceOrderData.OrderStatus.HANDED_OVER, PharmacyServiceOrderData.OrderStatus.CANCELLED]:
		return {"ok": false, "error": "Cannot cancel order in state %s." % order.get_status_label()}

	var released_total := 0
	for l in order.items:
		var iid := str(l["item_id"])
		var allocs: Array = l["allocations"]
		if not allocs.is_empty():
			var r := _inv_mgr.release_reserved_stock(iid, allocs, order_id, actor)
			released_total += int(r.get("released", 0))
		l["reserved"] = 0
		l["allocations"] = []

	if _emp_mgr != null and not order.task_id.is_empty():
		var ph := _emp_mgr.get_employee(order.assigned_pharmacist_id) if not order.assigned_pharmacist_id.is_empty() else null
		_emp_mgr.task_mgr.cancel_task(order.task_id, ph)

	order.status = PharmacyServiceOrderData.OrderStatus.CANCELLED
	service_order_updated.emit(order)
	return {"ok": true, "error": "", "order": order, "released_units": released_total}


func get_order(order_id: String) -> PharmacyServiceOrderData:
	return _orders.get(order_id, null) as PharmacyServiceOrderData


func get_all_orders() -> Array[PharmacyServiceOrderData]:
	var out: Array[PharmacyServiceOrderData] = []
	var keys := _orders.keys()
	keys.sort()
	for k in keys:
		out.append(_orders[k] as PharmacyServiceOrderData)
	return out


func get_pending_order_count() -> int:
	var c := 0
	for o in _orders.values():
		if (o as PharmacyServiceOrderData).is_active():
			c += 1
	return c


func get_completed_order_count() -> int:
	var c := 0
	for o in _orders.values():
		if (o as PharmacyServiceOrderData).status == PharmacyServiceOrderData.OrderStatus.COMPLETED:
			c += 1
	return c


func clear_all() -> void:
	_orders.clear()
	next_order_number = 1


func serialize() -> Dictionary:
	var arr: Array = []
	for o in get_all_orders():
		arr.append(o.to_dict())
	return {"schema_version": 1, "next_order_number": next_order_number, "orders": arr}


func deserialize(d: Dictionary) -> void:
	clear_all()
	next_order_number = maxi(1, int(d.get("next_order_number", 1)))
	var arr: Variant = d.get("orders", [])
	if typeof(arr) == TYPE_ARRAY:
		for raw in arr:
			if typeof(raw) == TYPE_DICTIONARY:
				var o := PharmacyServiceOrderData.from_dict(raw as Dictionary)
				if not o.service_order_id.is_empty():
					_orders[o.service_order_id] = o
