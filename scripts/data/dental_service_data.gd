class_name DentalServiceData
extends Resource
## Fictional dental service category definition (DENTAL-GENERAL, DENTAL-PREVENTIVE, DENTAL-FOLLOWUP, DENTAL-CONSULT).
## Contains abstract scheduling & supply gameplay parameters only — no clinical instructions.

@export var service_id: String = "DENTAL-GENERAL"
@export var display_name: String = "General Dental Visit"
@export var department_id: String = "dental"
@export var slot_duration_minutes: int = 20
@export var appointment_capacity: int = 1
@export var required_room_type: String = "dental_room"
@export var required_employee_role: String = "dentist"
@export var required_supply_sku: String = "PHR-000005"
@export var required_supply_qty: int = 1
@export var facility_stage_required: int = 1
@export var service_fee_php: int = 350


static func get_default_services() -> Array[DentalServiceData]:
	var specs := [
		["DENTAL-GENERAL", "General Dental Visit", 20, "PHR-000005", 1, 350],
		["DENTAL-PREVENTIVE", "Preventive Dental Visit", 20, "PHR-000005", 1, 300],
		["DENTAL-FOLLOWUP", "Dental Follow-up", 15, "PHR-000004", 1, 200],
		["DENTAL-CONSULT", "Dental Consultation", 15, "PHR-000008", 1, 250],
	]
	var out: Array[DentalServiceData] = []
	for s in specs:
		var d := DentalServiceData.new()
		d.service_id = str(s[0])
		d.display_name = str(s[1])
		d.slot_duration_minutes = int(s[2])
		d.required_supply_sku = str(s[3])
		d.required_supply_qty = int(s[4])
		d.service_fee_php = int(s[5])
		out.append(d)
	return out
