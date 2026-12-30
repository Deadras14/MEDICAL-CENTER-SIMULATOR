extends RefCounted


static func run(em: EmployeeManager, assert_fn: Callable) -> void:
	em.clear_all()
	var cands := em.recruitment_mgr.generate_candidates(3, 1)
	var cid := str(cands[0]["candidate_id"])
	var h1 := em.hire_candidate(cid)
	var h2 := em.hire_candidate(cid)
	assert_fn.call(bool(h1["ok"]) and not bool(h2["ok"]), "DuplicateHiring: prevents hiring same candidate twice")
