class_name ServiceCatalog
extends RefCounted
## Loads and queries unlocked RHU ServiceDefinition resources by facility stage.

const SERVICE_PATHS: Array[String] = [
	"res://resources/services/general_consultation.tres",
	"res://resources/services/basic_treatment.tres",
	"res://resources/services/dental_visit.tres",
	"res://resources/services/preventive_visit.tres",
	"res://resources/services/medicine_pharmacy.tres",
	"res://resources/services/follow_up_visit.tres",
	"res://resources/services/laboratory/lab_general.tres",
	"res://resources/services/diagnostic/diag_basic.tres",
]

static var _cache: Dictionary = {}


static func _ensure_loaded() -> void:
	if not _cache.is_empty():
		return
	for p in SERVICE_PATHS:
		if ResourceLoader.exists(p):
			var sd := load(p) as ServiceDefinition
			if sd != null and not sd.service_id.is_empty():
				_cache[sd.service_id] = sd


static func get_service(service_id: String) -> ServiceDefinition:
	_ensure_loaded()
	return _cache.get(service_id, null) as ServiceDefinition


static func get_available_services(facility_stage: int = 1) -> Array[ServiceDefinition]:
	_ensure_loaded()
	var out: Array[ServiceDefinition] = []
	for sid in _cache:
		var sd: ServiceDefinition = _cache[sid]
		if sd.enabled and sd.facility_stage_required <= facility_stage:
			out.append(sd)
	return out


static func is_department_available(department_id: String, facility_stage: int = 1) -> bool:
	for sd in get_available_services(facility_stage):
		if sd.department_id == department_id:
			return true
	return false


static func get_ticket_prefix_for_department(department_id: String) -> String:
	_ensure_loaded()
	for sid in _cache:
		var sd: ServiceDefinition = _cache[sid]
		if sd.department_id == department_id:
			return sd.ticket_prefix
	return "GEN"


static func get_slot_capacity_for_department(department_id: String) -> int:
	_ensure_loaded()
	for sid in _cache:
		var sd: ServiceDefinition = _cache[sid]
		if sd.department_id == department_id:
			return maxi(1, sd.max_slot_capacity)
	return 1
