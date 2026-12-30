class_name ConsultationDialoguePanel
extends VBoxContainer
## Displays fictional RHU consultation dialogue with Previous, Next, and Continue Encounter controls.

signal dialogue_finished()

@onready var speaker_lbl: Label = $SpeakerLabel
@onready var text_lbl: RichTextLabel = $DialogueText
@onready var progress_lbl: Label = $ProgressLabel
@onready var prev_btn: Button = $ButtonRow/PrevBtn
@onready var next_btn: Button = $ButtonRow/NextBtn

var _dlg_mgr: ConsultationDialogueManager = null


func _ready() -> void:
	prev_btn.pressed.connect(func() -> void:
		if _dlg_mgr != null:
			_dlg_mgr.previous_line()
			refresh()
	)
	next_btn.pressed.connect(func() -> void:
		if _dlg_mgr != null:
			var res := _dlg_mgr.next_line()
			if res.is_empty():
				dialogue_finished.emit()
			refresh()
	)


func bind_dialogue(dlg: ConsultationDialogueManager) -> void:
	_dlg_mgr = dlg
	refresh()


func refresh() -> void:
	if _dlg_mgr == null:
		return
	var line := _dlg_mgr.get_current_line()
	if line.is_empty():
		speaker_lbl.text = "DIALOGUE"
		text_lbl.text = "Start the consultation to begin fictional patient conversation."
		progress_lbl.text = ""
		return
	speaker_lbl.text = str(line.get("speaker", "STAFF"))
	text_lbl.text = str(line.get("text", ""))
	progress_lbl.text = "Step %d / %d" % [_dlg_mgr.get_line_index() + 1, _dlg_mgr.get_total_lines()]
	prev_btn.disabled = _dlg_mgr.get_line_index() <= 0
	next_btn.text = "Continue to Outcome" if _dlg_mgr.is_finished() else "Next"
