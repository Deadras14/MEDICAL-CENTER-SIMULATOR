extends RefCounted
## Tests PatientQueueManager sequential tickets, uniqueness, queue positions, and removal reordering.


static func run(rhu: Node, assert_fn: Callable) -> void:
	var qmgr := rhu.get_node("PatientQueueSystem") as PatientQueueManager
	qmgr.reset_queue()

	var t1 := qmgr.enqueue_patient("p_001")
	var t2 := qmgr.enqueue_patient("p_002")
	var t3 := qmgr.enqueue_patient("p_003")
	assert_fn.call(t1 == 1 and t2 == 2 and t3 == 3, "PatientQueue: sequential tickets 001, 002, 003 issued")
	assert_fn.call(qmgr.enqueue_patient("p_001") == 1, "PatientQueue: prevents issuing second active ticket to same patient")

	var pos1 := qmgr.get_reception_line_slot_transform("p_001").origin
	var pos2 := qmgr.get_reception_line_slot_transform("p_002").origin
	assert_fn.call(pos1.distance_to(pos2) > 0.8, "PatientQueue: queue positions spaced without overlap")

	var next := qmgr.pop_next_waiting_patient()
	assert_fn.call(str(next.get("patient_id", "")) == "p_001" and qmgr.now_serving_number == 1, "PatientQueue: FIFO pop serves #001 first")
	qmgr.remove_patient("p_002", false)
	assert_fn.call(qmgr.get_waiting_count() == 1, "PatientQueue: removal updates waiting count cleanly")
	qmgr.reset_queue()
