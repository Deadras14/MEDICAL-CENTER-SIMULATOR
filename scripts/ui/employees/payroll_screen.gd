class_name PayrollScreenUI
extends VBoxContainer
## Previews and confirms fictional employee payroll in Philippine Pesos (₱) with duplicate-payment protection.

@onready var payroll_list: ItemList = $PayrollList
@onready var status_lbl: Label = $StatusLabel

var _emp_mgr: EmployeeManager = null
var _preview: Array[Dictionary] = []


func _ready() -> void:
	($ActionRow/PayAllBtn as Button).pressed.connect(_on_pay_all)
	($ActionRow/RefreshBtn as Button).pressed.connect(refresh)


func bind_manager(em: EmployeeManager) -> void:
	_emp_mgr = em
	refresh()


func refresh() -> void:
	if _emp_mgr == null:
		return
	var pkey := TimeManager.get_date_key() if has_node("/root/TimeManager") else "day_0001"
	_preview = _emp_mgr.payroll_mgr.preview_payroll(_emp_mgr.get_all_employees(false), _emp_mgr.contract_mgr, pkey)
	payroll_list.clear()
	var total_due := 0
	for item in _preview:
		var st_str := "PAID" if bool(item["already_paid"]) else "UNPAID"
		if not bool(item["already_paid"]):
			total_due += int(item["total_payable_php"])
		payroll_list.add_item("%s (%s) | %s | ₱%d | [%s]" % [
			item["display_name"], item["role_id"], item["pay_period"], int(item["total_payable_php"]), st_str
		])
	status_lbl.text = "Period %s — Unpaid Total: ₱%d | Lifetime Paid: ₱%d" % [pkey, total_due, _emp_mgr.payroll_mgr.get_total_paid_php()]


func _on_pay_all() -> void:
	if _emp_mgr == null:
		return
	var pkey := TimeManager.get_date_key() if has_node("/root/TimeManager") else "day_0001"
	var paid_cnt := 0
	for item in _preview:
		if bool(item["already_paid"]):
			continue
		var emp := _emp_mgr.get_employee(str(item["employee_id"]))
		var ctr := _emp_mgr.contract_mgr.get_active_contract_for_employee(str(item["employee_id"]))
		var res := _emp_mgr.payroll_mgr.confirm_payment(emp, ctr, pkey)
		if bool(res["ok"]):
			paid_cnt += 1
	status_lbl.text = "Posted payroll for %d employees." % paid_cnt
	refresh()
