class_name PatientSpawnSettings
extends Resource
## Configurable Phase 2 patient spawning and character distribution settings.

@export var auto_spawning_enabled: bool = true
@export var min_arrival_interval_sec: float = 30.0
@export var max_arrival_interval_sec: float = 90.0
@export var max_active_patients: int = 6
@export var default_patience_min_sec: float = 180.0
@export var default_patience_max_sec: float = 300.0
@export var reception_checkin_pause_sec: float = 2.5

# Verified rigged patient models only (static gown model excluded from animated spawning)
@export var verified_model_pool: Array[Dictionary] = [
	{"path": "res://assets/characters/patients/casual-man.glb", "age_category": 0, "weight": 0.35, "walk_speed": 1.25},
	{"path": "res://assets/characters/patients/casual-woman.glb", "age_category": 1, "weight": 0.35, "walk_speed": 1.2},
	{"path": "res://assets/characters/patients/business-man.glb", "age_category": 0, "weight": 0.15, "walk_speed": 1.15},
	{"path": "res://assets/characters/patients/business-woman.glb", "age_category": 1, "weight": 0.15, "walk_speed": 1.15},
]
