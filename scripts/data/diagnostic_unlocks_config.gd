class_name DiagnosticUnlocksConfig
extends Resource
## Configurable facility-stage unlock requirements for Laboratory & Diagnostic equipment/services.

@export var stage_1_equipment: Array[String] = ["EQ-MONITOR-01", "EQ-ECG-01"]
@export var stage_2_equipment: Array[String] = ["EQ-LAB-BENCH-01", "EQ-LAB-MICROSCOPE-01", "EQ-LAB-CENTRIFUGE-01"]
@export var stage_3_equipment: Array[String] = ["EQ-ULTRASOUND-01"]
@export var stage_4_equipment: Array[String] = ["EQ-XRAY-01"]
@export var stage_5_equipment: Array[String] = ["EQ-CT-01"]


func get_required_stage(equipment_id: String) -> int:
	if equipment_id in stage_1_equipment:
		return 1
	if equipment_id in stage_2_equipment:
		return 2
	if equipment_id in stage_3_equipment:
		return 3
	if equipment_id in stage_4_equipment:
		return 4
	if equipment_id in stage_5_equipment:
		return 5
	return 1
