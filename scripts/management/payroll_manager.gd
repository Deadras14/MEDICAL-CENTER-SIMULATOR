class_name PayrollManager
extends Node
## Fictional payroll generator and payment tracker using Philippine Peso (₱) formatting.
## Prevents duplicate payment for the same employee + pay period and emits expense events for Phase 9 Economy.

signal payroll_posted(record: Dictionary)
signal payroll_expense_event(payroll_id: String, total_php: int, pay_period_key: String)
signal payroll_error(message: String)

var _records: Dictionary = {} # payroll_id -> Dictionary
var _paid_keys: Dictionary = {} # "EMP-000001::day_0001" -> payroll_id
var next_payroll_number: int = 1
var payroll_error_count: int = 0


func calculate_period_wage(contract: EmployeeContractData, bonus_php: int = 0, deduction_php: int = 0) -> int:
	if contract == null:
		return 0
	var base := contract.base_salary_php
	var prorated := base
	match contract.pay_period:
		EmployeeContractData.PayPeriod.DAILY:
			prorated = int(round(float(base) / 22.0))
		EmployeeContractData.PayPeriod.WEEKLY:
			prorated = int(round(float(base) / 4.0))
		EmployeeContractData.PayPeriod.BIWEEKLY:
			prorated = int(round(float(base) / 2.0))
		EmployeeContractData.PayPeriod.MONTHLY:
			prorated = base
	return maxi(0, prorated + bonus_php - deduction_php)


func preview_payroll(employees: Array[EmployeeData], contract_mgr: EmployeeContractManager, period_key: String) -> Array[Dictionary]:
	var preview: Array[Dictionary] = []
	for emp in employees:
		if not emp.is_employed():
			continue
		var c := contract_mgr.get_active_contract_for_employee(emp.employee_id)
		if c == null:
			continue
		var amt := calculate_period_wage(c)
		var dup_key := "%s::%s" % [emp.employee_id, period_key]
		preview.append({
			"employee_id": emp.employee_id,
			"display_name": emp.display_name,
			"role_id": emp.role_id,
			"contract_id": c.contract_id,
			"pay_period": c.get_pay_period_label(),
			"period_key": period_key,
			"base_salary_php": c.base_salary_php,
			"total_payable_php": amt,
			"already_paid": _paid_keys.has(dup_key),
		})
	return preview


func confirm_payment(emp: EmployeeData, contract: EmployeeContractData, period_key: String, bonus_php: int = 0, deduction_php: int = 0) -> Dictionary:
	if emp == null or contract == null:
		payroll_error_count += 1
		return _fail("Missing employee or active contract.")
	var dup_key := "%s::%s" % [emp.employee_id, period_key]
	if _paid_keys.has(dup_key):
		payroll_error_count += 1
		return _fail("Duplicate payment blocked: %s already paid for %s." % [emp.employee_id, period_key])

	var total := calculate_period_wage(contract, bonus_php, deduction_php)
	var pid := "PAY-%06d" % next_payroll_number
	next_payroll_number += 1

	var rec := {
		"payroll_id": pid,
		"employee_id": emp.employee_id,
		"display_name": emp.display_name,
		"contract_id": contract.contract_id,
		"pay_period": contract.get_pay_period_label(),
		"period_key": period_key,
		"base_salary_php": contract.base_salary_php,
		"adjustments_php": bonus_php - deduction_php,
		"total_paid_php": total,
		"payment_day": TimeManager.current_day if has_node("/root/TimeManager") else 1,
		"status": "PAID",
	}
	_records[pid] = rec
	_paid_keys[dup_key] = pid
	payroll_posted.emit(rec)
	payroll_expense_event.emit(pid, total, period_key)
	return {"ok": true, "error": "", "record": rec}


func get_total_paid_php() -> int:
	var sum := 0
	for pid in _records:
		sum += int(_records[pid]["total_paid_php"])
	return sum


func get_all_records() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var keys := _records.keys()
	keys.sort()
	for k in keys:
		out.append(_records[k])
	return out


func clear_all() -> void:
	_records.clear()
	_paid_keys.clear()
	next_payroll_number = 1
	payroll_error_count = 0


func _fail(msg: String) -> Dictionary:
	payroll_error.emit(msg)
	return {"ok": false, "error": msg, "record": {}}


func serialize() -> Dictionary:
	return {
		"schema_version": 1,
		"next_payroll_number": next_payroll_number,
		"records": get_all_records(),
	}


func deserialize(d: Dictionary) -> int:
	clear_all()
	next_payroll_number = maxi(1, int(d.get("next_payroll_number", 1)))
	var raw: Variant = d.get("records", [])
	if typeof(raw) != TYPE_ARRAY:
		return 0
	var cnt := 0
	for item in raw:
		if typeof(item) == TYPE_DICTIONARY:
			var r: Dictionary = item
			var pid := str(r.get("payroll_id", ""))
			if not pid.is_empty():
				_records[pid] = r
				var dup_key := "%s::%s" % [str(r.get("employee_id", "")), str(r.get("period_key", ""))]
				_paid_keys[dup_key] = pid
				cnt += 1
				if pid.begins_with("PAY-"):
					next_payroll_number = maxi(next_payroll_number, int(pid.substr(4)) + 1)
	return cnt
