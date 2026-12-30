extends Node
## Central game state and facility progression coordinator for Medical Center Simulator.

signal game_state_changed(new_state: GameState)
signal facility_stage_changed(new_stage: FacilityStage)
signal budget_changed(new_budget: int)

enum GameState {
	BOOT,
	MAIN_MENU,
	LOADING,
	PLAYING,
	PAUSED,
	DEV_GALLERY,
	DEV_ANIMATION_LAB,
}

enum FacilityStage {
	SMALL_RHU = 1,
	EXPANDED_RHU = 2,
	PRIVATE_CLINIC = 3,
	COMMUNITY_HOSPITAL = 4,
	MODERN_HOSPITAL = 5,
}

const FACILITY_STAGE_NAMES: Dictionary = {
	FacilityStage.SMALL_RHU: "Small Rural Health Unit",
	FacilityStage.EXPANDED_RHU: "Expanded Rural Health Unit",
	FacilityStage.PRIVATE_CLINIC: "Private Medical Clinic",
	FacilityStage.COMMUNITY_HOSPITAL: "Community Hospital",
	FacilityStage.MODERN_HOSPITAL: "Modern Multi-Specialty Hospital",
}

var current_state: GameState = GameState.BOOT
var current_stage: FacilityStage = FacilityStage.SMALL_RHU
var facility_name: String = "Barangay San Isidro Rural Health Unit"
var current_scene_path: String = ""
var current_day: int = 1
var current_budget_php: int = 150000
var reputation_score: float = 50.0
var is_new_game: bool = true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func set_game_state(new_state: GameState) -> void:
	if current_state == new_state:
		return
	current_state = new_state
	game_state_changed.emit(new_state)


func start_new_game(custom_facility_name: String = "") -> void:
	is_new_game = true
	current_stage = FacilityStage.SMALL_RHU
	facility_name = custom_facility_name if not custom_facility_name.strip_edges().is_empty() else "Barangay San Isidro Rural Health Unit"
	current_day = 1
	current_budget_php = 150000
	reputation_score = 50.0
	facility_stage_changed.emit(current_stage)
	budget_changed.emit(current_budget_php)
	set_game_state(GameState.PLAYING)


func get_stage_display_name() -> String:
	return FACILITY_STAGE_NAMES.get(current_stage, "Rural Health Unit")


func set_budget(amount_php: int) -> void:
	current_budget_php = maxi(0, amount_php)
	budget_changed.emit(current_budget_php)


func serialize_state() -> Dictionary:
	return {
		"facility_name": facility_name,
		"current_stage": int(current_stage),
		"current_day": current_day,
		"current_budget_php": current_budget_php,
		"reputation_score": reputation_score,
		"current_scene_path": current_scene_path,
	}


func deserialize_state(data: Dictionary) -> void:
	facility_name = str(data.get("facility_name", "Barangay San Isidro Rural Health Unit"))
	var stage_val: int = clampi(int(data.get("current_stage", 1)), 1, 5)
	current_stage = stage_val as FacilityStage
	current_day = maxi(1, int(data.get("current_day", 1)))
	current_budget_php = maxi(0, int(data.get("current_budget_php", 150000)))
	reputation_score = clampf(float(data.get("reputation_score", 50.0)), 0.0, 100.0)
	current_scene_path = str(data.get("current_scene_path", "res://scenes/facilities/rhu/rhu_main.tscn"))
	is_new_game = false
	facility_stage_changed.emit(current_stage)
	budget_changed.emit(current_budget_php)
