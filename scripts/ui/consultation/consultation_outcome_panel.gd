class_name ConsultationOutcomePanel
extends VBoxContainer
## Allows the player to select a non-clinical fictional encounter outcome.

signal outcome_selected(outcome: ConsultationOutcome.OutcomeType)

@onready var outcome_option: OptionButton = $OutcomeOption
@onready var desc_lbl: Label = $DescLabel

const OUTCOMES: Array[ConsultationOutcome.OutcomeType] = [
	ConsultationOutcome.OutcomeType.COMPLETED,
	ConsultationOutcome.OutcomeType.FOLLOW_UP_SCHEDULED,
	ConsultationOutcome.OutcomeType.REFERRED_TO_ANOTHER_DEPARTMENT,
	ConsultationOutcome.OutcomeType.RESCHEDULED,
	ConsultationOutcome.OutcomeType.CANCELLED,
	ConsultationOutcome.OutcomeType.NO_SERVICE_AVAILABLE,
]


func _ready() -> void:
	outcome_option.clear()
	for o in OUTCOMES:
		outcome_option.add_item(ConsultationOutcome.get_label(o))
	outcome_option.item_selected.connect(_on_item_changed)
	($ConfirmOutcomeBtn as Button).pressed.connect(func() -> void:
		var chosen := OUTCOMES[clampi(outcome_option.selected, 0, OUTCOMES.size() - 1)]
		outcome_selected.emit(chosen)
	)
	_on_item_changed(0)


func _on_item_changed(idx: int) -> void:
	var chosen := OUTCOMES[clampi(idx, 0, OUTCOMES.size() - 1)]
	desc_lbl.text = ConsultationOutcome.get_description(chosen)
