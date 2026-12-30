class_name RoomPreparationPanel
extends VBoxContainer
## Interactive fictional room preparation checklist panel.

signal room_ready_confirmed(room_id: String)

@onready var status_lbl: Label = $StatusLabel
@onready var chair_chk: CheckButton = $ChairCheck
@onready var station_chk: CheckButton = $StationCheck
@onready var clean_chk: CheckButton = $CleanCheck
@onready var equip_lbl: Label = $EquipLabel

var _prep_mgr: RoomPreparationManager = null
var _room_id: String = "consultation_room_01"


func _ready() -> void:
	chair_chk.toggled.connect(func(v: bool) -> void: _update_item("patient_chair_ready", v))
	station_chk.toggled.connect(func(v: bool) -> void: _update_item("station_ready", v))
	clean_chk.toggled.connect(func(v: bool) -> void: _update_item("cleanliness_ok", v))
	($CompleteAllBtn as Button).pressed.connect(func() -> void:
		if _prep_mgr != null:
			_prep_mgr.complete_all_valid_tasks(_room_id)
			refresh()
			if _prep_mgr.is_room_ready(_room_id):
				room_ready_confirmed.emit(_room_id)
	)


func bind_room(prep: RoomPreparationManager, room_id: String) -> void:
	_prep_mgr = prep
	_room_id = room_id
	refresh()


func refresh() -> void:
	if _prep_mgr == null:
		return
	var cl := _prep_mgr.get_checklist(_room_id)
	chair_chk.set_pressed_no_signal(bool(cl.get("patient_chair_ready", false)))
	station_chk.set_pressed_no_signal(bool(cl.get("station_ready", false)))
	clean_chk.set_pressed_no_signal(bool(cl.get("cleanliness_ok", true)))
	equip_lbl.text = "Required Equipment: " + ("PRESENT" if bool(cl.get("equipment_present", false)) else "MISSING")
	status_lbl.text = "Room Status: " + RoomPreparationManager.get_status_label(_prep_mgr.evaluate_status(_room_id))


func _update_item(key: String, val: bool) -> void:
	if _prep_mgr == null:
		return
	_prep_mgr.set_check_item(_room_id, key, val)
	refresh()
	if _prep_mgr.is_room_ready(_room_id):
		room_ready_confirmed.emit(_room_id)
