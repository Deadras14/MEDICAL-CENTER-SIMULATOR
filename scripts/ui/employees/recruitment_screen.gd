class_name RecruitmentScreenUI
extends VBoxContainer
## Browse, filter, hire, reject, and refresh fictional RHU employee candidates.

@onready var role_filter: OptionButton = $TopRow/RoleFilter
@onready var cand_list: ItemList = $CandList
@onready var status_lbl: Label = $StatusLabel

var _emp_mgr: EmployeeManager = null
var _displayed: Array[Dictionary] = []
const FILTER_ROLES: Array[String] = ["", "receptionist", "general_physician", "nurse", "dentist", "cleaner"]


func _ready() -> void:
	role_filter.clear()
	role_filter.add_item("All Unlocked Roles", 0)
	role_filter.add_item("Receptionist", 1)
	role_filter.add_item("General Physician", 2)
	role_filter.add_item("Nurse", 3)
	role_filter.add_item("Dentist", 4)
	role_filter.add_item("Facility Attendant", 5)
	role_filter.item_selected.connect(func(_i: int) -> void: refresh())
	($TopRow/RefreshBtn as Button).pressed.connect(func() -> void:
		if _emp_mgr != null:
			_emp_mgr.recruitment_mgr.generate_candidates(6, int(GameManager.current_stage))
			refresh()
	)
	($ActionRow/HireBtn as Button).pressed.connect(_on_hire)
	($ActionRow/RejectBtn as Button).pressed.connect(_on_reject)


func bind_manager(em: EmployeeManager) -> void:
	_emp_mgr = em
	refresh()


func refresh() -> void:
	if _emp_mgr == null:
		return
	var rf := FILTER_ROLES[clampi(role_filter.selected, 0, FILTER_ROLES.size() - 1)]
	_displayed = _emp_mgr.recruitment_mgr.get_candidates(rf)
	cand_list.clear()
	for c in _displayed:
		cand_list.add_item("%s | %s (%s) | ₱%d/mo" % [
			c["candidate_id"], c["display_name"], c["role_name"], int(c["requested_salary_php"])
		])
	status_lbl.text = "Workforce Capacity: %d / %d" % [_emp_mgr.get_active_workforce_count(), _emp_mgr.get_max_capacity()]


func _on_hire() -> void:
	var sel := cand_list.get_selected_items()
	if sel.is_empty() or _emp_mgr == null:
		return
	var cid := str(_displayed[sel[0]]["candidate_id"])
	var res := _emp_mgr.hire_candidate(cid)
	status_lbl.text = ("Hired " + (res["employee"] as EmployeeData).employee_id) if bool(res["ok"]) else ("Error: " + str(res["error"]))
	refresh()


func _on_reject() -> void:
	var sel := cand_list.get_selected_items()
	if sel.is_empty() or _emp_mgr == null:
		return
	_emp_mgr.recruitment_mgr.reject_candidate(str(_displayed[sel[0]]["candidate_id"]))
	refresh()
