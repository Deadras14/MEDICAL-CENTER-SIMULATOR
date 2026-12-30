class_name PatientDirectoryManager
extends Node
## Provides case-insensitive search, filtering, and pagination over registered PatientProfileData records.

enum DirectoryFilter {
	ALL,
	NEW_PATIENTS,
	RETURNING_PATIENTS,
	CURRENTLY_VISITING,
	PREVIOUSLY_VISITED,
}

var _reg_mgr: PatientRegistrationManager = null
var _visit_mgr: Node = null


func bind_managers(reg_mgr: PatientRegistrationManager, visit_mgr: Node) -> void:
	_reg_mgr = reg_mgr
	_visit_mgr = visit_mgr


func search(query: String = "", filter_mode: DirectoryFilter = DirectoryFilter.ALL, max_results: int = 50) -> Array[PatientProfileData]:
	var results: Array[PatientProfileData] = []
	if _reg_mgr == null:
		return results

	var needle := query.strip_edges().to_lower()
	for prof in _reg_mgr.get_all_profiles(false):
		if not needle.is_empty():
			var hit := (
				prof.patient_id.to_lower().contains(needle)
				or prof.display_name.to_lower().contains(needle)
				or prof.preferred_name.to_lower().contains(needle)
			)
			if not hit:
				continue

		if not _matches_filter(prof, filter_mode):
			continue

		results.append(prof)
		if results.size() >= max_results:
			break
	return results


func _matches_filter(prof: PatientProfileData, filter_mode: DirectoryFilter) -> bool:
	var has_active := false
	if _visit_mgr != null and _visit_mgr.has_method("has_active_visit"):
		has_active = bool(_visit_mgr.call("has_active_visit", prof.patient_id))

	match filter_mode:
		DirectoryFilter.ALL:
			return true
		DirectoryFilter.NEW_PATIENTS:
			return prof.total_visits <= 1
		DirectoryFilter.RETURNING_PATIENTS:
			return prof.total_visits > 1
		DirectoryFilter.CURRENTLY_VISITING:
			return has_active
		DirectoryFilter.PREVIOUSLY_VISITED:
			return prof.total_visits > 0 and not has_active
	return true
