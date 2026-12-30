class_name EmployeeScheduleScreenUI
extends VBoxContainer
## Configure weekly employee work shifts, breaks, and days off.

@onready var emp_option: OptionButton = $TopRow/EmpOption
@onready var shift_option: OptionButton = $TopRow/ShiftOption
@onready var sch_list: ItemList = $SchList
@onready var status_lbl: Label = $StatusLabel

var _emp_mgr: EmployeeManager = null
var _employees: Array[EmployeeData] = []


func _ready() -> void:
	shift_option.clear()
	shift_option.add_item("Morning (Mon-Fri 07:00-15:00)", 0)
	shift_option.add_item("Afternoon (Mon-Fri 09:00-17:00)", 1)
	shift_option.add_item("Part-Time (Mon-Fri 08:00-12:00)", 2)
	($TopRow/ApplyBtn as Button).pressed.connect(_on_apply)


func bind_manager(em: EmployeeManager) -> void:
	_emp_mgr = em
	refresh()


func refresh() -> void:
	if _emp_mgr == null:
		return
	_employees = _emp_mgr.get_all_employees(false)
	emp_option.clear()
	sch_list.clear()
	for e in _employees:
		emp_option.add_item("%s — %s" % [e.employee_id, e.display_name])
		var s := _emp_mgr.schedule_mgr.get_schedule(e.employee_id)
		if s != null:
			sch_list.add_item("%s | %s | %s - %s | Break: %dm" % [
				e.display_name, e.role_id,
				TimeManager.format_minute(s.shift_start_minute),
				TimeManager.format_minute(s.shift_end_minute),
				s.break_duration_minutes,
			])


func _on_apply() -> void:
	if _emp_mgr == null or _employees.is_empty():
		return
	var e := _employees[clampi(emp_option.selected, 0, _employees.size() - 1)]
	var s_min := 420
	var e_min := 900
	var b_min := 720
	var b_dur := 30
	match shift_option.selected:
		1:
			s_min = 540; e_min = 1020; b_min = 780; b_dur = 30
		2:
			s_min = 480; e_min = 720; b_min = 600; b_dur = 15
	var res := _emp_mgr.schedule_mgr.set_schedule(e.employee_id, [0, 1, 2, 3, 4], s_min, e_min, b_min, b_dur, e.primary_department_id, e.assigned_workstation_id)
	status_lbl.text = ("Updated schedule for " + e.display_name) if bool(res["ok"]) else ("Conflict: " + str(res["error"]))
	refresh()
