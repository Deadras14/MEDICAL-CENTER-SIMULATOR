class_name PatientInteractable
extends Interactable
## Connects PatientNPC to the Phase 1 universal interaction system (Greet, View Queue/Status, sample dialogue).

var _patient_npc: Node = null


func bind_patient(npc: Node) -> void:
	_patient_npc = npc
	category = InteractableCategory.INFO_SIGN
	action_prompt = "Greet"
	opens_info_panel = true
	max_interaction_distance = 2.6


func can_interact(actor: Node) -> bool:
	if _patient_npc == null:
		return false
	if _patient_npc.has_method("is_departing") and _patient_npc.call("is_departing"):
		return false
	return super.can_interact(actor)


func get_interaction_name() -> String:
	if _patient_npc != null and _patient_npc.get("data") != null:
		return str(_patient_npc.get("data").display_name)
	return "Patient"


func get_panel_data() -> Dictionary:
	if _patient_npc == null or _patient_npc.get("data") == null:
		return super.get_panel_data()
	var d: PatientSimulationData = _patient_npc.get("data")
	var state_name := PatientStateMachine.get_state_name(_patient_npc.get_current_state())
	var rem_patience := maxf(0.0, d.max_patience_sec - d.waiting_duration_sec)
	return {
		"id": d.patient_id,
		"name": "%s (Queue #%s)" % [d.display_name, d.get_formatted_queue_number()],
		"category": "Patient — " + d.get_visit_label(),
		"availability": "Status: %s | Patience Left: %ds" % [state_name.replace("_", " ").capitalize(), int(rem_patience)],
		"description": (
			"\"Good morning. I would like to visit the health center for a %s.\"\n\n"
			+ "[b]Current Task:[/b] %s\n"
			+ "[b]Seat:[/b] %s\n\n"
			+ "[color=gray]Reception Prompt: Please hold your queue ticket and take a seat while waiting.[/color]"
		) % [
			d.get_visit_label().to_lower(),
			d.current_task,
			d.reserved_seat_id if not d.reserved_seat_id.is_empty() else "Not seated",
		],
		"action_label": "",
		"source": self,
	}
