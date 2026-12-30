extends RefCounted


static func run(em: EmployeeManager, assert_fn: Callable) -> void:
	em.clear_all()
	var cands := em.recruitment_mgr.generate_candidates(6, 1)
	assert_fn.call(cands.size() == 6, "CandidateGen: generates 6 candidates for Stage 1 RHU")
	var ids: Dictionary = {}
	for c in cands:
		ids[c["candidate_id"]] = true
	assert_fn.call(ids.size() == 6, "CandidateGen: all candidate IDs are unique")
	var docs := em.recruitment_mgr.get_candidates("general_physician")
	assert_fn.call(docs.size() >= 1, "CandidateGen: role filter returns general_physician candidates")
