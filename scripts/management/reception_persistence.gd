class_name ReceptionPersistence
extends RefCounted
## Offline versioned JSON storage under user://medical_center_data/ with backups and atomic temp-file writes.

const DATA_DIR: String = "user://medical_center_data/"
const FILE_PROFILES: String = "patient_profiles.json"
const FILE_APPOINTMENTS: String = "appointments.json"
const FILE_VISITS: String = "visits.json"
const FILE_QUEUE_HISTORY: String = "queue_history.json"
const FILE_SETTINGS: String = "reception_settings.json"


static func ensure_dir(base_dir: String = DATA_DIR) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(base_dir))


static func save_json_file(filename: String, payload: Dictionary, base_dir: String = DATA_DIR) -> bool:
	ensure_dir(base_dir)
	var target_path := base_dir + filename
	var backup_path := target_path + ".bak"
	var temp_path := target_path + ".tmp"

	var abs_target := ProjectSettings.globalize_path(target_path)
	var abs_backup := ProjectSettings.globalize_path(backup_path)
	var abs_temp := ProjectSettings.globalize_path(temp_path)

	# Create backup before overwriting existing valid file
	if FileAccess.file_exists(target_path):
		DirAccess.copy_absolute(abs_target, abs_backup)

	var f := FileAccess.open(temp_path, FileAccess.WRITE)
	if f == null:
		push_error("ReceptionPersistence: Could not open temp file: " + temp_path)
		return false
	f.store_string(JSON.stringify(payload, "\t"))
	f.flush()
	f.close()

	var err := DirAccess.rename_absolute(abs_temp, abs_target)
	if err != OK:
		push_error("ReceptionPersistence: Atomic rename failed for " + target_path)
		return false
	return true


static func load_json_file(filename: String, base_dir: String = DATA_DIR) -> Dictionary:
	var target_path := base_dir + filename
	var result := _try_parse(target_path)
	if not result.is_empty():
		return result
	# Attempt automatic fallback to backup if main file is corrupt
	var backup_path := target_path + ".bak"
	if FileAccess.file_exists(backup_path):
		return _try_parse(backup_path)
	return {}


static func _try_parse(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var txt := f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(txt)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_warning("ReceptionPersistence: Corrupt JSON detected in " + path)
		return {}
	return parsed
