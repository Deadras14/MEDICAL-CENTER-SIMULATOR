class_name PatientProfileData
extends Resource
## Permanent fictional patient profile record (ID format: RHU-000001).

const VALID_AGE_CATEGORIES: Array[String] = ["Child", "Teen", "Adult", "Senior"]

@export var patient_id: String = ""
@export var display_name: String = ""
@export var preferred_name: String = ""
@export var age_category: String = "Adult"
@export var remarks: String = ""
@export var created_day: int = 1
@export var total_visits: int = 0
@export var last_visit_day: int = 0
@export var last_visit_category: String = ""
@export var archived: bool = false


func is_valid() -> bool:
	return not patient_id.strip_edges().is_empty() and not display_name.strip_edges().is_empty() and VALID_AGE_CATEGORIES.has(age_category)


func to_dict() -> Dictionary:
	return {
		"patient_id": patient_id,
		"display_name": display_name,
		"preferred_name": preferred_name,
		"age_category": age_category,
		"remarks": remarks,
		"created_day": created_day,
		"total_visits": total_visits,
		"last_visit_day": last_visit_day,
		"last_visit_category": last_visit_category,
		"archived": archived,
	}


static func from_dict(d: Dictionary) -> PatientProfileData:
	var p := PatientProfileData.new()
	p.patient_id = str(d.get("patient_id", ""))
	p.display_name = str(d.get("display_name", ""))
	p.preferred_name = str(d.get("preferred_name", ""))
	var ac := str(d.get("age_category", "Adult"))
	p.age_category = ac if VALID_AGE_CATEGORIES.has(ac) else "Adult"
	p.remarks = str(d.get("remarks", ""))
	p.created_day = maxi(1, int(d.get("created_day", 1)))
	p.total_visits = maxi(0, int(d.get("total_visits", 0)))
	p.last_visit_day = maxi(0, int(d.get("last_visit_day", 0)))
	p.last_visit_category = str(d.get("last_visit_category", ""))
	p.archived = bool(d.get("archived", false))
	return p
