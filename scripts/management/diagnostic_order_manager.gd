class_name DiagnosticOrderManager
extends Node
## Authoritative Phase 8 coordinator for Diagnostic service orders (DIA-000001+), shared
## EquipmentManager, LaboratoryOrderManager, LaboratoryWorkstationManager, DiagnosticResultManager,
## DiagnosticMaintenanceManager, statistics, and unified offline persistence/recovery.

signal diagnostic_order_updated(order: DiagnosticOrderData)
signal diagnostic_notice(message: String)

const SAVE_DIR: String = "user://medical_center_data/"

const DIAG_SERVICES: Dictionary = {
	"DIA-MONITOR": {"name": "Basic Patient Monitoring", "equipment_id": "EQ-MONITOR-01", "sku": "PHR-000008", "fee": 250, "stage": 1, "role": "diagnostic_technician"},
	"DIA-ECG": {"name": "ECG Diagnostic Station", "equipment_id": "EQ-ECG-01", "sku": "PHR-000008", "fee": 350, "stage": 1, "role": "diagnostic_technician"},
	"DIA-ULTRASOUND": {"name": "Ultrasound Service", "equipment_id": "EQ-ULTRASOUND-01", "sku": "PHR-000008", "fee": 600, "stage": 3, "role": "diagnostic_technician"},
	"DIA-XRAY": {"name": "X-Ray Diagnostic Service", "equipment_id": "EQ-XRAY-01", "sku": "PHR-000008", "fee": 550, "stage": 4, "role": "radiology_technician"},
	"DIA-CT": {"name": "CT Imaging Service", "equipment_id": "EQ-CT-01", "sku": "PHR-000008", "fee": 1400, "stage": 5, "role": "radiology_technician"},
}

var equipment_mgr: EquipmentManager
var workstation_mgr: LaboratoryWorkstationManager
var result_mgr: DiagnosticResultManager
var maintenance_mgr: DiagnosticMaintenanceManager
var lab_order_mgr: LaboratoryOrderManager
var lab_stats_mgr: LaboratoryStatisticsManager
var diag_stats_mgr: DiagnosticStatisticsManager

var _emp_mgr: EmployeeManager = null
var _rec_mgr: ReceptionManager = null
var _inv_mgr: InventoryManager = null

var _orders: Dictionary = {} # order_id -> DiagnosticOrderData
var next_order_number: int = 1
var data_dir_override: String = SAVE_DIR
var save_errors: int = 0


func _ready() -> void:
	equipment_mgr = EquipmentManager.new()
	equipment_mgr.name = "EquipmentManager"
	add_child(equipment_mgr)

	workstation_mgr = LaboratoryWorkstationManager.new()
	workstation_mgr.name = "LaboratoryWorkstationManager"
	add_child(workstation_mgr)

	result_mgr = DiagnosticResultManager.new()
	result_mgr.name = "DiagnosticResultManager"
	add_child(result_mgr)

	maintenance_mgr = DiagnosticMaintenanceManager.new()
	maintenance_mgr.name = "DiagnosticMaintenanceManager"
	add_child(maintenance_mgr)

	lab_stats_mgr = LaboratoryStatisticsManager.new()
	lab_stats_mgr.name = "LaboratoryStatisticsManager"
	add_child(lab_stats_mgr)

	diag_stats_mgr = DiagnosticStatisticsManager.new()
	diag_stats_mgr.name = "DiagnosticStatisticsManager"
	add_child(diag_stats_mgr)

	lab_order_mgr = LaboratoryOrderManager.new()
	lab_order_mgr.name = "LaboratoryOrderManager"
	add_child(lab_order_mgr)


func bind_world_managers(emp_mgr: EmployeeManager, rec_mgr: ReceptionManager, inv_mgr: InventoryManager) -> void:
	_emp_mgr = emp_mgr
	_rec_mgr = rec_mgr
	_inv_mgr = inv_mgr
	maintenance_mgr.bind_managers(equipment_mgr, emp_mgr)
	lab_order_mgr.bind_managers(workstation_mgr, result_mgr, lab_stats_mgr, emp_mgr, rec_mgr, inv_mgr)
	if _inv_mgr != null and _inv_mgr.location_mgr != null:
		_inv_mgr.location_mgr.register_location("DIAG-STORAGE-01", "Diagnostic Room Supply Cabinet", InventoryItemData.StorageClass.CABINET, 180, "DiagnosticRoom")


func create_order(patient_id: String, patient_name: String, visit_id: String, service_id: String = "DIA-ECG", encounter_id: String = "", current_stage: int = -1) -> Dictionary:
	if patient_id.strip_edges().is_empty() or visit_id.strip_edges().is_empty():
		return {"ok": false, "error": "Diagnostic order requires valid patient_id and visit_id."}
	if not DIAG_SERVICES.has(service_id):
		return {"ok": false, "error": "Unknown diagnostic service: %s" % service_id}

	var spec: Dictionary = DIAG_SERVICES[service_id]
	var stage := current_stage if current_stage > 0 else (int(GameManager.current_stage) if has_node("/root/GameManager") else 1)
	if stage < int(spec["stage"]):
		return {"ok": false, "error": "FACILITY UPGRADE REQUIRED (Stage %d) for %s." % [int(spec["stage"]), str(spec["name"])]}

	for oid in _orders:
		var existing: DiagnosticOrderData = _orders[oid]
		if existing.visit_id == visit_id and existing.service_id == service_id and existing.is_active():
			return {"ok": false, "error": "Active diagnostic order already exists for visit %s (%s)." % [visit_id, existing.order_id]}

	var new_id := "DIA-%06d" % next_order_number
	next_order_number += 1
	var o := DiagnosticOrderData.new()
	o.order_id = new_id
	o.patient_id = patient_id
	o.patient_name = patient_name
	o.visit_id = visit_id
	o.encounter_id = encounter_id
	o.service_id = service_id
	o.service_name = str(spec["name"])
	o.required_equipment_id = str(spec["equipment_id"])
	o.supply_sku = str(spec["sku"])
	o.state = DiagnosticOrderData.OrderState.QUEUED
	o.created_day = TimeManager.current_day if has_node("/root/TimeManager") else 1
	o.created_minute = TimeManager.current_minute if has_node("/root/TimeManager") else 480

	_orders[new_id] = o
	diag_stats_mgr.record_order_created()
	diagnostic_order_updated.emit(o)
	return {"ok": true, "error": "", "order": o}


func assign_technician(order_id: String) -> Dictionary:
	var o := get_order(order_id)
	if o == null or not o.is_active():
		return {"ok": false, "error": "Active diagnostic order not found."}
	if _emp_mgr == null:
		return {"ok": false, "error": "NO QUALIFIED TECHNICIAN AVAILABLE"}

	var spec: Dictionary = DIAG_SERVICES.get(o.service_id, {"role": "diagnostic_technician"})
	var req_role := str(spec.get("role", "diagnostic_technician"))
	var chosen: EmployeeData = null
	for emp in _emp_mgr.get_all_employees(false):
		if emp.role_id == req_role and emp.is_available_for_work() and emp.current_task_id.is_empty():
			chosen = emp
			break
	if chosen == null:
		diagnostic_notice.emit("NO QUALIFIED TECHNICIAN AVAILABLE for %s" % order_id)
		return {"ok": false, "error": "NO QUALIFIED TECHNICIAN AVAILABLE"}

	var task: Dictionary = _emp_mgr.task_mgr.create_task("DIAGNOSTIC_SERVICE", req_role, Vector3.ZERO, o.room_id, 2, order_id)
	var ares: Dictionary = _emp_mgr.task_mgr.assign_task(str(task["task_id"]), chosen)
	if not bool(ares.get("ok", false)):
		return {"ok": false, "error": str(ares.get("error", "Failed to assign technician."))}

	o.technician_id = chosen.employee_id
	o.task_id = str(task["task_id"])
	o.state = DiagnosticOrderData.OrderState.ASSIGNED
	diagnostic_order_updated.emit(o)
	return {"ok": true, "error": "", "technician": chosen}


func prepare_and_reserve(order_id: String, current_stage: int = -1) -> Dictionary:
	var o := get_order(order_id)
	if o == null or not o.is_active():
		return {"ok": false, "error": "Active diagnostic order not found."}
	if o.technician_id.is_empty():
		return {"ok": false, "error": "Assign a diagnostic technician first."}

	var eres := equipment_mgr.reserve_equipment(o.required_equipment_id, order_id, current_stage)
	if not bool(eres.get("ok", false)):
		return eres

	if _inv_mgr != null and not o.supply_sku.is_empty() and o.supply_allocations.is_empty():
		var sres := _inv_mgr.reserve_stock(o.supply_sku, 1, order_id)
		if not bool(sres.get("ok", false)):
			equipment_mgr.release_equipment(o.required_equipment_id, order_id, false)
			return {"ok": false, "error": "Insufficient diagnostic supply (%s): %s" % [o.supply_sku, str(sres.get("error", ""))]}
		var allocs: Variant = sres.get("allocations", [])
		o.supply_allocations = allocs if allocs is Array else []

	o.state = DiagnosticOrderData.OrderState.READY
	diagnostic_order_updated.emit(o)
	return {"ok": true, "error": ""}


func start_service(order_id: String) -> Dictionary:
	var o := get_order(order_id)
	if o == null or o.state != DiagnosticOrderData.OrderState.READY:
		return {"ok": false, "error": "Diagnostic order must be READY to start."}
	equipment_mgr.mark_in_use(o.required_equipment_id, order_id)
	if _emp_mgr != null and not o.task_id.is_empty():
		_emp_mgr.task_mgr.set_task_in_progress(o.task_id)
	o.state = DiagnosticOrderData.OrderState.IN_PROGRESS
	o.progress_pct = 0.0
	diagnostic_order_updated.emit(o)
	return {"ok": true, "error": ""}


func advance_progress(order_id: String, step_pct: float = 25.0) -> Dictionary:
	var o := get_order(order_id)
	if o == null or o.state != DiagnosticOrderData.OrderState.IN_PROGRESS:
		return {"ok": false, "error": "Diagnostic order is not IN_PROGRESS."}
	o.progress_pct = clampf(o.progress_pct + step_pct, 0.0, 100.0)
	if o.progress_pct >= 100.0:
		o.state = DiagnosticOrderData.OrderState.RESULT_PENDING
	diagnostic_order_updated.emit(o)
	return {"ok": true, "progress_pct": o.progress_pct}


func complete_order(order_id: String) -> Dictionary:
	var o := get_order(order_id)
	if o == null:
		return {"ok": false, "error": "Diagnostic order not found."}
	if o.state == DiagnosticOrderData.OrderState.COMPLETED:
		return {"ok": false, "error": "Diagnostic order already completed."}
	if o.state == DiagnosticOrderData.OrderState.CANCELLED:
		return {"ok": false, "error": "Cannot complete a cancelled diagnostic order."}
	if o.state not in [DiagnosticOrderData.OrderState.IN_PROGRESS, DiagnosticOrderData.OrderState.RESULT_PENDING]:
		return {"ok": false, "error": "Diagnostic order must be in progress before completion."}

	if _inv_mgr != null and not o.supply_deducted and not o.supply_allocations.is_empty():
		var dres := _inv_mgr.deduct_reserved_stock(o.supply_sku, o.supply_allocations, o.order_id, o.technician_id if not o.technician_id.is_empty() else "PLAYER")
		o.supply_deducted = true
		o.supply_allocations = []
		diag_stats_mgr.record_supply_consumed(int(dres.get("deducted", 0)))

	var res_obj: DiagnosticResultData = null
	var rres := result_mgr.create_result(o.order_id, o.patient_id, o.patient_name, o.visit_id, "diagnostic", o.service_id, o.service_name, o.technician_id)
	if bool(rres.get("ok", false)):
		res_obj = rres["result"] as DiagnosticResultData
		o.result_id = res_obj.result_id

	equipment_mgr.release_equipment(o.required_equipment_id, o.order_id, true)
	if _emp_mgr != null and not o.technician_id.is_empty():
		var emp := _emp_mgr.get_employee(o.technician_id)
		if not o.task_id.is_empty():
			_emp_mgr.task_mgr.complete_task(o.task_id, emp)
		if emp != null and _emp_mgr.performance_mgr != null:
			_emp_mgr.performance_mgr.record_task_completed(emp, 25)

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
	o.state = DiagnosticOrderData.OrderState.COMPLETED
	var spec: Dictionary = DIAG_SERVICES.get(o.service_id, {"fee": 350})
	diag_stats_mgr.record_order_completed(o.order_id, int(spec.get("fee", 350)))
	diagnostic_order_updated.emit(o)
	return {"ok": true, "error": "", "order": o, "result": res_obj}


func cancel_order(order_id: String) -> Dictionary:
	var o := get_order(order_id)
	if o == null or not o.is_active():
		return {"ok": false, "error": "Active diagnostic order not found."}
	if _inv_mgr != null and not o.supply_deducted and not o.supply_allocations.is_empty():
		_inv_mgr.release_reserved_stock(o.supply_sku, o.supply_allocations, o.order_id)
		o.supply_allocations = []
	equipment_mgr.release_equipment(o.required_equipment_id, o.order_id, false)
	if _emp_mgr != null and not o.technician_id.is_empty():
		var emp := _emp_mgr.get_employee(o.technician_id)
		if not o.task_id.is_empty():
			_emp_mgr.task_mgr.cancel_task(o.task_id, emp)
	o.state = DiagnosticOrderData.OrderState.CANCELLED
	diag_stats_mgr.record_order_cancelled()
	diagnostic_order_updated.emit(o)
	return {"ok": true, "error": ""}


func get_order(order_id: String) -> DiagnosticOrderData:
	return _orders.get(order_id, null) as DiagnosticOrderData


func get_all_orders() -> Array[DiagnosticOrderData]:
	var out: Array[DiagnosticOrderData] = []
	var keys := _orders.keys()
	keys.sort()
	for k in keys:
		out.append(_orders[k] as DiagnosticOrderData)
	return out


func save_all_phase8_data(dir_override: String = "") -> bool:
	var base := dir_override if not dir_override.is_empty() else data_dir_override
	DirAccess.make_dir_recursive_absolute(base)
	var d_rows: Array = []
	for o in get_all_orders():
		d_rows.append(o.to_dict())

	var ok := true
	ok = _write_json(base + "laboratory_orders.json", {"version": 1, "data": lab_order_mgr.to_dict()}) and ok
	ok = _write_json(base + "diagnostic_orders.json", {"version": 1, "next_order_number": next_order_number, "orders": d_rows}) and ok
	ok = _write_json(base + "diagnostic_results.json", {"version": 1, "data": result_mgr.to_dict()}) and ok
	ok = _write_json(base + "lab_workstations.json", {"version": 1, "workstations": workstation_mgr.to_dict_list()}) and ok
	ok = _write_json(base + "diagnostic_equipment.json", {"version": 1, "equipment": equipment_mgr.to_dict_list()}) and ok
	ok = _write_json(base + "department_maintenance.json", {"version": 1, "data": maintenance_mgr.to_dict()}) and ok
	ok = _write_json(base + "department_statistics.json", {"version": 1, "lab": lab_stats_mgr.to_dict(), "diag": diag_stats_mgr.to_dict()}) and ok
	return ok


func load_all_phase8_data(dir_override: String = "") -> bool:
	var base := dir_override if not dir_override.is_empty() else data_dir_override
	var ws_d := _read_json(base + "lab_workstations.json")
	if not ws_d.is_empty() and ws_d.get("workstations", []) is Array:
		workstation_mgr.load_from_list(ws_d["workstations"] as Array)

	var eq_d := _read_json(base + "diagnostic_equipment.json")
	if not eq_d.is_empty() and eq_d.get("equipment", []) is Array:
		equipment_mgr.load_from_list(eq_d["equipment"] as Array)

	var lo_d := _read_json(base + "laboratory_orders.json")
	if not lo_d.is_empty() and lo_d.get("data", {}) is Dictionary:
		lab_order_mgr.load_from_dict(lo_d["data"] as Dictionary)

	var do_d := _read_json(base + "diagnostic_orders.json")
	if not do_d.is_empty():
		_orders.clear()
		next_order_number = maxi(1, int(do_d.get("next_order_number", 1)))
		var rows: Variant = do_d.get("orders", [])
		if rows is Array:
			for raw in rows:
				if raw is Dictionary:
					var o := DiagnosticOrderData.from_dict(raw)
					if not o.order_id.is_empty():
						if o.state in [DiagnosticOrderData.OrderState.IN_PROGRESS, DiagnosticOrderData.OrderState.RESULT_PENDING]:
							o.state = DiagnosticOrderData.OrderState.READY
						_orders[o.order_id] = o

	var res_d := _read_json(base + "diagnostic_results.json")
	if not res_d.is_empty() and res_d.get("data", {}) is Dictionary:
		result_mgr.load_from_dict(res_d["data"] as Dictionary)

	var mnt_d := _read_json(base + "department_maintenance.json")
	if not mnt_d.is_empty() and mnt_d.get("data", {}) is Dictionary:
		maintenance_mgr.load_from_dict(mnt_d["data"] as Dictionary)

	var st_d := _read_json(base + "department_statistics.json")
	if not st_d.is_empty():
		if st_d.get("lab", {}) is Dictionary:
			lab_stats_mgr.load_from_dict(st_d["lab"] as Dictionary)
		if st_d.get("diag", {}) is Dictionary:
			diag_stats_mgr.load_from_dict(st_d["diag"] as Dictionary)
	return true


func clear_all(stage: int = 1) -> void:
	_orders.clear()
	next_order_number = 1
	equipment_mgr.clear_all(stage)
	workstation_mgr.clear_all()
	result_mgr.clear_all()
	maintenance_mgr.clear_all()
	lab_order_mgr.clear_all()
	lab_stats_mgr.clear_all()
	diag_stats_mgr.clear_all()


func _write_json(path: String, payload: Dictionary) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		save_errors += 1
		return false
	f.store_string(JSON.stringify(payload, "\t"))
	f.close()
	return true


func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	return parsed as Dictionary if parsed is Dictionary else {}
