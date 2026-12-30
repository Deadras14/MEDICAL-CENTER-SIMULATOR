class_name DiagnosticResultData
extends Resource
## Fictional administrative result-status record (RES-000001+).
## Strictly workflow status only — NO clinical measurements, NO diagnoses, NO reference ranges.

enum ResultStatus {
	PROCESSING,
	READY,
	COMPLETED,
	REQUIRES_REVIEW,
	CANCELLED,
	UNAVAILABLE,
}

@export var result_id: String = ""
@export var parent_order_id: String = ""
@export var patient_id: String = ""
@export var patient_name: String = ""
@export var visit_id: String = ""
@export var department_id: String = "laboratory"
@export var service_id: String = ""
@export var service_name: String = ""
@export var created_day: int = 1
@export var created_minute: int = 480
@export var status: ResultStatus = ResultStatus.PROCESSING
@export var verified: bool = false
@export var released: bool = false
@export var responsible_technician_id: String = ""
@export var administrative_notice: String = "Your requested service has been completed."


func get_status_label() -> String:
	return ResultStatus.keys()[int(status)]


func to_dict() -> Dictionary:
	return {
		"result_id": result_id,
		"parent_order_id": parent_order_id,
		"patient_id": patient_id,
		"patient_name": patient_name,
		"visit_id": visit_id,
		"department_id": department_id,
		"service_id": service_id,
		"service_name": service_name,
		"created_day": created_day,
		"created_minute": created_minute,
		"status": int(status),
		"verified": verified,
		"released": released,
		"responsible_technician_id": responsible_technician_id,
		"administrative_notice": administrative_notice,
	}


static func from_dict(d: Dictionary) -> DiagnosticResultData:
	var r := DiagnosticResultData.new()
	r.result_id = str(d.get("result_id", ""))
	r.parent_order_id = str(d.get("parent_order_id", ""))
	r.patient_id = str(d.get("patient_id", ""))
	r.patient_name = str(d.get("patient_name", ""))
	r.visit_id = str(d.get("visit_id", ""))
	r.department_id = str(d.get("department_id", "laboratory"))
	r.service_id = str(d.get("service_id", ""))
	r.service_name = str(d.get("service_name", ""))
	r.created_day = int(d.get("created_day", 1))
	r.created_minute = int(d.get("created_minute", 480))
	r.status = int(d.get("status", ResultStatus.PROCESSING)) as ResultStatus
	r.verified = bool(d.get("verified", false))
	r.released = bool(d.get("released", false))
	r.responsible_technician_id = str(d.get("responsible_technician_id", ""))
	r.administrative_notice = str(d.get("administrative_notice", "Your requested service has been completed."))
	return r
