class_name DentalServiceManager
extends Node
## Manages fictional dental service definitions, non-clinical dialogue scripts, and abstract service progress steps.

var _services: Dictionary = {} # service_id -> DentalServiceData

const DIALOGUE_LINES: Array[Dictionary] = [
	{"speaker": "DENTIST", "text": "Good morning. Welcome to the San Isidro RHU Dental Department."},
	{"speaker": "PATIENT", "text": "Good morning. I am here for my scheduled dental visit."},
	{"speaker": "DENTIST", "text": "Thank you. Our room and supplies are ready — we will now proceed with your visit."},
	{"speaker": "PATIENT", "text": "Thank you, doctor."},
]

const ABSTRACT_STEPS: PackedStringArray = [
	"1. Confirm patient check-in & chair comfort",
	"2. Verify fictional dental supply kit readiness",
	"3. Run abstract dental service activity",
	"4. Record non-clinical visit summary & wrap up",
]


func _ready() -> void:
	if _services.is_empty():
		load_default_services()


func load_default_services() -> void:
	_services.clear()
	for s in DentalServiceData.get_default_services():
		_services[s.service_id] = s


func get_service(service_id: String) -> DentalServiceData:
	return _services.get(service_id, null) as DentalServiceData


func get_all_services() -> Array[DentalServiceData]:
	var out: Array[DentalServiceData] = []
	var keys := _services.keys()
	keys.sort()
	for k in keys:
		out.append(_services[k] as DentalServiceData)
	return out


func get_dialogue_lines() -> Array[Dictionary]:
	return DIALOGUE_LINES.duplicate(true)


func get_abstract_steps() -> PackedStringArray:
	return ABSTRACT_STEPS
