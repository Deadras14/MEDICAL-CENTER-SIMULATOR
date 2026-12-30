class_name StockLocationManager
extends Node
## Manages physical RHU pharmacy storage locations (shelves, drawers, cabinet, fridge, counter) and capacity.

signal location_updated(location_id: String, occupied: int, capacity: int)

var _locations: Dictionary = {} # location_id -> Dictionary


func _ready() -> void:
	if _locations.is_empty():
		register_default_locations()


func register_default_locations() -> void:
	register_location("PHARMACY-SHELF-01", "Pharmacy Wall Shelving 01", InventoryItemData.StorageClass.GENERAL_SHELF, 350, "PharmacyRoom")
	register_location("PHARMACY-DRAWER-01", "Medicine Drawer Wall 01", InventoryItemData.StorageClass.DRAWER_STORAGE, 260, "PharmacyRoom")
	register_location("PHARMACY-CABINET-01", "Supply Storage Cabinet 01", InventoryItemData.StorageClass.CABINET, 250, "PharmacyRoom")
	register_location("PHARMACY-FRIDGE-01", "Cold-Storage Fridge 01", InventoryItemData.StorageClass.COLD_STORAGE, 120, "PharmacyRoom")
	register_location("PHARMACY-COUNTER-01", "Dispensing Counter Stock", InventoryItemData.StorageClass.GENERAL_SHELF, 220, "PharmacyRoom")


func register_location(loc_id: String, display_name: String, storage_class: InventoryItemData.StorageClass, capacity: int, room_ref: String) -> void:
	_locations[loc_id] = {
		"location_id": loc_id,
		"display_name": display_name,
		"storage_class": int(storage_class),
		"capacity": maxi(1, capacity),
		"occupied": 0,
		"available": true,
		"room_ref": room_ref,
	}


func has_location(loc_id: String) -> bool:
	return _locations.has(loc_id)


func get_location(loc_id: String) -> Dictionary:
	return _locations.get(loc_id, {})


func get_all_locations() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var keys := _locations.keys()
	keys.sort()
	for k in keys:
		out.append(_locations[k])
	return out


func can_accept_stock(loc_id: String, qty: int) -> Dictionary:
	if not _locations.has(loc_id):
		return {"ok": false, "error": "Invalid storage location: %s" % loc_id}
	var loc: Dictionary = _locations[loc_id]
	if not bool(loc["available"]):
		return {"ok": false, "error": "Storage location %s is unavailable." % loc_id}
	if int(loc["occupied"]) + qty > int(loc["capacity"]):
		return {"ok": false, "error": "Storage location %s lacks capacity (%d/%d)." % [loc_id, int(loc["occupied"]), int(loc["capacity"])]}
	return {"ok": true, "error": ""}


func recalculate_occupancy(batches: Array[InventoryBatchData]) -> void:
	for k in _locations:
		(_locations[k] as Dictionary)["occupied"] = 0
	for b in batches:
		if b.is_usable() and _locations.has(b.location_id):
			var loc: Dictionary = _locations[b.location_id]
			loc["occupied"] = int(loc["occupied"]) + b.remaining_quantity
	for k in _locations:
		var loc: Dictionary = _locations[k]
		location_updated.emit(k, int(loc["occupied"]), int(loc["capacity"]))


func get_fill_ratio(loc_id: String) -> float:
	if not _locations.has(loc_id):
		return 0.0
	var loc: Dictionary = _locations[loc_id]
	return clampf(float(loc["occupied"]) / maxf(1.0, float(loc["capacity"])), 0.0, 1.0)


func serialize() -> Dictionary:
	return {"schema_version": 1, "locations": _locations.duplicate(true)}


func deserialize(d: Dictionary) -> void:
	var raw: Variant = d.get("locations", {})
	if typeof(raw) == TYPE_DICTIONARY and not (raw as Dictionary).is_empty():
		_locations = (raw as Dictionary).duplicate(true)
	else:
		register_default_locations()
