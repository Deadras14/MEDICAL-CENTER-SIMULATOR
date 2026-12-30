class_name EmployeeContractManager
extends Node
## Manages fictional employment contracts (CTR-000001+) with full history preservation.

signal contract_created(contract: EmployeeContractData)
signal contract_updated(contract: EmployeeContractData)

var _contracts: Dictionary = {} # contract_id -> EmployeeContractData
var next_contract_number: int = 1
var contract_error_count: int = 0


func create_contract(employee_id: String, role_id: String, department_id: String, salary_php: int, emp_type: EmployeeContractData.EmploymentType = EmployeeContractData.EmploymentType.FULL_TIME, pay_period: EmployeeContractData.PayPeriod = EmployeeContractData.PayPeriod.MONTHLY) -> EmployeeContractData:
	if employee_id.is_empty() or salary_php <= 0:
		contract_error_count += 1
		return null
	var cid := _allocate_id()
	var c := EmployeeContractData.new()
	c.contract_id = cid
	c.employee_id = employee_id
	c.role_id = role_id
	c.department_id = department_id
	c.base_salary_php = salary_php
	c.employment_type = emp_type
	c.pay_period = pay_period
	c.start_day = TimeManager.current_day if has_node("/root/TimeManager") else 1
	c.status = "ACTIVE"
	_contracts[cid] = c
	contract_created.emit(c)
	return c


func get_contract(contract_id: String) -> EmployeeContractData:
	return _contracts.get(contract_id, null) as EmployeeContractData


func get_active_contract_for_employee(employee_id: String) -> EmployeeContractData:
	for cid in _contracts:
		var c: EmployeeContractData = _contracts[cid]
		if c.employee_id == employee_id and c.status == "ACTIVE":
			return c
	return null


func terminate_contract(employee_id: String) -> bool:
	var c := get_active_contract_for_employee(employee_id)
	if c == null:
		return false
	c.status = "TERMINATED"
	c.end_day = TimeManager.current_day if has_node("/root/TimeManager") else 1
	contract_updated.emit(c)
	return true


func clear_all() -> void:
	_contracts.clear()
	next_contract_number = 1
	contract_error_count = 0


func _allocate_id() -> String:
	var cand := "CTR-%06d" % next_contract_number
	while _contracts.has(cand):
		next_contract_number += 1
		cand = "CTR-%06d" % next_contract_number
	next_contract_number += 1
	return cand


func serialize() -> Dictionary:
	var list: Array[Dictionary] = []
	var keys := _contracts.keys()
	keys.sort()
	for k in keys:
		list.append((_contracts[k] as EmployeeContractData).to_dict())
	return {"schema_version": 1, "next_contract_number": next_contract_number, "contracts": list}


func deserialize(d: Dictionary) -> int:
	_contracts.clear()
	next_contract_number = maxi(1, int(d.get("next_contract_number", 1)))
	var raw: Variant = d.get("contracts", [])
	if typeof(raw) != TYPE_ARRAY:
		return 0
	var cnt := 0
	for item in raw:
		if typeof(item) == TYPE_DICTIONARY:
			var c := EmployeeContractData.from_dict(item)
			if not c.contract_id.is_empty() and not _contracts.has(c.contract_id):
				_contracts[c.contract_id] = c
				cnt += 1
				if c.contract_id.begins_with("CTR-"):
					next_contract_number = maxi(next_contract_number, int(c.contract_id.substr(4)) + 1)
	return cnt
