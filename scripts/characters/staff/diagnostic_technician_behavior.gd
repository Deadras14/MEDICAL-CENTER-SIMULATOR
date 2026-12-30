class_name DiagnosticTechnicianBehavior
extends Node
## Lightweight autonomous workplace behavior helper for Diagnostic & Radiology Technicians.
## Preserves static technician character models without forcing incompatible animations.

var employee_id: String = ""
var current_order_id: String = ""
var current_equipment_id: String = ""


func assign_order(emp_id: String, order_id: String, equipment_id: String) -> void:
	employee_id = emp_id
	current_order_id = order_id
	current_equipment_id = equipment_id


func clear_assignment() -> void:
	current_order_id = ""
	current_equipment_id = ""


func is_busy() -> bool:
	return not current_order_id.is_empty()
