class_name StockAlertManager
extends Node
## Generates deduplicated LOW_STOCK, OUT_OF_STOCK, and EXPIRED_BATCH alerts plus reorder recommendations.

signal alert_raised(alert: Dictionary)
signal alert_resolved(alert_key: String)

var _active_alerts: Dictionary = {} # alert_key -> Dictionary
var alert_history_count: int = 0


func evaluate_item(item: InventoryItemData) -> void:
	if item == null or not item.is_active:
		return
	var avail := item.get_available_stock()
	var low_key := "LOW_STOCK:" + item.item_id
	var oos_key := "OUT_OF_STOCK:" + item.item_id

	if avail <= 0:
		_resolve_if_present(low_key)
		_raise_once(oos_key, "OUT_OF_STOCK", item.item_id, "%s (%s) is OUT OF STOCK! Reorder %d units." % [item.display_name, item.sku, get_recommended_reorder_qty(item)])
	elif avail < item.min_stock_level:
		_resolve_if_present(oos_key)
		_raise_once(low_key, "LOW_STOCK", item.item_id, "%s (%s) is LOW (%d/%d min). Suggested reorder: %d." % [item.display_name, item.sku, avail, item.min_stock_level, get_recommended_reorder_qty(item)])
	else:
		_resolve_if_present(low_key)
		_resolve_if_present(oos_key)


func raise_expiration_alert(batch: InventoryBatchData, item_name: String, expired_qty: int) -> void:
	var key := "EXPIRED:" + batch.batch_id
	_raise_once(key, "EXPIRED_BATCH", batch.item_id, "Batch %s of %s expired (%d units removed from available stock)." % [batch.batch_id, item_name, expired_qty])


func _raise_once(key: String, alert_type: String, item_id: String, message: String) -> void:
	if _active_alerts.has(key):
		return
	var alert := {
		"key": key,
		"type": alert_type,
		"item_id": item_id,
		"message": message,
		"day": TimeManager.current_day if has_node("/root/TimeManager") else 1,
		"minute": TimeManager.current_minute if has_node("/root/TimeManager") else 480,
	}
	_active_alerts[key] = alert
	alert_history_count += 1
	alert_raised.emit(alert)


func _resolve_if_present(key: String) -> void:
	if _active_alerts.has(key):
		_active_alerts.erase(key)
		alert_resolved.emit(key)


func get_recommended_reorder_qty(item: InventoryItemData) -> int:
	if item == null:
		return 0
	var gap := item.preferred_stock_level - item.get_available_stock()
	return maxi(item.reorder_quantity, gap)


func get_active_alerts() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var keys := _active_alerts.keys()
	keys.sort()
	for k in keys:
		out.append(_active_alerts[k])
	return out


func get_active_alert_count() -> int:
	return _active_alerts.size()


func clear_all() -> void:
	_active_alerts.clear()
	alert_history_count = 0


func serialize() -> Dictionary:
	return {"schema_version": 1, "active_alerts": _active_alerts.duplicate(true), "alert_history_count": alert_history_count}


func deserialize(d: Dictionary) -> void:
	_active_alerts = (d.get("active_alerts", {}) as Dictionary).duplicate(true)
	alert_history_count = maxi(0, int(d.get("alert_history_count", 0)))
