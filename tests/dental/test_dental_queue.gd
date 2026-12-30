extends RefCounted
static func run(rm: ReceptionManager, assert_fn: Callable) -> void:
	var reg: Dictionary = rm.register_walkin("Ramon Cruz", "Adult", "dental_visit")
	assert_fn.call(bool(reg.get("ok", false)), "DentalQueue: registers dental walk-in")
	var ticket: QueueTicketData = reg["ticket"]
	assert_fn.call(ticket != null and ticket.ticket_id.begins_with("DEN-"), "DentalQueue: issues DEN- prefix ticket via shared QueueManager")
