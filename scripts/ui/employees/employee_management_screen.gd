class_name EmployeeManagementScreenUI
extends Control
## Unified tabbed Staff Management Dashboard (Overview, Recruitment, Directory, Schedules, Staffing, Workstations, Payroll).

signal screen_opened()
signal screen_closed()

@onready var overview_text: RichTextLabel = $Center/Card/VBox/Tabs/Overview/OverviewText
@onready var rec_screen: RecruitmentScreenUI = $Center/Card/VBox/Tabs/Recruitment
@onready var prof_screen: EmployeeProfileScreenUI = $Center/Card/VBox/Tabs/Directory
@onready var sch_screen: EmployeeScheduleScreenUI = $Center/Card/VBox/Tabs/Schedules
@onready var dept_text: RichTextLabel = $Center/Card/VBox/Tabs/DepartmentStaffing/ReportText
@onready var ws_text: RichTextLabel = $Center/Card/VBox/Tabs/Workstations/AssignText
@onready var pay_screen: PayrollScreenUI = $Center/Card/VBox/Tabs/Payroll

var _emp_mgr: EmployeeManager = null
var is_open: bool = false


func _ready() -> void:
	visible = false
	($Center/Card/VBox/HeaderRow/CloseBtn as Button).pressed.connect(close_screen)
	($Center/Card/VBox/Tabs/Overview/SaveStaffBtn as Button).pressed.connect(func() -> void:
		if _emp_mgr != null:
			var ok := _emp_mgr.save_all_employee_data()
			_emp_mgr.staff_notice.emit("Employee records saved offline." if ok else "Save failed!")
	)


func bind_manager(em: EmployeeManager) -> void:
	_emp_mgr = em
	rec_screen.bind_manager(em)
	prof_screen.bind_manager(em)
	sch_screen.bind_manager(em)
	pay_screen.bind_manager(em)
	em.workforce_updated.connect(refresh_all)
	refresh_all()


func open_screen() -> void:
	refresh_all()
	visible = true
	is_open = true
	screen_opened.emit()


func close_screen() -> void:
	if not is_open:
		return
	visible = false
	is_open = false
	screen_closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if is_open and event.is_action_pressed("ui_cancel"):
		close_screen()
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_open:
		close_screen()


func refresh_all() -> void:
	if _emp_mgr == null:
		return
	var emps := _emp_mgr.get_all_employees(false)
	var on_duty := 0
	var off_duty := 0
	var on_break := 0
	var unavail := 0
	var est_payroll := 0
	for e in emps:
		est_payroll += e.base_salary_php
		match e.status:
			EmployeeData.EmploymentStatus.ON_DUTY, EmployeeData.EmploymentStatus.ACTIVE:
				on_duty += 1
			EmployeeData.EmploymentStatus.ON_BREAK:
				on_break += 1
			EmployeeData.EmploymentStatus.OFF_DUTY:
				off_duty += 1
			_:
				unavail += 1

	overview_text.text = (
		"[b]WORKFORCE OVERVIEW (Stage %d)[/b]\n\n"
		+ "• Total Active Employees: [b]%d / %d[/b]\n"
		+ "• On Duty: [b]%d[/b]  |  On Break: [b]%d[/b]  |  Off Duty: [b]%d[/b]  |  Unavailable: [b]%d[/b]\n"
		+ "• Estimated Monthly Payroll Obligation: [b]₱%d[/b]\n"
		+ "• Active Tasks: [b]%d[/b]  |  Queued Tasks: [b]%d[/b]"
	) % [
		int(GameManager.current_stage), emps.size(), _emp_mgr.get_max_capacity(),
		on_duty, on_break, off_duty, unavail, est_payroll,
		_emp_mgr.task_mgr.get_active_task_count(), _emp_mgr.task_mgr.get_queued_task_count(),
	]

	var dlines: Array[String] = []
	for r in _emp_mgr.staffing_mgr.get_all_department_reports(emps, int(GameManager.current_stage)):
		dlines.append("• [b]%s[/b]: %d / %d filled (%d on duty) — [b]%s[/b]" % [
			r["display_name"], r["filled"], r["required"], r["on_duty"], r["status_label"]
		])
	dept_text.text = "\n".join(dlines)

	var wlines: Array[String] = []
	for ws in _emp_mgr.workstation_mgr.get_all_workstations():
		var occ := str(ws["assigned_employee_id"]) if not str(ws["assigned_employee_id"]).is_empty() else "AVAILABLE"
		wlines.append("• [b]%s[/b] (%s): %s" % [ws["display_name"], ws["department_id"], occ])
	ws_text.text = "\n".join(wlines)

	rec_screen.refresh()
	prof_screen.refresh()
	sch_screen.refresh()
	pay_screen.refresh()
