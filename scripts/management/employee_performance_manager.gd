class_name EmployeePerformanceManager
extends Node
## Manages fictional employee Energy, Morale, Efficiency, and gradual Skill XP progression.

signal employee_leveled_up(employee_id: String, new_tier: String)


func record_task_completed(emp: EmployeeData, xp_gain: int = 25) -> void:
	if emp == null:
		return
	var old_tier := emp.skill_level_name
	emp.experience_points += maxi(1, xp_gain)
	emp.skill_level_name = EmployeeSkillData.get_tier_name(emp.experience_points)
	emp.energy = clampf(emp.energy - 6.0, 0.0, 100.0)
	emp.performance_rating = clampf(emp.performance_rating + 1.5, 0.0, 100.0)
	emp.efficiency = clampf(emp.efficiency + 0.5, 0.0, 100.0)
	if emp.skill_level_name != old_tier:
		employee_leveled_up.emit(emp.employee_id, emp.skill_level_name)


func apply_work_fatigue(emp: EmployeeData, minutes_worked: float) -> void:
	if emp == null or emp.status != EmployeeData.EmploymentStatus.ON_DUTY:
		return
	emp.energy = clampf(emp.energy - minutes_worked * 0.12, 0.0, 100.0)


func apply_morale_event(emp: EmployeeData, delta_morale: float) -> void:
	if emp == null:
		return
	emp.morale = clampf(emp.morale + delta_morale, 0.0, 100.0)
