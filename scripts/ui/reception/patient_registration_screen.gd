class_name PatientRegistrationScreen
extends VBoxContainer
## Responsive Patient Registration & Walk-In check-in form bound to ReceptionManager.

@onready var arrived_option: OptionButton = $ArrivedRow/ArrivedOption
@onready var name_input: LineEdit = $FormGrid/NameInput
@onready var pref_input: LineEdit = $FormGrid/PrefInput
@onready var age_option: OptionButton = $FormGrid/AgeOption
@onready var service_option: OptionButton = $FormGrid/ServiceOption
@onready var remarks_input: LineEdit = $FormGrid/RemarksInput
@onready var feedback_lbl: Label = $FeedbackLabel

var _reception: ReceptionManager = null
var _arrived_npcs: Array[PatientNPC] = []
var _services: Array[ServiceDefinition] = []


func _ready() -> void:
	age_option.clear()
	for ac in PatientProfileData.VALID_AGE_CATEGORIES:
		age_option.add_item(ac)
	age_option.selected = 2 # Adult

	($ActionRow/RegisterProfileBtn as Button).pressed.connect(_on_register_profile_only)
	($ActionRow/RegisterWalkinBtn as Button).pressed.connect(_on_register_walkin)
	arrived_option.item_selected.connect(_on_arrived_selected)


func bind_reception(rec: ReceptionManager) -> void:
	_reception = rec
	refresh()


func refresh() -> void:
	if _reception == null:
		return
	_services = ServiceCatalog.get_available_services(int(GameManager.current_stage))
	service_option.clear()
	for sd in _services:
		service_option.add_item("%s (%s)" % [sd.display_name, sd.ticket_prefix])

	_arrived_npcs = _reception.get_arrived_unregistered_npcs()
	arrived_option.clear()
	arrived_option.add_item("-- Manual / New Walk-In --")
	for npc in _arrived_npcs:
		arrived_option.add_item("%s (Arrived)" % npc.data.display_name)


func _on_arrived_selected(idx: int) -> void:
	if idx > 0 and idx - 1 < _arrived_npcs.size():
		name_input.text = _arrived_npcs[idx - 1].data.display_name


func _on_register_profile_only() -> void:
	if _reception == null:
		return
	var age_str := PatientProfileData.VALID_AGE_CATEGORIES[clampi(age_option.selected, 0, 3)]
	var res := _reception.registration_mgr.register_patient(name_input.text, age_str, pref_input.text, remarks_input.text)
	if bool(res["ok"]):
		var p: PatientProfileData = res["profile"]
		feedback_lbl.text = "Created Profile %s — %s" % [p.patient_id, p.display_name]
		name_input.text = ""
		pref_input.text = ""
		remarks_input.text = ""
	else:
		feedback_lbl.text = "Error: " + str(res["error"])


func _on_register_walkin() -> void:
	if _reception == null or _services.is_empty():
		return
	var age_str := PatientProfileData.VALID_AGE_CATEGORIES[clampi(age_option.selected, 0, 3)]
	var svc := _services[clampi(service_option.selected, 0, _services.size() - 1)]
	var npc: PatientNPC = null
	if arrived_option.selected > 0 and arrived_option.selected - 1 < _arrived_npcs.size():
		npc = _arrived_npcs[arrived_option.selected - 1]
	var res := _reception.register_walkin(name_input.text, age_str, svc.service_id, npc)
	if bool(res["ok"]):
		var t: QueueTicketData = res["ticket"]
		feedback_lbl.text = "Walk-In Registered! Ticket: %s" % t.ticket_id
		name_input.text = ""
		refresh()
	else:
		feedback_lbl.text = "Error: " + str(res["error"])
