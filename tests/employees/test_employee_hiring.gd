extends RefCounted


static func run(em: EmployeeManager, assert_fn: Callable) -> void:
	em.clear_all()
	var cands := em.recruitment_mgr.generate_candidates(6, 1)
	var res := em.hire_candidate(str(cands[0]["candidate_id"]))
	assert_fn.call(bool(res["ok"]) and em.get_active_workforce_count() == 1, "EmployeeHiring: hires valid candidate and creates contract")
	# Attempt hiring locked Stage 4 surgeon in Stage 1 RHU
	var locked := em.hire_role_direct("surgeon", "Locked Surgeon")
	assert_fn.call(not bool(locked["ok"]), "EmployeeHiring: rejects hiring locked Stage 4 role in Stage 1 RHU")
	# Attempt hiring above Stage 1 capacity (5)
	for i in range(4):
		em.hire_role_direct("nurse", "Nurse %d" % i)
	var over := em.hire_role_direct("nurse", "Over Capacity Nurse")
	assert_fn.call(not bool(over["ok"]) and em.get_active_workforce_count() == 5, "EmployeeHiring: enforces Stage 1 capacity limit (5)")
