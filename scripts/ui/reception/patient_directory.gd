class_name PatientDirectoryScreen
extends VBoxContainer
## Searchable, filterable patient directory with Profile Detail & Visit History view and safe Archive.

@onready var search_input: LineEdit = $SearchRow/SearchInput
@onready var filter_option: OptionButton = $SearchRow/FilterOption
@onready var profile_list: ItemList = $Split/ProfileList
@onready var detail_text: RichTextLabel = $Split/DetailBox/DetailText
@onready var archive_btn: Button = $Split/DetailBox/DetailActions/ArchiveBtn
@onready var new_visit_btn: Button = $Split/DetailBox/DetailActions/NewVisitBtn

var _reception: ReceptionManager = null
var _results: Array[PatientProfileData] = []
var _selected_profile: PatientProfileData = null


func _ready() -> void:
	filter_option.clear()
	filter_option.add_item("All Patients", 0)
	filter_option.add_item("New Patients", 1)
	filter_option.add_item("Returning Patients", 2)
	filter_option.add_item("Currently Visiting", 3)
	filter_option.add_item("Previously Visited", 4)

	search_input.text_changed.connect(func(_t: String) -> void: refresh())
	filter_option.item_selected.connect(func(_i: int) -> void: refresh())
	profile_list.item_selected.connect(_on_profile_selected)
	archive_btn.pressed.connect(_on_archive_pressed)
	new_visit_btn.pressed.connect(_on_create_visit_pressed)


func bind_reception(rec: ReceptionManager) -> void:
	_reception = rec
	refresh()


func refresh() -> void:
	if _reception == null:
		return
	var fmode := filter_option.selected as PatientDirectoryManager.DirectoryFilter
	_results = _reception.directory_mgr.search(search_input.text, fmode, 50)
	profile_list.clear()
	for p in _results:
		profile_list.add_item("%s | %s (%s) — Visits: %d" % [p.patient_id, p.display_name, p.age_category, p.total_visits])
	if _results.is_empty():
		_selected_profile = null
		detail_text.text = "No matching patient profiles found."


func _on_profile_selected(idx: int) -> void:
	if idx < 0 or idx >= _results.size() or _reception == null:
		return
	_selected_profile = _results[idx]
	var p := _selected_profile
	var visits := _reception.visit_mgr.get_visits_for_patient(p.patient_id)
	var hist_lines: Array[String] = []
	for v in visits:
		hist_lines.append("• %s | Day %d | %s | Ticket: %s | %s" % [
			v.visit_id, v.visit_day, v.service_category,
			v.queue_ticket_id if not v.queue_ticket_id.is_empty() else "---",
			v.get_status_label(),
		])
	var hist_str := "\n".join(hist_lines) if not hist_lines.is_empty() else "No previous visits."
	detail_text.text = (
		"[b]%s[/b] (%s)\n"
		+ "Age Category: %s | Created: Day %d | Total Visits: %d\n\n"
		+ "[b]Visit History:[/b]\n%s"
	) % [p.display_name, p.patient_id, p.age_category, p.created_day, p.total_visits, hist_str]


func _on_archive_pressed() -> void:
	if _selected_profile == null or _reception == null:
		return
	var has_act := _reception.visit_mgr.has_active_visit(_selected_profile.patient_id)
	var res := _reception.registration_mgr.archive_profile(_selected_profile.patient_id, has_act)
	if not bool(res["ok"]):
		detail_text.text = "[color=red]%s[/color]" % str(res["error"])
	else:
		refresh()


func _on_create_visit_pressed() -> void:
	if _selected_profile == null or _reception == null:
		return
	var res := _reception.register_walkin(_selected_profile.display_name, _selected_profile.age_category, "general_consultation", null, _selected_profile.patient_id)
	if bool(res["ok"]):
		refresh()
		_on_profile_selected(maxi(0, profile_list.get_selected_items()[0]) if not profile_list.get_selected_items().is_empty() else 0)
	else:
		detail_text.text = "[color=red]%s[/color]" % str(res["error"])
