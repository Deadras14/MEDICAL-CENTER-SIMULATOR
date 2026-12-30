class_name StaffAIDebugger
extends PanelContainer
## Development-only Staff AI & Payroll Debugger (hidden in production; toggle with F6 in debug builds).

@onready var stats_lbl: RichTextLabel = $VBox/StatsLabel
var _emp_mgr: EmployeeManager = null


func _ready() -> void:
	visible = false
	($VBox/Row1/HireDocBtn as Button).pressed.connect(func() -> void:
		if _emp_mgr != null: _emp_mgr.hire_role_direct("general_physician", "Dr. QA Physician")
	)
	($VBox/Row1/HireCleanBtn as Button).pressed.connect(func() -> void:
		if _emp_mgr != null: _emp_mgr.hire_role_direct("cleaner", "QA Attendant")
	)
	($VBox/Row2/SaveBtn as Button).pressed.connect(func() -> void:
		if _emp_mgr != null: _emp_mgr.save_all_employee_data()
	)
	($VBox/Row2/ClearBtn as Button).pressed.connect(func() -> void:
		if _emp_mgr != null: _emp_mgr.clear_all()
	)


func bind_manager(em: EmployeeManager) -> void:
	_emp_mgr = em
	em.workforce_updated.connect(_refresh)
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if OS.is_debug_build() and event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo and k.keycode == KEY_F6:
			visible = not visible
			if visible:
				_refresh()


func _refresh() -> void:
	if _emp_mgr == null or stats_lbl == null:
		return
	stats_lbl.text = (
		"Employees: %d / %d\n"
		+ "Active Tasks: %d | Queued: %d\n"
		+ "WS Errors: %d | Sched Conflicts: %d | Payroll Errs: %d"
	) % [
		_emp_mgr.get_active_workforce_count(), _emp_mgr.get_max_capacity(),
		_emp_mgr.task_mgr.get_active_task_count(), _emp_mgr.task_mgr.get_queued_task_count(),
		_emp_mgr.workstation_mgr.invalid_assignment_count,
		_emp_mgr.schedule_mgr.conflict_count,
		_emp_mgr.payroll_mgr.payroll_error_count,
	]
