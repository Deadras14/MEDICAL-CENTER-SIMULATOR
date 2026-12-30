class_name QueueManagementScreen
extends VBoxContainer
## Displays active department-prefixed queue tickets with Call Next, Call Selected, Cancel Visit, and Filter.

@onready var dept_filter: OptionButton = $TopRow/DeptFilter
@onready var ticket_list: ItemList = $TicketList
@onready var status_lbl: Label = $StatusLabel

var _reception: ReceptionManager = null
var _tickets: Array[QueueTicketData] = []
const DEPT_IDS: Array[String] = ["", "general_consultation", "basic_treatment", "dental", "preventive", "pharmacy"]


func _ready() -> void:
	dept_filter.clear()
	dept_filter.add_item("All Departments", 0)
	dept_filter.add_item("General Consultation (GEN)", 1)
	dept_filter.add_item("Basic Treatment (TRT)", 2)
	dept_filter.add_item("Dental (DEN)", 3)
	dept_filter.add_item("Preventive (PRE)", 4)
	dept_filter.add_item("Pharmacy (PHR)", 5)

	dept_filter.item_selected.connect(func(_i: int) -> void: refresh())
	($TopRow/RefreshBtn as Button).pressed.connect(refresh)
	($ActionRow/CallNextBtn as Button).pressed.connect(_on_call_next)
	($ActionRow/CallSelectedBtn as Button).pressed.connect(_on_call_selected)
	($ActionRow/CancelVisitBtn as Button).pressed.connect(_on_cancel_visit)


func bind_reception(rec: ReceptionManager) -> void:
	_reception = rec
	refresh()


func refresh() -> void:
	if _reception == null or _reception.queue_mgr == null:
		return
	var df := DEPT_IDS[clampi(dept_filter.selected, 0, DEPT_IDS.size() - 1)]
	_tickets = _reception.queue_mgr.get_active_tickets(df)
	ticket_list.clear()
	for t in _tickets:
		var kind := "APPT" if t.is_appointment else "WALK-IN"
		ticket_list.add_item("%s | %s | %s | %s | %s" % [
			t.ticket_id, t.patient_name, t.visit_category, kind, t.status
		])
	status_lbl.text = "Active Queue: %d waiting" % _tickets.size()


func _on_call_next() -> void:
	if _reception == null:
		return
	if _reception.call_mgr != null:
		status_lbl.text = _reception.call_mgr.call_next_patient()
	elif _reception.queue_mgr != null:
		var t := _reception.queue_mgr.pop_next_ticket()
		status_lbl.text = ("Called " + t.ticket_id) if t != null else "NO PATIENTS WAITING"
	refresh()


func _on_call_selected() -> void:
	var sel := ticket_list.get_selected_items()
	if sel.is_empty() or _reception == null or _reception.queue_mgr == null:
		return
	var t := _tickets[sel[0]]
	var called := _reception.queue_mgr.call_specific_ticket(t.ticket_id)
	if called != null:
		_reception.visit_mgr.transition_visit(called.visit_id, PatientVisitData.VisitStatus.CALLED)
		status_lbl.text = "Called selected ticket: " + called.ticket_id
	refresh()


func _on_cancel_visit() -> void:
	var sel := ticket_list.get_selected_items()
	if sel.is_empty() or _reception == null:
		return
	var t := _tickets[sel[0]]
	_reception.cancel_visit_and_queue(t.visit_id)
	status_lbl.text = "Cancelled visit & removed ticket " + t.ticket_id
	refresh()
