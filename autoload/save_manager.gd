extends Node
## Offline local save/load system with versioned slots (v1/v2/v3), Phase 1 player restore, and Phase 2 patient simulation restore.

signal save_completed(slot_id: String, success: bool)
signal load_completed(slot_id: String, success: bool)

const SAVE_DIR: String = "user://saves/"
const SAVE_SCHEMA_VERSION: int = 3
const DEFAULT_SLOT: String = "slot_1"

var pending_player_data: Dictionary = {}
var pending_patients_data: Dictionary = {}


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SAVE_DIR))


func get_slot_path(slot_id: String = DEFAULT_SLOT) -> String:
	var safe_id: String = slot_id.replace("/", "_").replace("\\", "_").replace("..", "")
	return SAVE_DIR + safe_id + ".json"


func has_save(slot_id: String = DEFAULT_SLOT) -> bool:
	return FileAccess.file_exists(get_slot_path(slot_id))


func has_any_save() -> bool:
	return not list_slots().is_empty()


func list_slots() -> Array[String]:
	var slots: Array[String] = []
	var dir := DirAccess.open(SAVE_DIR)
	if dir == null:
		return slots
	dir.list_dir_begin()
	var fname := dir.get_next()
	while not fname.is_empty():
		if not dir.current_is_dir() and fname.ends_with(".json") and not fname.ends_with(".tmp.json"):
			slots.append(fname.get_basename())
		fname = dir.get_next()
	dir.list_dir_end()
	slots.sort()
	return slots


func save_game(slot_id: String = DEFAULT_SLOT, extra_data: Dictionary = {}, player_data: Dictionary = {}, patients_data: Dictionary = {}) -> bool:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SAVE_DIR))
	var payload: Dictionary = {
		"schema_version": SAVE_SCHEMA_VERSION,
		"saved_at_unix": Time.get_unix_time_from_system(),
		"game": GameManager.serialize_state(),
		"player": player_data,
		"patients": patients_data,
		"extra": extra_data,
	}

	var json_text: String = JSON.stringify(payload, "\t")
	var target_path: String = get_slot_path(slot_id)
	var temp_path: String = target_path + ".tmp"

	var f := FileAccess.open(temp_path, FileAccess.WRITE)
	if f == null:
		push_error("SaveManager: Failed to open temp save file: " + temp_path)
		save_completed.emit(slot_id, false)
		return false

	f.store_string(json_text)
	f.flush()
	f.close()

	var abs_temp: String = ProjectSettings.globalize_path(temp_path)
	var abs_target: String = ProjectSettings.globalize_path(target_path)
	var err := DirAccess.rename_absolute(abs_temp, abs_target)
	if err != OK:
		push_error("SaveManager: Failed to finalize save file: " + str(err))
		save_completed.emit(slot_id, false)
		return false

	save_completed.emit(slot_id, true)
	return true


func load_game(slot_id: String = DEFAULT_SLOT) -> Dictionary:
	var target_path: String = get_slot_path(slot_id)
	if not FileAccess.file_exists(target_path):
		load_completed.emit(slot_id, false)
		return {}

	var f := FileAccess.open(target_path, FileAccess.READ)
	if f == null:
		push_error("SaveManager: Could not open save file: " + target_path)
		load_completed.emit(slot_id, false)
		return {}

	var text: String = f.get_as_text()
	f.close()

	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("SaveManager: Corrupted save JSON in " + target_path)
		load_completed.emit(slot_id, false)
		return {}

	var data: Dictionary = parsed
	if not validate_save_data(data):
		push_error("SaveManager: Save validation failed for " + target_path)
		load_completed.emit(slot_id, false)
		return {}

	GameManager.deserialize_state(data["game"])
	var pdata: Variant = data.get("player", {})
	pending_player_data = pdata if typeof(pdata) == TYPE_DICTIONARY else {}
	var patdata: Variant = data.get("patients", {})
	pending_patients_data = patdata if typeof(patdata) == TYPE_DICTIONARY else {}
	load_completed.emit(slot_id, true)
	return data


func consume_pending_player_data() -> Dictionary:
	var out := pending_player_data.duplicate(true)
	pending_player_data.clear()
	return out


func consume_pending_patients_data() -> Dictionary:
	var out := pending_patients_data.duplicate(true)
	pending_patients_data.clear()
	return out


func validate_save_data(data: Dictionary) -> bool:
	if not data.has("schema_version") or not data.has("game"):
		return false
	var ver := int(data["schema_version"])
	if ver < 1 or ver > SAVE_SCHEMA_VERSION:
		return false
	if typeof(data["game"]) != TYPE_DICTIONARY:
		return false
	return true


func delete_save(slot_id: String = DEFAULT_SLOT) -> bool:
	var path := get_slot_path(slot_id)
	if not FileAccess.file_exists(path):
		return false
	return DirAccess.remove_absolute(ProjectSettings.globalize_path(path)) == OK
