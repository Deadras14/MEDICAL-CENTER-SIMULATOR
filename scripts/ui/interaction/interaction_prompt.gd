class_name InteractionPromptUI
extends Control
## Displays stable lower-center interaction prompt ([ E ] / [ INTERACT ]) and hides when out of range.

@onready var panel: PanelContainer = $Panel
@onready var prompt_label: Label = $Panel/PromptLabel


func _ready() -> void:
	panel.visible = false


func set_prompt(text: String) -> void:
	var clean := text.strip_edges()
	panel.visible = not clean.is_empty()
	if panel.visible:
		prompt_label.text = clean

