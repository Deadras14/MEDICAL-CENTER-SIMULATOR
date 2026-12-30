class_name EmployeeContractData
extends Resource
## Fictional employment contract record (ID format: CTR-000001) using Philippine Peso (₱) balance values.

enum EmploymentType {
	FULL_TIME,
	PART_TIME,
	TEMPORARY,
	CONTRACT,
}

enum PayPeriod {
	DAILY,
	WEEKLY,
	BIWEEKLY,
	MONTHLY,
}

@export var contract_id: String = ""
@export var employee_id: String = ""
@export var employment_type: EmploymentType = EmploymentType.FULL_TIME
@export var base_salary_php: int = 18000
@export var pay_period: PayPeriod = PayPeriod.MONTHLY
@export var start_day: int = 1
@export var end_day: int = 0 # 0 = ongoing
@export var role_id: String = ""
@export var department_id: String = ""
@export var status: String = "ACTIVE"


func get_type_label() -> String:
	return EmploymentType.keys()[clampi(int(employment_type), 0, EmploymentType.size() - 1)]


func get_pay_period_label() -> String:
	return PayPeriod.keys()[clampi(int(pay_period), 0, PayPeriod.size() - 1)]


func to_dict() -> Dictionary:
	return {
		"contract_id": contract_id,
		"employee_id": employee_id,
		"employment_type": int(employment_type),
		"base_salary_php": base_salary_php,
		"pay_period": int(pay_period),
		"start_day": start_day,
		"end_day": end_day,
		"role_id": role_id,
		"department_id": department_id,
		"status": status,
	}


static func from_dict(d: Dictionary) -> EmployeeContractData:
	var c := EmployeeContractData.new()
	c.contract_id = str(d.get("contract_id", ""))
	c.employee_id = str(d.get("employee_id", ""))
	c.employment_type = clampi(int(d.get("employment_type", 0)), 0, 3) as EmploymentType
	c.base_salary_php = maxi(0, int(d.get("base_salary_php", 18000)))
	c.pay_period = clampi(int(d.get("pay_period", 3)), 0, 3) as PayPeriod
	c.start_day = maxi(1, int(d.get("start_day", 1)))
	c.end_day = maxi(0, int(d.get("end_day", 0)))
	c.role_id = str(d.get("role_id", ""))
	c.department_id = str(d.get("department_id", ""))
	c.status = str(d.get("status", "ACTIVE"))
	return c
