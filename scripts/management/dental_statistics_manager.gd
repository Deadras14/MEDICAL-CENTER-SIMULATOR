class_name DentalStatisticsManager
extends Node
## Tracks fictional operational performance metrics for the RHU Dental Department.

signal dental_service_revenue_event(encounter_id: String, fee_php: int)

var _encounters_ref: Callable = Callable()
var _room_mgr: DentalRoomManager = null
var supplies_consumed_total: int = 0
var inventory_shortages_count: int = 0


func bind_sources(get_encounters_cb: Callable, room_mgr: DentalRoomManager) -> void:
	_encounters_ref = get_encounters_cb
	_room_mgr = room_mgr


func record_supply_consumed(qty: int) -> void:
	supplies_consumed_total += maxi(0, qty)


func record_shortage() -> void:
	inventory_shortages_count += 1


func get_summary() -> Dictionary:
	var encs: Array = _encounters_ref.call() if _encounters_ref.is_valid() else []
	var completed := 0
	var cancelled := 0
	var followups := 0
	var active := 0
	var dur_total := 0
	for raw in encs:
		var e := raw as DentalEncounterData
		if e == null:
			continue
		if e.state == DentalEncounterData.EncounterState.COMPLETED:
			completed += 1
			dur_total += maxi(1, e.completion_minute - e.start_minute) if e.start_minute > 0 else 15
		elif e.state == DentalEncounterData.EncounterState.FOLLOWUP_REQUIRED:
			completed += 1
			followups += 1
			dur_total += maxi(1, e.completion_minute - e.start_minute) if e.start_minute > 0 else 15
		elif e.state == DentalEncounterData.EncounterState.CANCELLED:
			cancelled += 1
		else:
			active += 1

	var avail_rooms := 0
	var total_rooms := 0
	if _room_mgr != null:
		for r in _room_mgr.get_all_rooms():
			total_rooms += 1
			if _room_mgr.is_room_available(str(r["room_id"])):
				avail_rooms += 1

	return {
		"total_encounters": encs.size(),
		"active_encounters": active,
		"completed_encounters": completed,
		"cancelled_encounters": cancelled,
		"followup_appointments": followups,
		"avg_duration_minutes": int(round(float(dur_total) / maxf(1.0, float(completed)))) if completed > 0 else 0,
		"available_rooms": avail_rooms,
		"total_rooms": total_rooms,
		"supplies_consumed": supplies_consumed_total,
		"inventory_shortages": inventory_shortages_count,
	}


func serialize() -> Dictionary:
	return {
		"schema_version": 1,
		"supplies_consumed_total": supplies_consumed_total,
		"inventory_shortages_count": inventory_shortages_count,
		"snapshot": get_summary(),
	}


func deserialize(d: Dictionary) -> void:
	supplies_consumed_total = maxi(0, int(d.get("supplies_consumed_total", 0)))
	inventory_shortages_count = maxi(0, int(d.get("inventory_shortages_count", 0)))
