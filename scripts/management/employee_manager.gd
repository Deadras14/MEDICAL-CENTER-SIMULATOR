class_name EmployeeManager
extends Node
## Master Phase 5 Employee Management coordinator: recruitment, contracts, schedules, attendance,
## workstations, tasks, breaks, performance, payroll, consultation/cleaning integration, and persistence.

signal workforce_updated()
signal employee_terminated(employee_id: String)
signal staff_notice(message: String)

const STAFF_SCENE: PackedScene = preload("res://scenes/characters/staff/staff_character_base.tscn")

@export var staff_config: RHUStaffConfiguration = preload("res://resources/employees/rhu_staff_configuration.tres")

var recruitment_mgr: EmployeeRecruitmentManager = null
var contract_mgr: EmployeeContractManager = null
var schedule_mgr: EmployeeScheduleManager = null
var attendance_mgr: EmployeeAttendanceManager = null
var task_mgr: EmployeeTaskManager = null
var workstation_mgr: StaffWorkstationManager = null
var performance_mgr: EmployeePerformanceManager = null
var break_mgr: EmployeeBreakManager = null
var payroll_mgr: PayrollManager = null
var staffing_mgr: DepartmentStaffingManager = null

var _employees: Dictionary = {} # employee_id -> EmployeeData
var _staff_npcs: Dictionary = {} # employee_id -> StaffCharacterBase
var _consultation_mgr: ConsultationManager = null
var _staff_container: Node3D = null
var data_dir_override: String = ReceptionPersistence.DATA_DIR


func _ready() -> void:
	if staff_config == null:
		staff_config = RHUStaffConfiguration.new()

	recruitment_mgr = EmployeeRecruitmentManager.new(); recruitment_mgr.name = "RecruitmentManager"; add_child(recruitment_mgr)
	contract_mgr = EmployeeContractManager.new(); contract_mgr.name = "ContractManager"; add_child(contract_mgr)
	schedule_mgr = EmployeeScheduleManager.new(); schedule_mgr.name = "ScheduleManager"; add_child(schedule_mgr)
	attendance_mgr = EmployeeAttendanceManager.new(); attendance_mgr.name = "AttendanceManager"; add_child(attendance_mgr)
	task_mgr = EmployeeTaskManager.new(); task_mgr.name = "TaskManager"; add_child(task_mgr)
	workstation_mgr = StaffWorkstationManager.new(); workstation_mgr.name = "WorkstationManager"; add_child(workstation_mgr)
	performance_mgr = EmployeePerformanceManager.new(); performance_mgr.name = "PerformanceManager"; add_child(performance_mgr)
	break_mgr = EmployeeBreakManager.new(); break_mgr.name = "BreakManager"; add_child(break_mgr)
	payroll_mgr = PayrollManager.new(); payroll_mgr.name = "PayrollManager"; add_child(payroll_mgr)
	staffing_mgr = DepartmentStaffingManager.new(); staffing_mgr.name = "DepartmentStaffingManager"; add_child(staffing_mgr)

	_staff_container = Node3D.new()
	_staff_container.name = "ActiveStaffNPCs"
	add_child(_staff_container)

	if has_node("/root/TimeManager"):
		TimeManager.minute_changed.connect(_on_minute_changed)

	recruitment_mgr.generate_candidates(staff_config.default_candidate_pool_size, int(GameManager.current_stage))


func bind_consultation_manager(cmgr: ConsultationManager) -> void:
	_consultation_mgr = cmgr
	if _consultation_mgr != null:
		_consultation_mgr.staff_mgr.bind_employee_manager(self)
		_consultation_mgr.room_mgr.room_state_changed.connect(_on_room_state_changed)


func get_max_capacity() -> int:
	return staff_config.get_capacity_for_stage(int(GameManager.current_stage))


func get_active_workforce_count() -> int:
	var c := 0
	for eid in _employees:
		if (_employees[eid] as EmployeeData).is_employed():
			c += 1
	return c


func get_employee(employee_id: String) -> EmployeeData:
	return _employees.get(employee_id, null) as EmployeeData


func get_all_employees(include_terminated: bool = false) -> Array[EmployeeData]:
	var out: Array[EmployeeData] = []
	var keys := _employees.keys()
	keys.sort()
	for k in keys:
		var e: EmployeeData = _employees[k]
		if include_terminated or e.is_employed():
			out.append(e)
	return out


func hire_candidate(candidate_id: String, emp_type: EmployeeContractData.EmploymentType = EmployeeContractData.EmploymentType.FULL_TIME) -> Dictionary:
	var res := recruitment_mgr.hire_candidate(
		candidate_id, get_active_workforce_count(), get_max_capacity(),
		int(GameManager.current_stage), contract_mgr, schedule_mgr, emp_type
	)
	if not bool(res["ok"]):
		staff_notice.emit("Hiring rejected: " + str(res["error"]))
		return res
	var emp: EmployeeData = res["employee"]
	_employees[emp.employee_id] = emp
	_auto_assign_workstation_and_npc(emp)
	workforce_updated.emit()
	staff_notice.emit("Hired %s (%s — %s)" % [emp.display_name, emp.employee_id, emp.role_id])
	return res


func hire_role_direct(role_id: String, display_name: String) -> Dictionary:
	var res := recruitment_mgr.hire_role_direct(
		role_id, display_name, get_active_workforce_count(), get_max_capacity(),
		int(GameManager.current_stage), contract_mgr, schedule_mgr
	)
	if not bool(res["ok"]):
		return res
	var emp: EmployeeData = res["employee"]
	_employees[emp.employee_id] = emp
	_auto_assign_workstation_and_npc(emp)
	workforce_updated.emit()
	return res


func terminate_employee(employee_id: String) -> Dictionary:
	var emp := get_employee(employee_id)
	if emp == null or not emp.is_employed():
		return {"ok": false, "error": "Employee not found or already terminated."}
	task_mgr.return_incomplete_tasks_for_employee(employee_id)
	emp.current_task_id = ""
	workstation_mgr.release_employee_workstation(employee_id)
	emp.assigned_workstation_id = ""
	schedule_mgr.remove_schedule(employee_id)
	contract_mgr.terminate_contract(employee_id)
	emp.status = EmployeeData.EmploymentStatus.TERMINATED
	emp.current_ai_state = "OFF_DUTY"
	if _staff_npcs.has(employee_id):
		var npc: StaffCharacterBase = _staff_npcs[employee_id]
		if is_instance_valid(npc):
			npc.queue_free()
		_staff_npcs.erase(employee_id)
	employee_terminated.emit(employee_id)
	workforce_updated.emit()
	staff_notice.emit("Employment ended for %s (%s). History preserved." % [emp.display_name, employee_id])
	return {"ok": true, "error": ""}


func assign_cleaning_task_for_room(room_id: String) -> Dictionary:
	var cleaner: EmployeeData = null
	for e in get_all_employees(false):
		if e.role_id == "cleaner" and e.is_available_for_work() and e.current_task_id.is_empty():
			cleaner = e
			break
	var dest := Vector3(-10.0, 0.05, -4.5) if room_id.begins_with("consultation") else Vector3(-6.0, 0.05, -4.5)
	var task := task_mgr.create_task("ROOM_CLEANING", "cleaner", dest, room_id, 2, room_id)
	if cleaner == null:
		return {"ok": false, "error": "No available facility attendant for room cleaning.", "task": task}
	var ares := task_mgr.assign_task(str(task["task_id"]), cleaner)
	if bool(ares["ok"]) and _staff_npcs.has(cleaner.employee_id):
		var npc: StaffCharacterBase = _staff_npcs[cleaner.employee_id]
		if is_instance_valid(npc):
			npc.state_machine.force_state(StaffStateMachine.State.MOVING_TO_ASSIGNED_TASK)
			npc.navigate_to(dest)
	return ares


func complete_cleaning_task(task_id: String) -> bool:
	var task := task_mgr.get_task(task_id)
	if task.is_empty():
		return false
	var emp := get_employee(str(task["employee_id"]))
	var ok := task_mgr.complete_task(task_id, emp)
	if ok:
		if emp != null:
			performance_mgr.record_task_completed(emp, 20)
		var room_id := str(task["ref_id"])
		if _consultation_mgr != null and not room_id.is_empty():
			_consultation_mgr.room_mgr.complete_cleaning_now(room_id)
		workforce_updated.emit()
	return ok


func get_staff_npc(employee_id: String) -> StaffCharacterBase:
	return _staff_npcs.get(employee_id, null) as StaffCharacterBase


func _auto_assign_workstation_and_npc(emp: EmployeeData) -> void:
	var ws_id := workstation_mgr.find_available_workstation_for_role(emp.role_id, int(GameManager.current_stage))
	if not ws_id.is_empty():
		workstation_mgr.assign_employee(ws_id, emp, int(GameManager.current_stage))
	if _staff_npcs.size() < staff_config.max_active_staff_npcs and not _staff_npcs.has(emp.employee_id):
		var npc := STAFF_SCENE.instantiate() as StaffCharacterBase
		_staff_container.add_child(npc)
		if npc.initialize(emp):
			var ws := workstation_mgr.get_workstation(emp.assigned_workstation_id)
			npc.global_position = ws.get("position", Vector3(6.0, 0.05, -4.5))
			npc.state_machine.force_state(StaffStateMachine.State.IDLE_AT_WORKSTATION)
			_staff_npcs[emp.employee_id] = npc
		else:
			npc.queue_free()


func _on_minute_changed(day: int, minute_of_day: int) -> void:
	for emp in get_all_employees(false):
		var sch := schedule_mgr.get_schedule(emp.employee_id)
		var st := attendance_mgr.evaluate_employee(emp, sch, day, minute_of_day)
		if st == EmployeeAttendanceManager.AttendanceStatus.ON_BREAK:
			break_mgr.tick_break_recovery(emp, 1.0)
		elif st == EmployeeAttendanceManager.AttendanceStatus.PRESENT:
			performance_mgr.apply_work_fatigue(emp, 1.0)


func _on_room_state_changed(room_id: String, new_state: ConsultationRoomManager.RoomState) -> void:
	if new_state == ConsultationRoomManager.RoomState.CLEANING:
		assign_cleaning_task_for_room(room_id)


# --- Offline Persistence (8 JSON files under user://medical_center_data/) ---

func save_all_employee_data() -> bool:
	var emp_list: Array[Dictionary] = []
	var skill_list: Array[Dictionary] = []
	for e in get_all_employees(true):
		emp_list.append(e.to_dict())
		skill_list.append({"employee_id": e.employee_id, "xp": e.experience_points, "tier": e.skill_level_name, "perf": e.performance_rating})

	var ok := true
	ok = ReceptionPersistence.save_json_file("employee_profiles.json", {"schema_version": 1, "next_employee_number": recruitment_mgr.next_employee_number, "employees": emp_list}, data_dir_override) and ok
	ok = ReceptionPersistence.save_json_file("employee_contracts.json", contract_mgr.serialize(), data_dir_override) and ok
	ok = ReceptionPersistence.save_json_file("employee_schedules.json", schedule_mgr.serialize(), data_dir_override) and ok
	ok = ReceptionPersistence.save_json_file("employee_attendance.json", attendance_mgr.serialize(), data_dir_override) and ok
	ok = ReceptionPersistence.save_json_file("employee_tasks.json", task_mgr.serialize(), data_dir_override) and ok
	ok = ReceptionPersistence.save_json_file("employee_skill_progress.json", {"schema_version": 1, "skills": skill_list}, data_dir_override) and ok
	ok = ReceptionPersistence.save_json_file("employee_payroll.json", payroll_mgr.serialize(), data_dir_override) and ok
	ok = ReceptionPersistence.save_json_file("department_staffing.json", {"schema_version": 1, "reports": staffing_mgr.get_all_department_reports(get_all_employees(false), int(GameManager.current_stage))}, data_dir_override) and ok
	return ok


func load_all_employee_data() -> Dictionary:
	clear_all()
	var prof_d := ReceptionPersistence.load_json_file("employee_profiles.json", data_dir_override)
	var ctr_d := ReceptionPersistence.load_json_file("employee_contracts.json", data_dir_override)
	var sch_d := ReceptionPersistence.load_json_file("employee_schedules.json", data_dir_override)
	var att_d := ReceptionPersistence.load_json_file("employee_attendance.json", data_dir_override)
	var tsk_d := ReceptionPersistence.load_json_file("employee_tasks.json", data_dir_override)
	var pay_d := ReceptionPersistence.load_json_file("employee_payroll.json", data_dir_override)

	var emp_cnt := 0
	if not prof_d.is_empty():
		recruitment_mgr.next_employee_number = maxi(1, int(prof_d.get("next_employee_number", 1)))
		var raw: Variant = prof_d.get("employees", [])
		if typeof(raw) == TYPE_ARRAY:
			for item in raw:
				if typeof(item) == TYPE_DICTIONARY:
					var e := EmployeeData.from_dict(item)
					if not e.employee_id.is_empty() and not _employees.has(e.employee_id):
						e.current_task_id = ""
						_employees[e.employee_id] = e
						emp_cnt += 1
						if e.employee_id.begins_with("EMP-"):
							recruitment_mgr.next_employee_number = maxi(recruitment_mgr.next_employee_number, int(e.employee_id.substr(4)) + 1)
						if e.is_employed():
							if not e.assigned_workstation_id.is_empty():
								workstation_mgr.assign_employee(e.assigned_workstation_id, e, int(GameManager.current_stage))
							_auto_assign_workstation_and_npc(e)

	var ctr_cnt := contract_mgr.deserialize(ctr_d) if not ctr_d.is_empty() else 0
	var sch_cnt := schedule_mgr.deserialize(sch_d) if not sch_d.is_empty() else 0
	if not att_d.is_empty():
		attendance_mgr.deserialize(att_d)
	if not tsk_d.is_empty():
		task_mgr.deserialize(tsk_d)
	var pay_cnt := payroll_mgr.deserialize(pay_d) if not pay_d.is_empty() else 0

	workforce_updated.emit()
	return {"employees": emp_cnt, "contracts": ctr_cnt, "schedules": sch_cnt, "payroll": pay_cnt}


func clear_all() -> void:
	for eid in _staff_npcs:
		if is_instance_valid(_staff_npcs[eid]):
			(_staff_npcs[eid] as Node).queue_free()
	_staff_npcs.clear()
	_employees.clear()
	recruitment_mgr.clear_all()
	contract_mgr.clear_all()
	schedule_mgr.clear_all()
	attendance_mgr.clear_all()
	task_mgr.clear_all()
	workstation_mgr.reset_all()
	payroll_mgr.clear_all()
	workforce_updated.emit()
