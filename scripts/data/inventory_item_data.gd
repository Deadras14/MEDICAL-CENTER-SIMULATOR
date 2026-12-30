class_name InventoryItemData
extends Resource
## Fictional pharmacy inventory item catalog & stock definition (SKU: PHR-000001+).
## Contains abstract gameplay inventory metadata only — no real clinical dosing or medical advice.

enum ItemCategory {
	FICTIONAL_MEDICINE_PACK,
	BASIC_CARE_SUPPLIES,
	FIRST_AID_PACKS,
	HYGIENE_SUPPLIES,
	DENTAL_CARE_SUPPLIES,
	DIAGNOSTIC_CONSUMABLES,
	GENERAL_CLINIC_SUPPLIES,
	COLD_STORAGE_PACKS,
	PACKAGING_MATERIALS,
}

enum StorageClass {
	GENERAL_SHELF,
	DRAWER_STORAGE,
	CABINET,
	RESTRICTED_STORAGE,
	COLD_STORAGE,
}

@export var item_id: String = ""
@export var sku: String = ""
@export var display_name: String = ""
@export var brand_label: String = "San Isidro Generic"
@export var category: ItemCategory = ItemCategory.BASIC_CARE_SUPPLIES
@export var description: String = ""
@export var unit_type: String = "pack"
@export var package_size: int = 1
@export var total_stock: int = 0
@export var reserved_stock: int = 0
@export var min_stock_level: int = 10
@export var preferred_stock_level: int = 30
@export var max_stock_level: int = 80
@export var reorder_quantity: int = 20
@export var purchase_cost_php: int = 120
@export var selling_value_php: int = 160
@export var default_location_id: String = "PHARMACY-SHELF-01"
@export var storage_class: StorageClass = StorageClass.GENERAL_SHELF
@export var expiration_tracking_enabled: bool = true
@export var default_shelf_life_days: int = 30
@export var facility_stage_required: int = 1
@export var is_active: bool = true


func get_available_stock() -> int:
	return maxi(0, total_stock - reserved_stock)


func get_category_label() -> String:
	return ItemCategory.keys()[clampi(int(category), 0, ItemCategory.size() - 1)].replace("_", " ").capitalize()


func get_storage_class_label() -> String:
	return StorageClass.keys()[clampi(int(storage_class), 0, StorageClass.size() - 1)].replace("_", " ").capitalize()


func get_stock_status_label() -> String:
	var avail := get_available_stock()
	if avail <= 0:
		return "OUT_OF_STOCK"
	if avail < min_stock_level:
		return "LOW_STOCK"
	return "AVAILABLE"


func to_dict() -> Dictionary:
	return {
		"item_id": item_id,
		"sku": sku,
		"display_name": display_name,
		"brand_label": brand_label,
		"category": int(category),
		"description": description,
		"unit_type": unit_type,
		"package_size": package_size,
		"total_stock": total_stock,
		"reserved_stock": reserved_stock,
		"min_stock_level": min_stock_level,
		"preferred_stock_level": preferred_stock_level,
		"max_stock_level": max_stock_level,
		"reorder_quantity": reorder_quantity,
		"purchase_cost_php": purchase_cost_php,
		"selling_value_php": selling_value_php,
		"default_location_id": default_location_id,
		"storage_class": int(storage_class),
		"expiration_tracking_enabled": expiration_tracking_enabled,
		"default_shelf_life_days": default_shelf_life_days,
		"facility_stage_required": facility_stage_required,
		"is_active": is_active,
	}


static func from_dict(d: Dictionary) -> InventoryItemData:
	var it := InventoryItemData.new()
	it.item_id = str(d.get("item_id", ""))
	it.sku = str(d.get("sku", it.item_id))
	it.display_name = str(d.get("display_name", ""))
	it.brand_label = str(d.get("brand_label", "San Isidro Generic"))
	it.category = clampi(int(d.get("category", 0)), 0, ItemCategory.size() - 1) as ItemCategory
	it.description = str(d.get("description", ""))
	it.unit_type = str(d.get("unit_type", "pack"))
	it.package_size = maxi(1, int(d.get("package_size", 1)))
	it.total_stock = maxi(0, int(d.get("total_stock", 0)))
	it.reserved_stock = maxi(0, int(d.get("reserved_stock", 0)))
	it.min_stock_level = maxi(0, int(d.get("min_stock_level", 10)))
	it.preferred_stock_level = maxi(1, int(d.get("preferred_stock_level", 30)))
	it.max_stock_level = maxi(1, int(d.get("max_stock_level", 80)))
	it.reorder_quantity = maxi(1, int(d.get("reorder_quantity", 20)))
	it.purchase_cost_php = maxi(0, int(d.get("purchase_cost_php", 120)))
	it.selling_value_php = maxi(0, int(d.get("selling_value_php", 160)))
	it.default_location_id = str(d.get("default_location_id", "PHARMACY-SHELF-01"))
	it.storage_class = clampi(int(d.get("storage_class", 0)), 0, StorageClass.size() - 1) as StorageClass
	it.expiration_tracking_enabled = bool(d.get("expiration_tracking_enabled", true))
	it.default_shelf_life_days = maxi(1, int(d.get("default_shelf_life_days", 30)))
	it.facility_stage_required = maxi(1, int(d.get("facility_stage_required", 1)))
	it.is_active = bool(d.get("is_active", true))
	return it
