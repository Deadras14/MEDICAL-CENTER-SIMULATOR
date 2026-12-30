class_name SupplierData
extends Resource
## Fictional Filipino medical supply distributor profile (SUP-001+).

@export var supplier_id: String = ""
@export var display_name: String = ""
@export var catalog_item_ids: Array[String] = []
@export var price_multiplier: float = 1.0
@export var delivery_minutes_min: int = 30
@export var delivery_minutes_max: int = 90
@export var minimum_order_php: int = 500
@export var reliability_rating: float = 0.95
@export var is_available: bool = true
@export var service_status: String = "ACTIVE"


func supplies_item(item_id: String) -> bool:
	return catalog_item_ids.is_empty() or catalog_item_ids.has(item_id)


func get_unit_price(base_cost_php: int) -> int:
	return maxi(1, int(round(float(base_cost_php) * price_multiplier)))


func to_dict() -> Dictionary:
	return {
		"supplier_id": supplier_id,
		"display_name": display_name,
		"catalog_item_ids": catalog_item_ids.duplicate(),
		"price_multiplier": price_multiplier,
		"delivery_minutes_min": delivery_minutes_min,
		"delivery_minutes_max": delivery_minutes_max,
		"minimum_order_php": minimum_order_php,
		"reliability_rating": reliability_rating,
		"is_available": is_available,
		"service_status": service_status,
	}


static func from_dict(d: Dictionary) -> SupplierData:
	var s := SupplierData.new()
	s.supplier_id = str(d.get("supplier_id", ""))
	s.display_name = str(d.get("display_name", ""))
	var raw_cat: Variant = d.get("catalog_item_ids", [])
	if typeof(raw_cat) == TYPE_ARRAY:
		for x in raw_cat:
			s.catalog_item_ids.append(str(x))
	s.price_multiplier = maxf(0.1, float(d.get("price_multiplier", 1.0)))
	s.delivery_minutes_min = maxi(5, int(d.get("delivery_minutes_min", 30)))
	s.delivery_minutes_max = maxi(s.delivery_minutes_min, int(d.get("delivery_minutes_max", 90)))
	s.minimum_order_php = maxi(0, int(d.get("minimum_order_php", 500)))
	s.reliability_rating = clampf(float(d.get("reliability_rating", 0.95)), 0.0, 1.0)
	s.is_available = bool(d.get("is_available", true))
	s.service_status = str(d.get("service_status", "ACTIVE"))
	return s
