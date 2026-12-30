class_name SupplierManager
extends Node
## Manages the offline catalog of fictional Filipino healthcare supply distributors (SUP-001+).

var _suppliers: Dictionary = {} # supplier_id -> SupplierData
var next_supplier_number: int = 1


func _ready() -> void:
	if _suppliers.is_empty():
		register_default_suppliers()


func register_default_suppliers() -> void:
	_suppliers.clear()
	next_supplier_number = 1
	add_supplier("San Isidro Medical Supplies", 1.0, 20, 45, 300, 0.96, [])
	add_supplier("Bayanihan Health Products", 0.95, 35, 75, 500, 0.92, [])
	add_supplier("Luzon Healthcare Distribution", 1.05, 15, 35, 400, 0.98, [])
	add_supplier("Community Care Wholesale", 0.90, 45, 90, 800, 0.89, [])
	add_supplier("Metro Clinic Supply", 1.08, 15, 30, 350, 0.97, [])


func add_supplier(display_name: String, price_mult: float, del_min: int, del_max: int, min_order: int, reliability: float, catalog_ids: Array[String]) -> SupplierData:
	var sid := "SUP-%03d" % next_supplier_number
	next_supplier_number += 1
	var s := SupplierData.new()
	s.supplier_id = sid
	s.display_name = display_name
	s.price_multiplier = price_mult
	s.delivery_minutes_min = del_min
	s.delivery_minutes_max = del_max
	s.minimum_order_php = min_order
	s.reliability_rating = reliability
	s.catalog_item_ids = catalog_ids.duplicate()
	s.is_available = true
	s.service_status = "ACTIVE"
	_suppliers[sid] = s
	return s


func get_supplier(supplier_id: String) -> SupplierData:
	return _suppliers.get(supplier_id, null) as SupplierData


func get_all_suppliers(available_only: bool = false) -> Array[SupplierData]:
	var out: Array[SupplierData] = []
	var keys := _suppliers.keys()
	keys.sort()
	for k in keys:
		var s: SupplierData = _suppliers[k]
		if available_only and not s.is_available:
			continue
		out.append(s)
	return out


func serialize() -> Dictionary:
	var arr: Array = []
	for s in get_all_suppliers():
		arr.append(s.to_dict())
	return {"schema_version": 1, "next_supplier_number": next_supplier_number, "suppliers": arr}


func deserialize(d: Dictionary) -> void:
	var arr: Variant = d.get("suppliers", [])
	if typeof(arr) != TYPE_ARRAY or (arr as Array).is_empty():
		register_default_suppliers()
		return
	_suppliers.clear()
	next_supplier_number = maxi(1, int(d.get("next_supplier_number", 1)))
	for raw in arr:
		if typeof(raw) == TYPE_DICTIONARY:
			var s := SupplierData.from_dict(raw as Dictionary)
			if not s.supplier_id.is_empty():
				_suppliers[s.supplier_id] = s
