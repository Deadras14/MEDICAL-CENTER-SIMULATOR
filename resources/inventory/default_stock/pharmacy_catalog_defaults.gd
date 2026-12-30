class_name PharmacyCatalogDefaults
extends RefCounted
## Provides the starter catalog of 12 purely fictional RHU pharmacy & clinic supply items (PHR-000001..000012).
## All product names, costs (PHP), and shelf lives are invented entertainment gameplay data.

static func get_starter_items() -> Array[Dictionary]:
	return [
		{
			"sku": "PHR-000001", "display_name": "Basic Care Pack A", "brand_label": "San Isidro Wellness",
			"category": InventoryItemData.ItemCategory.FICTIONAL_MEDICINE_PACK,
			"description": "Standard fictional general care supply pack for RHU visits.",
			"unit_type": "pack", "package_size": 1, "initial_stock": 35, "min_stock": 10, "preferred": 40, "max": 100, "reorder": 20,
			"cost": 120, "value": 160, "location": "PHARMACY-SHELF-01", "storage": InventoryItemData.StorageClass.GENERAL_SHELF,
			"exp_enabled": true, "shelf_life": 30,
		},
		{
			"sku": "PHR-000002", "display_name": "Basic Care Pack B", "brand_label": "Bayanihan Care",
			"category": InventoryItemData.ItemCategory.FICTIONAL_MEDICINE_PACK,
			"description": "Secondary fictional care supply bundle for community clinic orders.",
			"unit_type": "pack", "package_size": 1, "initial_stock": 30, "min_stock": 10, "preferred": 35, "max": 90, "reorder": 20,
			"cost": 140, "value": 185, "location": "PHARMACY-SHELF-01", "storage": InventoryItemData.StorageClass.GENERAL_SHELF,
			"exp_enabled": true, "shelf_life": 30,
		},
		{
			"sku": "PHR-000003", "display_name": "Comfort Pack Blue", "brand_label": "Luzon Clinic Line",
			"category": InventoryItemData.ItemCategory.BASIC_CARE_SUPPLIES,
			"description": "Fictional patient comfort supply kit for routine consultations.",
			"unit_type": "pack", "package_size": 1, "initial_stock": 25, "min_stock": 8, "preferred": 30, "max": 80, "reorder": 15,
			"cost": 110, "value": 150, "location": "PHARMACY-SHELF-01", "storage": InventoryItemData.StorageClass.GENERAL_SHELF,
			"exp_enabled": true, "shelf_life": 45,
		},
		{
			"sku": "PHR-000004", "display_name": "Hygiene Kit", "brand_label": "CleanTown Essentials",
			"category": InventoryItemData.ItemCategory.HYGIENE_SUPPLIES,
			"description": "Fictional personal hygiene & sanitation starter kit.",
			"unit_type": "kit", "package_size": 1, "initial_stock": 40, "min_stock": 12, "preferred": 45, "max": 120, "reorder": 25,
			"cost": 85, "value": 120, "location": "PHARMACY-SHELF-01", "storage": InventoryItemData.StorageClass.GENERAL_SHELF,
			"exp_enabled": false, "shelf_life": 0,
		},
		{
			"sku": "PHR-000005", "display_name": "Dental Care Kit", "brand_label": "SmilePH Supplies",
			"category": InventoryItemData.ItemCategory.DENTAL_CARE_SUPPLIES,
			"description": "Fictional dental clinic supply pack for Stage 1 dental room.",
			"unit_type": "kit", "package_size": 1, "initial_stock": 22, "min_stock": 8, "preferred": 30, "max": 70, "reorder": 15,
			"cost": 180, "value": 240, "location": "PHARMACY-DRAWER-01", "storage": InventoryItemData.StorageClass.DRAWER_STORAGE,
			"exp_enabled": true, "shelf_life": 60,
		},
		{
			"sku": "PHR-000006", "display_name": "Clinic Supply Kit", "brand_label": "San Isidro Medical",
			"category": InventoryItemData.ItemCategory.GENERAL_CLINIC_SUPPLIES,
			"description": "General-purpose fictional clinic room replenishment box.",
			"unit_type": "box", "package_size": 1, "initial_stock": 28, "min_stock": 10, "preferred": 35, "max": 85, "reorder": 20,
			"cost": 150, "value": 200, "location": "PHARMACY-CABINET-01", "storage": InventoryItemData.StorageClass.CABINET,
			"exp_enabled": false, "shelf_life": 0,
		},
		{
			"sku": "PHR-000007", "display_name": "Diagnostic Supply Pack", "brand_label": "Metro Diagnostics",
			"category": InventoryItemData.ItemCategory.DIAGNOSTIC_CONSUMABLES,
			"description": "Fictional consumable pack for basic RHU diagnostic stations.",
			"unit_type": "pack", "package_size": 1, "initial_stock": 20, "min_stock": 8, "preferred": 25, "max": 60, "reorder": 15,
			"cost": 210, "value": 280, "location": "PHARMACY-DRAWER-01", "storage": InventoryItemData.StorageClass.DRAWER_STORAGE,
			"exp_enabled": true, "shelf_life": 40,
		},
		{
			"sku": "PHR-000008", "display_name": "Patient Support Pack", "brand_label": "Bayanihan Care",
			"category": InventoryItemData.ItemCategory.BASIC_CARE_SUPPLIES,
			"description": "Fictional take-home care bundle issued after consultation.",
			"unit_type": "pack", "package_size": 1, "initial_stock": 30, "min_stock": 10, "preferred": 35, "max": 90, "reorder": 20,
			"cost": 130, "value": 175, "location": "PHARMACY-COUNTER-01", "storage": InventoryItemData.StorageClass.GENERAL_SHELF,
			"exp_enabled": true, "shelf_life": 35,
		},
		{
			"sku": "PHR-000009", "display_name": "General Medical Supply Box", "brand_label": "Community Wholesale",
			"category": InventoryItemData.ItemCategory.GENERAL_CLINIC_SUPPLIES,
			"description": "Bulk fictional clinic supply assortment for treatment rooms.",
			"unit_type": "box", "package_size": 1, "initial_stock": 18, "min_stock": 6, "preferred": 24, "max": 60, "reorder": 12,
			"cost": 260, "value": 340, "location": "PHARMACY-CABINET-01", "storage": InventoryItemData.StorageClass.CABINET,
			"exp_enabled": false, "shelf_life": 0,
		},
		{
			"sku": "PHR-000010", "display_name": "Dressing Supply Pack", "brand_label": "FirstCare PH",
			"category": InventoryItemData.ItemCategory.FIRST_AID_PACKS,
			"description": "Fictional basic first-aid & dressing supply bundle.",
			"unit_type": "pack", "package_size": 1, "initial_stock": 26, "min_stock": 10, "preferred": 30, "max": 80, "reorder": 15,
			"cost": 145, "value": 195, "location": "PHARMACY-DRAWER-01", "storage": InventoryItemData.StorageClass.DRAWER_STORAGE,
			"exp_enabled": true, "shelf_life": 50,
		},
		{
			"sku": "PHR-000011", "display_name": "Cold-Storage Sample Pack", "brand_label": "CoolChain PH",
			"category": InventoryItemData.ItemCategory.COLD_STORAGE_PACKS,
			"description": "Fictional cold-storage category pack stored inside the pharmacy fridge.",
			"unit_type": "pack", "package_size": 1, "initial_stock": 15, "min_stock": 5, "preferred": 20, "max": 45, "reorder": 10,
			"cost": 320, "value": 420, "location": "PHARMACY-FRIDGE-01", "storage": InventoryItemData.StorageClass.COLD_STORAGE,
			"exp_enabled": true, "shelf_life": 20,
		},
		{
			"sku": "PHR-000012", "display_name": "Dispensing Bag Bundle", "brand_label": "San Isidro Packaging",
			"category": InventoryItemData.ItemCategory.PACKAGING_MATERIALS,
			"description": "Fictional paper dispensing bags for pharmacy order handovers.",
			"unit_type": "bundle", "package_size": 1, "initial_stock": 50, "min_stock": 15, "preferred": 60, "max": 150, "reorder": 30,
			"cost": 45, "value": 60, "location": "PHARMACY-COUNTER-01", "storage": InventoryItemData.StorageClass.GENERAL_SHELF,
			"exp_enabled": false, "shelf_life": 0,
		},
	]
