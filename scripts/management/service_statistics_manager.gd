class_name ServiceStatisticsManager
extends Node
## Authoritative Phase 4 management simulation statistics and Phase 9 reward/economy event emitter.

signal statistics_updated()
signal management_reward_event(event_type: String, points: int, context: Dictionary)

var total_encounters: int = 0
var completed_encounters: int = 0
var cancelled_encounters: int = 0
var rescheduled_encounters: int = 0
var follow_up_appointments: int = 0
var referral_count: int = 0
var patient_departures: int = 0
var management_service_points: int = 0
var department_counts: Dictionary = {}
var room_usage_counts: Dictionary = {}
var _total_duration_minutes: int = 0
var _timed_encounters: int = 0


func record_encounter_started(encounter: ConsultationData) -> void:
	total_encounters += 1
	var dept := encounter.department_id
	department_counts[dept] = int(department_counts.get(dept, 0)) + 1
	var rid := encounter.assigned_room_id
	room_usage_counts[rid] = int(room_usage_counts.get(rid, 0)) + 1
	statistics_updated.emit()


func record_encounter_finished(encounter: ConsultationData) -> void:
	match encounter.outcome:
		ConsultationOutcome.OutcomeType.COMPLETED:
			completed_encounters += 1
			_add_points("ENCOUNTER_COMPLETED", 10, {"encounter_id": encounter.encounter_id, "department": encounter.department_id})
		ConsultationOutcome.OutcomeType.FOLLOW_UP_SCHEDULED:
			completed_encounters += 1
			follow_up_appointments += 1
			_add_points("FOLLOW_UP_SCHEDULED", 12, {"encounter_id": encounter.encounter_id})
		ConsultationOutcome.OutcomeType.REFERRED_TO_ANOTHER_DEPARTMENT:
			completed_encounters += 1
			referral_count += 1
			_add_points("DEPARTMENT_REFERRAL", 10, {"encounter_id": encounter.encounter_id})
		ConsultationOutcome.OutcomeType.RESCHEDULED:
			rescheduled_encounters += 1
		ConsultationOutcome.OutcomeType.CANCELLED, ConsultationOutcome.OutcomeType.NO_SERVICE_AVAILABLE:
			cancelled_encounters += 1

	if encounter.completion_minute >= encounter.start_minute and encounter.start_minute > 0:
		_total_duration_minutes += (encounter.completion_minute - encounter.start_minute)
		_timed_encounters += 1

	patient_departures += 1
	statistics_updated.emit()


func get_average_duration_minutes() -> float:
	if _timed_encounters <= 0:
		return 0.0
	return float(_total_duration_minutes) / float(_timed_encounters)


func _add_points(event_type: String, pts: int, ctx: Dictionary) -> void:
	management_service_points += pts
	management_reward_event.emit(event_type, pts, ctx)


func reset_all() -> void:
	total_encounters = 0
	completed_encounters = 0
	cancelled_encounters = 0
	rescheduled_encounters = 0
	follow_up_appointments = 0
	referral_count = 0
	patient_departures = 0
	management_service_points = 0
	department_counts.clear()
	room_usage_counts.clear()
	_total_duration_minutes = 0
	_timed_encounters = 0
	statistics_updated.emit()


func serialize() -> Dictionary:
	return {
		"total_encounters": total_encounters,
		"completed_encounters": completed_encounters,
		"cancelled_encounters": cancelled_encounters,
		"rescheduled_encounters": rescheduled_encounters,
		"follow_up_appointments": follow_up_appointments,
		"referral_count": referral_count,
		"patient_departures": patient_departures,
		"management_service_points": management_service_points,
		"department_counts": department_counts.duplicate(),
		"room_usage_counts": room_usage_counts.duplicate(),
		"total_duration_minutes": _total_duration_minutes,
		"timed_encounters": _timed_encounters,
	}


func deserialize(d: Dictionary) -> void:
	total_encounters = int(d.get("total_encounters", 0))
	completed_encounters = int(d.get("completed_encounters", 0))
	cancelled_encounters = int(d.get("cancelled_encounters", 0))
	rescheduled_encounters = int(d.get("rescheduled_encounters", 0))
	follow_up_appointments = int(d.get("follow_up_appointments", 0))
	referral_count = int(d.get("referral_count", 0))
	patient_departures = int(d.get("patient_departures", 0))
	management_service_points = int(d.get("management_service_points", 0))
	var dc: Variant = d.get("department_counts", {})
	department_counts = (dc as Dictionary).duplicate() if typeof(dc) == TYPE_DICTIONARY else {}
	var rc: Variant = d.get("room_usage_counts", {})
	room_usage_counts = (rc as Dictionary).duplicate() if typeof(rc) == TYPE_DICTIONARY else {}
	_total_duration_minutes = int(d.get("total_duration_minutes", 0))
	_timed_encounters = int(d.get("timed_encounters", 0))
	statistics_updated.emit()
