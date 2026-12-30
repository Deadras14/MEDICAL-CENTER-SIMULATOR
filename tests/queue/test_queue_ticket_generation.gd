extends RefCounted


static func run(rec: ReceptionManager, assert_fn: Callable) -> void:
	rec.registration_mgr.clear_all()
	rec.visit_mgr.clear_all()
	rec.queue_mgr.reset_queue()
	TimeManager.set_simulation_time(1, 500)
	var r1 := rec.register_walkin("Patient Gen 1", "Adult", "general_consultation")
	var r2 := rec.register_walkin("Patient Den 1", "Adult", "dental_visit")
	var r3 := rec.register_walkin("Patient Phr 1", "Adult", "medicine_pharmacy")
	assert_fn.call((r1["ticket"] as QueueTicketData).ticket_id == "GEN-001", "QueueTicketGen: issues GEN-001")
	assert_fn.call((r2["ticket"] as QueueTicketData).ticket_id == "DEN-001", "QueueTicketGen: issues DEN-001")
	assert_fn.call((r3["ticket"] as QueueTicketData).ticket_id == "PHR-001", "QueueTicketGen: issues PHR-001")
	# Advance to next day -> ticket sequences reset
	TimeManager.advance_to_next_day(480)
	var r4 := rec.register_walkin("Patient Gen Day2", "Adult", "general_consultation")
	assert_fn.call((r4["ticket"] as QueueTicketData).ticket_id == "GEN-001", "QueueTicketGen: resets daily sequence on new game day")
