class_name LaboratoryTechnicianBehavior
extends Node
## Lightweight autonomous workplace behavior helper for Laboratory Technicians.
## Preserves static female-scientist-in-lab-coat.glb without forcing incompatible animations.

var employee_id: String = ""
var current_order_id: String = ""
var current_workstation_id: String = ""


func assign_order(emp_id: String, order_id: String, workstation_id: String) -> void:
	employee_id = emp_id
	current_order_id = order_id
	current_workstation_id = workstation_id


func clear_assignment() -> void:
	current_order_id = ""
	current_workstation_id = ""


func is_busy() -> bool:
	return not current_order_id.is_empty()
