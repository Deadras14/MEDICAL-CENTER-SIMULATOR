class_name PatientQueueDisplay
extends PanelContainer
## Compact RHU waiting room queue status display (Now Serving, Waiting Count, Available Seats).

@onready var now_serving_lbl: Label = $VBox/NowServingLabel
@onready var stats_lbl: Label = $VBox/StatsLabel
@onready var notice_lbl: Label = $VBox/NoticeLabel

var _queue_mgr: PatientQueueManager = null
var _seat_mgr: WaitingSeatManager = null


func bind_managers(q_mgr: PatientQueueManager, s_mgr: WaitingSeatManager) -> void:
	_queue_mgr = q_mgr
	_seat_mgr = s_mgr
	if _queue_mgr != null:
		_queue_mgr.queue_updated.connect(refresh)
	if _seat_mgr != null:
		_seat_mgr.seats_changed.connect(func(_a: int, _t: int) -> void: refresh())
	refresh()


func refresh() -> void:
	var serving := "---"
	var waiting := 0
	var avail_seats := 0
	if _queue_mgr != null:
		if _queue_mgr.now_serving_number > 0:
			serving = "%03d" % _queue_mgr.now_serving_number
		waiting = _queue_mgr.get_waiting_count()
	if _seat_mgr != null:
		avail_seats = _seat_mgr.get_available_count()

	now_serving_lbl.text = "NOW SERVING: %s" % serving
	stats_lbl.text = "WAITING: %d   |   AVAILABLE SEATS: %d" % [waiting, avail_seats]
	notice_lbl.text = "PLEASE WAIT FOR YOUR QUEUE NUMBER"
