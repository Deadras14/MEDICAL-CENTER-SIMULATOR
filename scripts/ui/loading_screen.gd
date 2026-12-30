extends CanvasLayer
## Animated loading screen with smooth progress bar, spinner, destination banner, and RHU gameplay tips.

const TIPS: PackedStringArray = [
	"Tip: Approach the Reception Desk to register arriving patients and manage daily queues.",
	"Tip: Press F6 or tap Staff on the HUD to recruit physicians, nurses, dentists, and attendants.",
	"Tip: Keep consultation rooms clean and prepared so waiting patients can be called promptly.",
	"Tip: Schedule employee shifts within RHU operating hours and allow breaks to restore energy.",
	"Tip: Walk around the clinic using WASD on desktop or the virtual joystick on mobile.",
	"Tip: Use the Appointment Scheduler to book upcoming patient visits without double-booking.",
]

@onready var root_control: Control = $Root
@onready var destination_label: Label = $Root/Center/Card/VBox/DestinationLabel
@onready var status_label: Label = $Root/Center/Card/VBox/StatusRow/StatusLabel
@onready var percent_label: Label = $Root/Center/Card/VBox/StatusRow/PercentLabel
@onready var progress_bar: ProgressBar = $Root/Center/Card/VBox/ProgressBar
@onready var tip_label: Label = $Root/Center/Card/VBox/TipPanel/TipLabel
@onready var spinner_label: Label = $Root/Center/Card/VBox/HeaderRow/Spinner

var _target_progress: float = 0.0
var _display_progress: float = 0.0
var _spinner_time: float = 0.0
var _spinner_frames: PackedStringArray = ["◐", "◓", "◑", "◒"]


func _ready() -> void:
	tip_label.text = TIPS[randi() % TIPS.size()]
	progress_bar.value = 0.0
	percent_label.text = "0%"
	root_control.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(root_control, "modulate:a", 1.0, 0.18).set_trans(Tween.TRANS_SINE)


func _process(delta: float) -> void:
	_spinner_time += delta * 8.0
	spinner_label.text = _spinner_frames[int(_spinner_time) % _spinner_frames.size()]
	_display_progress = move_toward(_display_progress, _target_progress, delta * 140.0)
	progress_bar.value = _display_progress
	percent_label.text = "%d%%" % int(round(_display_progress))


func configure(destination_title: String, status_text: String) -> void:
	if destination_label:
		destination_label.text = destination_title
	if status_label:
		status_label.text = status_text


func set_progress(ratio: float, status_text: String = "") -> void:
	_target_progress = clampf(ratio * 100.0, 0.0, 100.0)
	if not status_text.is_empty() and status_label:
		status_label.text = status_text


func is_at_full_progress() -> bool:
	return _display_progress >= 99.5


func fade_out_and_free() -> void:
	_target_progress = 100.0
	_display_progress = 100.0
	if progress_bar:
		progress_bar.value = 100.0
	if percent_label:
		percent_label.text = "100%"
	if DisplayServer.get_name() == "headless":
		queue_free()
		return
	var tw := create_tween()
	tw.tween_property(root_control, "modulate:a", 0.0, 0.22).set_trans(Tween.TRANS_SINE)
	await tw.finished
	if is_instance_valid(self):
		queue_free()
