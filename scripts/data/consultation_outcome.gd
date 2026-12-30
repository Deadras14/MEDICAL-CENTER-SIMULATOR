class_name ConsultationOutcome
extends RefCounted
## Non-clinical fictional service outcomes for Phase 4 consultation and treatment encounters.

enum OutcomeType {
	NONE,
	COMPLETED,
	FOLLOW_UP_SCHEDULED,
	REFERRED_TO_ANOTHER_DEPARTMENT,
	RESCHEDULED,
	CANCELLED,
	NO_SERVICE_AVAILABLE,
}

const LABELS: Dictionary = {
	OutcomeType.NONE: "Pending",
	OutcomeType.COMPLETED: "Service Completed",
	OutcomeType.FOLLOW_UP_SCHEDULED: "Follow-Up Scheduled",
	OutcomeType.REFERRED_TO_ANOTHER_DEPARTMENT: "Referred to Another Department",
	OutcomeType.RESCHEDULED: "Rescheduled",
	OutcomeType.CANCELLED: "Cancelled",
	OutcomeType.NO_SERVICE_AVAILABLE: "No Service Available",
}

const DESCRIPTIONS: Dictionary = {
	OutcomeType.COMPLETED: "The fictional service encounter is complete. Patient proceeds to exit.",
	OutcomeType.FOLLOW_UP_SCHEDULED: "Encounter complete and a future follow-up appointment is booked.",
	OutcomeType.REFERRED_TO_ANOTHER_DEPARTMENT: "Patient is referred to another unlocked RHU department.",
	OutcomeType.RESCHEDULED: "Current visit is rescheduled for another available slot.",
	OutcomeType.CANCELLED: "Encounter cancelled and room released.",
	OutcomeType.NO_SERVICE_AVAILABLE: "Service unavailable due to room or resource state.",
}


static func get_label(t: OutcomeType) -> String:
	return str(LABELS.get(t, "Unknown"))


static func get_description(t: OutcomeType) -> String:
	return str(DESCRIPTIONS.get(t, ""))
