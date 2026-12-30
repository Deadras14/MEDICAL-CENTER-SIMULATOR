class_name EmployeeProfileScreenUI
extends VBoxContainer
## Displays employee directory list, full profile details, workstation assignment, and safe termination.

@onready var emp_list: ItemList = $Split/EmpList
@onready var detail_lbl: RichTextLabel = $Split/DetailBox/DetailText
@onready var status_lbl: Label = $StatusLabel

var _emp_mgr: EmployeeManager = null
var _employees: Array[EmployeeData] = []


func _ready() -> void:
	emp_list.item_selected.connect(_on_selected)
	($Split/DetailBox/Actions/BreakBtn as Button).pressed.connect(_on_toggle_break)
	($Split/DetailBox/Actions/TerminateBtn as Button).pressed.connect(_on_terminate)


func bind_manager(em: EmployeeManager) -> void:
	_emp_mgr = em
	refresh()


func refresh() -> void:
	if _emp_mgr == null:
		return
	_employees = _emp_mgr.get_all_employees(false)
	emp_list.clear()
	for e in _employees:
		emp_list.add_item("%s | %s (%s) [%s]" % [e.employee_id, e.display_name, e.role_id, e.get_status_label()])
	if _employees.is_empty():
		detail_lbl.text = "No active employees hired yet. Open Recruitment to hire staff."


func _on_selected(idx: int) -> void:
	if idx < 0 or idx >= _employees.size():
		return
	var e := _employees[idx]
	detail_lbl.text = (
		"[b]%s[/b] (%s)\n"
		+ "Role: %s | Dept: %s | Type: %s\n"
		+ "Status: %s | AI State: %s\n"
		+ "Workstation: %s\n"
		+ "Skill: %s (%d XP) | Perf: %.0f%%\n"
		+ "Energy: %.0f%% | Morale: %.0f%% | Salary: ₱%d"
	) % [
		e.display_name, e.employee_id, e.role_id, e.primary_department_id, e.employment_type,
		e.get_status_label(), e.current_ai_state,
		e.assigned_workstation_id if not e.assigned_workstation_id.is_empty() else "Unassigned",
		e.skill_level_name, e.experience_points, e.performance_rating,
		e.energy, e.morale, e.base_salary_php,
	]


func _get_sel_emp() -> EmployeeData:
	var sel := emp_list.get_selected_items()
	if sel.is_empty() or sel[0] < 0 or sel[0] >= _employees.size():
		return null
	return _employees[sel[0]]


func _on_toggle_break() -> void:
	var e := _get_sel_emp()
	if e == null or _emp_mgr == null:
		return
	if e.status == EmployeeData.EmploymentStatus.ON_BREAK:
		_emp_mgr.break_mgr.end_break(e)
		status_lbl.text = e.display_name + " returned from break."
	else:
		var res := _emp_mgr.break_mgr.start_break(e, _emp_mgr.task_mgr, false)
		status_lbl.text = (e.display_name + " started break.") if bool(res["ok"]) else ("Error: " + str(res["error"]))
	refresh()


func _on_terminate() -> void:
	var e := _get_sel_emp()
	if e == null or _emp_mgr == null:
		return
	var res := _emp_mgr.terminate_employee(e.employee_id)
	status_lbl.text = ("Ended employment for " + e.display_name) if bool(res["ok"]) else ("Error: " + str(res["error"]))
	refresh()
