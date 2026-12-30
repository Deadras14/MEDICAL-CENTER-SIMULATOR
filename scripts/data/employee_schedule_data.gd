class_name EmployeeScheduleData
extends Resource
## Weekly work schedule record (ID format: SCH-000001) aligned with simulation TimeManager.

@export var schedule_id: String = ""
@export var employee_id: String = ""
@export var working_days: Array[int] = [0, 1, 2, 3, 4] # 0=Mon .. 5=Sat, 6=Sun
@export var shift_start_minute: int = 420 # 07:00 AM
@export var shift_end_minute: int = 900   # 03:00 PM
@export var break_start_minute: int = 720 # 12:00 PM
@export var break_duration_minutes: int = 30
@export var department_id: String = ""
@export var workstation_id: String = ""
@export var status: String = "ACTIVE"


func is_working_day(weekday_idx: int) -> bool:
	return working_days.has(weekday_idx)


func is_within_shift(minute_of_day: int) -> bool:
	return minute_of_day >= shift_start_minute and minute_of_day < shift_end_minute


func is_within_break(minute_of_day: int) -> bool:
	return minute_of_day >= break_start_minute and minute_of_day < (break_start_minute + break_duration_minutes)


func to_dict() -> Dictionary:
	return {
		"schedule_id": schedule_id,
		"employee_id": employee_id,
		"working_days": working_days.duplicate(),
		"shift_start_minute": shift_start_minute,
		"shift_end_minute": shift_end_minute,
		"break_start_minute": break_start_minute,
		"break_duration_minutes": break_duration_minutes,
		"department_id": department_id,
		"workstation_id": workstation_id,
		"status": status,
	}


static func from_dict(d: Dictionary) -> EmployeeScheduleData:
	var s := EmployeeScheduleData.new()
	s.schedule_id = str(d.get("schedule_id", ""))
	s.employee_id = str(d.get("employee_id", ""))
	s.working_days.clear()
	var wd: Variant = d.get("working_days", [0, 1, 2, 3, 4])
	if typeof(wd) == TYPE_ARRAY:
		for x in wd:
			s.working_days.append(int(x))
	s.shift_start_minute = int(d.get("shift_start_minute", 420))
	s.shift_end_minute = int(d.get("shift_end_minute", 900))
	s.break_start_minute = int(d.get("break_start_minute", 720))
	s.break_duration_minutes = maxi(0, int(d.get("break_duration_minutes", 30)))
	s.department_id = str(d.get("department_id", ""))
	s.workstation_id = str(d.get("workstation_id", ""))
	s.status = str(d.get("status", "ACTIVE"))
	return s
