class_name ConsultationOutcomeManager
extends Node
## Executes non-clinical encounter outcomes and coordinates AppointmentManager, ReceptionManager, and VisitManager.

signal outcome_applied(encounter: ConsultationData, outcome: ConsultationOutcome.OutcomeType, extra: Dictionary)

var _reception: ReceptionManager = null


func bind_reception(rec: ReceptionManager) -> void:
	_reception = rec


func apply_outcome(encounter: ConsultationData, outcome: ConsultationOutcome.OutcomeType, params: Dictionary = {}) -> Dictionary:
	if encounter == null:
		return {"ok": false, "error": "Encounter is null."}
	if outcome == ConsultationOutcome.OutcomeType.NONE:
		return {"ok": false, "error": "No outcome selected."}

	var extra: Dictionary = {}

	match outcome:
		ConsultationOutcome.OutcomeType.COMPLETED:
			encounter.outcome = outcome
			encounter.outcome_notes = str(params.get("notes", "Fictional service completed."))

		ConsultationOutcome.OutcomeType.FOLLOW_UP_SCHEDULED:
			if _reception == null or _reception.appointment_mgr == null:
				return {"ok": false, "error": "AppointmentManager not bound."}
			var next_day := int(params.get("follow_up_day", (TimeManager.current_day + 1) if has_node("/root/TimeManager") else 2))
			var next_min := int(params.get("follow_up_minute", 540))
			var svc_id := str(params.get("follow_up_service_id", "follow_up_visit"))
			var bres := _reception.appointment_mgr.book_appointment(encounter.patient_id, svc_id, next_day, next_min, int(GameManager.current_stage))
			if not bool(bres["ok"]):
				return {"ok": false, "error": "Follow-up booking failed: " + str(bres["error"])}
			var apt: AppointmentData = bres["appointment"]
			encounter.outcome = outcome
			encounter.outcome_notes = "Follow-up scheduled: %s (Day %d)" % [apt.appointment_id, next_day]
			extra["appointment"] = apt

		ConsultationOutcome.OutcomeType.REFERRED_TO_ANOTHER_DEPARTMENT:
			var target_service_id := str(params.get("referral_service_id", "medicine_pharmacy"))
			var svc := ServiceCatalog.get_service(target_service_id)
			if svc == null or not svc.enabled or svc.facility_stage_required > int(GameManager.current_stage):
				return {"ok": false, "error": "Target referral service '%s' is locked or invalid." % target_service_id}
			encounter.outcome = outcome
			encounter.outcome_notes = "Referred to %s (%s)" % [svc.display_name, svc.department_id]
			extra["referral_service_id"] = svc.service_id
			extra["referral_department_id"] = svc.department_id

		ConsultationOutcome.OutcomeType.RESCHEDULED:
			if _reception == null or _reception.appointment_mgr == null:
				return {"ok": false, "error": "AppointmentManager not bound."}
			var r_day := int(params.get("reschedule_day", (TimeManager.current_day + 1) if has_node("/root/TimeManager") else 2))
			var r_min := int(params.get("reschedule_minute", 600))
			var bres := _reception.appointment_mgr.book_appointment(encounter.patient_id, encounter.service_id, r_day, r_min, int(GameManager.current_stage))
			if not bool(bres["ok"]):
				return {"ok": false, "error": "Reschedule failed: " + str(bres["error"])}
			encounter.outcome = outcome
			encounter.outcome_notes = "Visit rescheduled to Day %d (%s)" % [r_day, (bres["appointment"] as AppointmentData).appointment_id]
			extra["appointment"] = bres["appointment"]

		ConsultationOutcome.OutcomeType.CANCELLED:
			encounter.outcome = outcome
			encounter.outcome_notes = str(params.get("notes", "Encounter cancelled."))

		ConsultationOutcome.OutcomeType.NO_SERVICE_AVAILABLE:
			encounter.outcome = outcome
			encounter.outcome_notes = str(params.get("notes", "Required room or resource unavailable."))

	outcome_applied.emit(encounter, outcome, extra)
	return {"ok": true, "error": "", "extra": extra}
