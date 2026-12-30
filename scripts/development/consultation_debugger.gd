class_name ConsultationDebugger
extends PanelContainer
## Development-only Consultation & Room Turnover Debugger (toggle with F5 in debug builds).

@onready var stats_lbl: RichTextLabel = $VBox/StatsLabel
var _cmgr: ConsultationManager = null


func _ready() -> void:
	visible = false
	($VBox/CleanBtn as Button).pressed.connect(func() -> void:
		if _cmgr != null:
			_cmgr.room_mgr.complete_cleaning_now("consultation_room_01")
			_cmgr.room_mgr.complete_cleaning_now("treatment_room_01")
			_refresh()
	)
	($VBox/SaveBtn as Button).pressed.connect(func() -> void:
		if _cmgr != null:
			_cmgr.save_encounters()
			_refresh()
	)


func bind_manager(cmgr: ConsultationManager) -> void:
	_cmgr = cmgr
	cmgr.stats_mgr.statistics_updated.connect(_refresh)
	cmgr.room_mgr.room_state_changed.connect(func(_r: String, _s: int) -> void: _refresh())
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if OS.is_debug_build() and event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo and k.keycode == KEY_F5:
			visible = not visible
			if visible:
				_refresh()


func _refresh() -> void:
	if _cmgr == null or stats_lbl == null:
		return
	var r1 := ConsultationRoomManager.get_state_label(_cmgr.room_mgr.get_room("consultation_room_01").get("state", 0))
	var r2 := ConsultationRoomManager.get_state_label(_cmgr.room_mgr.get_room("treatment_room_01").get("state", 0))
	stats_lbl.text = (
		"Consult Rm 01: %s\nTreatment Rm 01: %s\n"
		+ "Encounters: %d | Completed: %d | Cancelled: %d\n"
		+ "Follow-Ups: %d | Referrals: %d | Pts: %d"
	) % [
		r1, r2,
		_cmgr.stats_mgr.total_encounters,
		_cmgr.stats_mgr.completed_encounters,
		_cmgr.stats_mgr.cancelled_encounters,
		_cmgr.stats_mgr.follow_up_appointments,
		_cmgr.stats_mgr.referral_count,
		_cmgr.stats_mgr.management_service_points,
	]
