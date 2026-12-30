class_name DiagnosticStatisticsManager
extends Node
## Fictional operational statistics for the Diagnostic Department + Phase 9 economy signal hook.

signal diagnostic_service_revenue_event(order_id: String, amount_php: int)

var total_orders: int = 0
var completed_orders: int = 0
var cancelled_orders: int = 0
var supplies_consumed: int = 0
var maintenance_events: int = 0
var total_revenue_php: int = 0


func record_order_created() -> void:
	total_orders += 1


func record_order_completed(order_id: String, fee_php: int = 350) -> void:
	completed_orders += 1
	total_revenue_php += fee_php
	diagnostic_service_revenue_event.emit(order_id, fee_php)


func record_order_cancelled() -> void:
	cancelled_orders += 1


func record_supply_consumed(qty: int) -> void:
	supplies_consumed += maxi(0, qty)


func record_maintenance_event() -> void:
	maintenance_events += 1


func to_dict() -> Dictionary:
	return {
		"total_orders": total_orders,
		"completed_orders": completed_orders,
		"cancelled_orders": cancelled_orders,
		"supplies_consumed": supplies_consumed,
		"maintenance_events": maintenance_events,
		"total_revenue_php": total_revenue_php,
	}


func load_from_dict(d: Dictionary) -> void:
	total_orders = int(d.get("total_orders", 0))
	completed_orders = int(d.get("completed_orders", 0))
	cancelled_orders = int(d.get("cancelled_orders", 0))
	supplies_consumed = int(d.get("supplies_consumed", 0))
	maintenance_events = int(d.get("maintenance_events", 0))
	total_revenue_php = int(d.get("total_revenue_php", 0))


func clear_all() -> void:
	total_orders = 0
	completed_orders = 0
	cancelled_orders = 0
	supplies_consumed = 0
	maintenance_events = 0
	total_revenue_php = 0
