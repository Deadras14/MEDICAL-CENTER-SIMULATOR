extends RefCounted


static func run(em: EmployeeManager, assert_fn: Callable) -> void:
	em.clear_all()
	var rec: EmployeeData = em.hire_role_direct("receptionist", "Rec Staff")["employee"]
	var doc: EmployeeData = em.hire_role_direct("general_physician", "Doc Staff")["employee"]
	assert_fn.call(rec.assigned_workstation_id == "ReceptionDesk_01", "WorkstationAssignment: receptionist assigned ReceptionDesk_01")
	assert_fn.call(doc.assigned_workstation_id == "DoctorDesk_01", "WorkstationAssignment: physician assigned DoctorDesk_01")
	# Incompatible role rejected
	var bad := em.workstation_mgr.assign_employee("DoctorDesk_01", rec, 1)
	assert_fn.call(not bool(bad["ok"]), "WorkstationAssignment: rejects incompatible role for DoctorDesk_01")
	# Duplicate occupancy rejected
	var doc2: EmployeeData = em.hire_role_direct("general_physician", "Doc Two")["employee"]
	var dup := em.workstation_mgr.assign_employee("DoctorDesk_01", doc2, 1)
	assert_fn.call(not bool(dup["ok"]), "WorkstationAssignment: rejects double-occupying DoctorDesk_01")
