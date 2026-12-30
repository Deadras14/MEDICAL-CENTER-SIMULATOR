extends RefCounted
static func run(rm: ReceptionManager, assert_fn: Callable) -> void:
	var reg: Dictionary = rm.register_walkin("Carlos Mendoza", "Adult", "laboratory_service")
	assert_fn.call(bool(reg.get("ok", false)), "LabQueue: registers laboratory walk-in via shared ReceptionManager")
	var ticket: QueueTicketData = reg["ticket"]
	assert_fn.call(ticket != null and ticket.ticket_id.begins_with("LAB-"), "LabQueue: issues LAB- prefix ticket via shared QueueManager")
