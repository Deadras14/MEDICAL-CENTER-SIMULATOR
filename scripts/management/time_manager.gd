extends Node
## Authoritative offline simulation calendar, clock, and RHU operating hours manager.
## Never relies on physical device clock for gameplay scheduling.

signal minute_changed(day: int, minute_of_day: int)
signal day_changed(new_day: int)
signal operating_status_changed(status: String)

const WEEKDAY_NAMES: Array[String] = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]

# Configurable RHU operating hours (minutes since midnight): Mon-Fri 07:00-17:00, Sat 07:00-12:00, Sun Closed
var operating_hours: Dictionary = {
	0: {"open": 420, "close": 1020, "enabled": true}, # Mon 07:00 - 17:00
	1: {"open": 420, "close": 1020, "enabled": true}, # Tue
	2: {"open": 420, "close": 1020, "enabled": true}, # Wed
	3: {"open": 420, "close": 1020, "enabled": true}, # Thu
	4: {"open": 420, "close": 1020, "enabled": true}, # Fri
	5: {"open": 420, "close": 720, "enabled": true},  # Sat 07:00 - 12:00
	6: {"open": 0, "close": 0, "enabled": false},     # Sun Closed
}

var current_day: int = 1
var current_minute: int = 480 # 08:00 AM
var minutes_per_real_second: float = 1.0 # 1 in-game minute per real second
var time_paused: bool = false

var _accum_sec: float = 0.0
var _last_status: String = "CLINIC OPEN"


func _process(delta: float) -> void:
	if time_paused or GameManager.current_state != GameManager.GameState.PLAYING:
		return
	_accum_sec += delta * minutes_per_real_second
	if _accum_sec >= 1.0:
		var whole := int(_accum_sec)
		_accum_sec -= float(whole)
		advance_minutes(whole)


func advance_minutes(delta_minutes: int) -> void:
	if delta_minutes <= 0:
		return
	current_minute += delta_minutes
	while current_minute >= 1440:
		current_minute -= 1440
		current_day += 1
		GameManager.current_day = current_day
		day_changed.emit(current_day)
	minute_changed.emit(current_day, current_minute)
	var st := get_operating_status()
	if st != _last_status:
		_last_status = st
		operating_status_changed.emit(st)


func set_simulation_time(day: int, minute_of_day: int) -> void:
	var old_day := current_day
	current_day = maxi(1, day)
	current_minute = clampi(minute_of_day, 0, 1439)
	GameManager.current_day = current_day
	if current_day != old_day:
		day_changed.emit(current_day)
	minute_changed.emit(current_day, current_minute)
	_last_status = get_operating_status()


func advance_to_next_day(start_minute: int = 420) -> void:
	set_simulation_time(current_day + 1, start_minute)


func get_weekday_index(day_num: int = -1) -> int:
	var d := current_day if day_num <= 0 else day_num
	return (d - 1) % 7


func get_date_key(day_num: int = -1) -> String:
	var d := current_day if day_num <= 0 else day_num
	return "day_%04d" % d


func get_date_string(day_num: int = -1) -> String:
	var d := current_day if day_num <= 0 else day_num
	return "Day %d (%s)" % [d, WEEKDAY_NAMES[get_weekday_index(d)]]


func format_minute(minute_of_day: int) -> String:
	var m := clampi(minute_of_day, 0, 1439)
	var hr24 := floori(float(m) / 60.0)
	var mins := m % 60
	var ampm := "AM" if hr24 < 12 else "PM"
	var hr12 := hr24 % 12
	if hr12 == 0:
		hr12 = 12
	return "%02d:%02d %s" % [hr12, mins, ampm]


func get_time_string() -> String:
	return format_minute(current_minute)


func get_hours_for_day(day_num: int = -1) -> Dictionary:
	var wd := get_weekday_index(day_num)
	return operating_hours.get(wd, {"open": 0, "close": 0, "enabled": false})


func is_within_operating_hours(day_num: int, start_min: int, end_min: int) -> bool:
	var cfg := get_hours_for_day(day_num)
	if not bool(cfg.get("enabled", false)):
		return false
	return start_min >= int(cfg["open"]) and end_min <= int(cfg["close"]) and end_min > start_min


func get_operating_status() -> String:
	var cfg := get_hours_for_day(current_day)
	if not bool(cfg.get("enabled", false)):
		return "CLINIC CLOSED"
	var open_m := int(cfg["open"])
	var close_m := int(cfg["close"])
	if current_minute < open_m or current_minute >= close_m:
		return "CLINIC CLOSED"
	if close_m - current_minute <= 30:
		return "CLOSING SOON"
	return "CLINIC OPEN"


func serialize() -> Dictionary:
	return {
		"current_day": current_day,
		"current_minute": current_minute,
		"minutes_per_real_second": minutes_per_real_second,
	}


func deserialize(d: Dictionary) -> void:
	if d.is_empty():
		return
	current_day = maxi(1, int(d.get("current_day", 1)))
	current_minute = clampi(int(d.get("current_minute", 480)), 0, 1439)
	minutes_per_real_second = clampf(float(d.get("minutes_per_real_second", 1.0)), 0.1, 30.0)
	GameManager.current_day = current_day
	_last_status = get_operating_status()
