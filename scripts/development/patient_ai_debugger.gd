class_name PatientAIDebugger
extends PanelContainer
## Development-only Patient AI diagnostic overlay (hidden in production gameplay; toggle with F3 in debug builds).

@onready var stats_text: RichTextLabel = $VBox/StatsText
@onready var labels_check: CheckButton = $VBox/LabelsCheck

var _spawn_mgr: PatientSpawnManager = null
var _queue_mgr: PatientQueueManager = null
var _seat_mgr: WaitingSeatManager = null
var _call_mgr: PatientCallManager = null
var _refresh_accum: float = 0.0


func _ready() -> void:
	visible = false
	($VBox/Row1/SpawnOneBtn as Button).pressed.connect(func() -> void:
		if _spawn_mgr != null: _spawn_mgr.spawn_one_patient()
	)
	($VBox/Row1/SpawnThreeBtn as Button).pressed.connect(func() -> void:
		if _spawn_mgr != null: _spawn_mgr.spawn_multiple(3)
	)
	($VBox/Row2/CallNextBtn as Button).pressed.connect(func() -> void:
		if _call_mgr != null: _call_mgr.call_next_patient()
	)
	($VBox/Row2/CompleteDemoBtn as Button).pressed.connect(func() -> void:
		if _call_mgr != null: _call_mgr.complete_demo_service()
	)
	($VBox/Row3/PauseBtn as Button).pressed.connect(func() -> void:
		if _spawn_mgr != null: _spawn_mgr.pause_spawning()
	)
	($VBox/Row3/ResumeBtn as Button).pressed.connect(func() -> void:
		if _spawn_mgr != null: _spawn_mgr.resume_spawning()
	)
	($VBox/ClearBtn as Button).pressed.connect(func() -> void:
		if _spawn_mgr != null: _spawn_mgr.clear_all_patients()
	)
	labels_check.toggled.connect(func(v: bool) -> void:
		if _spawn_mgr != null: _spawn_mgr.set_debug_labels(v)
	)


func bind_systems(s_mgr: PatientSpawnManager, q_mgr: PatientQueueManager, seat_mgr: WaitingSeatManager, c_mgr: PatientCallManager) -> void:
	_spawn_mgr = s_mgr
	_queue_mgr = q_mgr
	_seat_mgr = seat_mgr
	_call_mgr = c_mgr


func _unhandled_input(event: InputEvent) -> void:
	if OS.is_debug_build() and event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo and k.keycode == KEY_F3:
			visible = not visible
			if visible:
				_refresh_stats()


func _process(delta: float) -> void:
	if not visible:
		return
	_refresh_accum += delta
	if _refresh_accum >= 0.35:
		_refresh_accum = 0.0
		_refresh_stats()


func _refresh_stats() -> void:
	if _spawn_mgr == null:
		return
	var patients := _spawn_mgr.get_all_patients()
	var entering := 0
	var queued := 0
	var seated := 0
	var called := 0
	var leaving := 0
	for p in patients:
		var st := p.get_current_state()
		match st:
			PatientStateMachine.State.SPAWNING, PatientStateMachine.State.ENTERING_FACILITY, PatientStateMachine.State.WALKING_TO_RECEPTION:
				entering += 1
			PatientStateMachine.State.WAITING_FOR_RECEPTION, PatientStateMachine.State.QUEUED, PatientStateMachine.State.WALKING_TO_SEAT:
				queued += 1
			PatientStateMachine.State.SITTING, PatientStateMachine.State.WAITING_FOR_SERVICE:
				seated += 1
			PatientStateMachine.State.CALLED, PatientStateMachine.State.WALKING_TO_CONSULTATION, PatientStateMachine.State.AWAITING_SERVICE, PatientStateMachine.State.SERVICE_IN_PROGRESS:
				called += 1
			PatientStateMachine.State.SERVICE_COMPLETED, PatientStateMachine.State.WALKING_TO_EXIT, PatientStateMachine.State.LEAVING:
				leaving += 1

	var avail_seats := _seat_mgr.get_available_count() if _seat_mgr != null else 0
	stats_text.text = (
		"[b]Active Patients:[/b] %d / %d\n"
		+ "Entering: %d | Queued: %d | Seated: %d\n"
		+ "Called: %d | Leaving: %d\n"
		+ "Available Seats: %d | Nav Errors: %d | Failed Spawns: %d\n"
		+ "Spawning: %s"
	) % [
		patients.size(), _spawn_mgr.settings.max_active_patients,
		entering, queued, seated, called, leaving,
		avail_seats, _spawn_mgr.navigation_error_count, _spawn_mgr.failed_spawn_count,
		"PAUSED" if _spawn_mgr.is_spawning_paused() else "ACTIVE",
	]
