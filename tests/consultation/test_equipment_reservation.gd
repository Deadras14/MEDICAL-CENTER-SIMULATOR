extends RefCounted


static func run(cmgr: ConsultationManager, assert_fn: Callable) -> void:
	cmgr.clear_all()
	assert_fn.call(cmgr.get_equipment_state("exam_table_01") == 0, "EquipmentReservation: exam_table_01 starts AVAILABLE")
	assert_fn.call(cmgr.reserve_equipment("exam_table_01", "ENC-TEST-1"), "EquipmentReservation: reserves available equipment")
	assert_fn.call(not cmgr.reserve_equipment("exam_table_01", "ENC-TEST-2"), "EquipmentReservation: prevents double-reserving equipment")
	assert_fn.call(cmgr.set_equipment_in_use("exam_table_01", "ENC-TEST-1") and cmgr.get_equipment_state("exam_table_01") == 2, "EquipmentReservation: transitions to IN_USE")
	cmgr.release_equipment("exam_table_01")
	assert_fn.call(cmgr.get_equipment_state("exam_table_01") == 0, "EquipmentReservation: release restores AVAILABLE")
