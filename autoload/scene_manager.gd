extends Node
## Handles safe scene transitions with threaded loading screen progress, animations, and error reporting.

signal scene_change_started(target_path: String)
signal scene_change_finished(target_path: String)
signal scene_change_failed(target_path: String, reason: String)

const SCENE_MAIN_MENU: String = "res://scenes/main/main_menu.tscn"
const SCENE_RHU_MAIN: String = "res://scenes/facilities/rhu/rhu_main.tscn"
const SCENE_ASSET_GALLERY: String = "res://scenes/development/asset_gallery.tscn"
const SCENE_ANIMATION_LAB: String = "res://scenes/development/character_animation_lab.tscn"
const SCENE_LOADING: String = "res://scenes/ui/loading_screen.tscn"

var _is_transitioning: bool = false


func change_scene(target_path: String, use_loading_screen: bool = true, destination_title: String = "") -> bool:
	if _is_transitioning:
		return false
	if not ResourceLoader.exists(target_path):
		var msg := "SceneManager: Target scene does not exist: " + target_path
		push_error(msg)
		scene_change_failed.emit(target_path, msg)
		return false

	_is_transitioning = true
	scene_change_started.emit(target_path)

	var is_headless := DisplayServer.get_name() == "headless"
	if use_loading_screen and ResourceLoader.exists(SCENE_LOADING):
		var loading_scene := load(SCENE_LOADING) as PackedScene
		if loading_scene != null:
			var overlay := loading_scene.instantiate()
			get_tree().root.add_child(overlay)
			var title := destination_title if not destination_title.is_empty() else _infer_destination_title(target_path)
			if overlay.has_method("configure"):
				overlay.configure(title, "Initializing resources...")
			if overlay.has_method("set_progress"):
				overlay.set_progress(0.12, "Loading scene assets...")
			await get_tree().process_frame

			var req_err := ResourceLoader.load_threaded_request(target_path, "PackedScene")
			if req_err == OK:
				var progress_arr: Array = []
				var elapsed := 0.0
				var min_display := 0.0 if is_headless else 0.55
				var status := ResourceLoader.load_threaded_get_status(target_path, progress_arr)
				while status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
					var raw_p := float(progress_arr[0]) if progress_arr.size() > 0 else 0.35
					var scaled_p := 0.15 + raw_p * 0.75
					if overlay.has_method("set_progress"):
						overlay.set_progress(scaled_p, "Streaming 3D environment & staff data...")
					await get_tree().process_frame
					elapsed += get_process_delta_time()
					status = ResourceLoader.load_threaded_get_status(target_path, progress_arr)

				if status == ResourceLoader.THREAD_LOAD_LOADED:
					if overlay.has_method("set_progress"):
						overlay.set_progress(1.0, "100% — Ready! Entering facility...")
					while not is_headless and (elapsed < min_display or (overlay.has_method("is_at_full_progress") and not overlay.is_at_full_progress())):
						await get_tree().process_frame
						elapsed += get_process_delta_time()
					if not is_headless:
						await get_tree().create_timer(0.2).timeout
					var packed := ResourceLoader.load_threaded_get(target_path) as PackedScene
					var packed_err := get_tree().change_scene_to_packed(packed) if packed != null else ERR_CANT_OPEN
					await get_tree().process_frame
					if is_instance_valid(overlay):
						if overlay.has_method("fade_out_and_free"):
							await overlay.fade_out_and_free()
						else:
							overlay.queue_free()
					_finish_transition(target_path, packed_err)
					return packed_err == OK

			# Fallback to direct scene change if threaded request failed
			var fallback_err := get_tree().change_scene_to_file(target_path)
			await get_tree().process_frame
			if is_instance_valid(overlay):
				overlay.queue_free()
			_finish_transition(target_path, fallback_err)
			return fallback_err == OK

	var err := get_tree().change_scene_to_file(target_path)
	_finish_transition(target_path, err)
	return err == OK


func _infer_destination_title(target_path: String) -> String:
	match target_path:
		SCENE_RHU_MAIN:
			return GameManager.facility_name if not GameManager.facility_name.is_empty() else "Rural Health Unit"
		SCENE_MAIN_MENU:
			return "Main Menu"
		SCENE_ASSET_GALLERY:
			return "3D Asset Gallery (QA)"
		SCENE_ANIMATION_LAB:
			return "Character Animation Lab (QA)"
		_:
			return "Medical Center Simulator"


func _finish_transition(target_path: String, err: Error) -> void:
	_is_transitioning = false
	if err != OK:
		var msg := "SceneManager: Failed to change scene to %s (Error %d)" % [target_path, err]
		push_error(msg)
		scene_change_failed.emit(target_path, msg)
		return
	GameManager.current_scene_path = target_path
	scene_change_finished.emit(target_path)


func go_to_main_menu() -> void:
	GameManager.set_game_state(GameManager.GameState.MAIN_MENU)
	change_scene(SCENE_MAIN_MENU, true, "Returning to Main Menu")


func go_to_rhu() -> void:
	GameManager.set_game_state(GameManager.GameState.PLAYING)
	var title := GameManager.facility_name if not GameManager.facility_name.is_empty() else "Barangay San Isidro Rural Health Unit"
	change_scene(SCENE_RHU_MAIN, true, title)


func go_to_asset_gallery() -> void:
	GameManager.set_game_state(GameManager.GameState.DEV_GALLERY)
	change_scene(SCENE_ASSET_GALLERY, true, "3D Asset Gallery (QA)")


func go_to_animation_lab() -> void:
	GameManager.set_game_state(GameManager.GameState.DEV_ANIMATION_LAB)
	change_scene(SCENE_ANIMATION_LAB, true, "Character Animation Lab (QA)")
