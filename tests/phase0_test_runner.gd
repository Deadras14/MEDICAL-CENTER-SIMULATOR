extends Node
## Live runtime Phase 0 validation suite running with all Autoloads active.

var passed: int = 0
var failed: int = 0
var failures: Array[String] = []


func _assert(cond: bool, label: String) -> void:
	if cond:
		passed += 1
		print("[PASS] ", label)
	else:
		failed += 1
		failures.append(label)
		printerr("[FAIL] ", label)


func _ready() -> void:
	print("=== MEDICAL CENTER SIMULATOR — PHASE 0 LIVE RUNTIME TEST SUITE ===")

	# 1. Verify all 5 Autoloads are active
	_assert(GameManager != null, "Autoload active: GameManager")
	_assert(SaveManager != null, "Autoload active: SaveManager")
	_assert(SettingsManager != null, "Autoload active: SettingsManager")
	_assert(SceneManager != null, "Autoload active: SceneManager")
	_assert(AudioManager != null, "Autoload active: AudioManager")

	# 2. Verify all 11 configured PBR & Glass materials load cleanly
	var required_materials: Array[String] = [
		"res://assets/materials/glass/clear_glass.tres",
		"res://assets/materials/glass/frosted_glass.tres",
		"res://assets/materials/glass/blue_tinted_glass.tres",
		"res://assets/materials/glass/reflective_glass.tres",
		"res://assets/materials/walls/white_stucco.tres",
		"res://assets/materials/walls/teal_accent_wall.tres",
		"res://assets/materials/floors/clean_clinic_floor.tres",
		"res://assets/materials/floors/worn_concrete_exterior.tres",
		"res://assets/materials/wood/oak_wood_planks.tres",
		"res://assets/materials/metal/blue_metal_plate.tres",
		"res://assets/materials/facade/facade001.tres",
	]
	for mp in required_materials:
		var mat := load(mp)
		_assert(mat is StandardMaterial3D, "Load material: " + mp)

	# 3. Verify all 19 core scenes load & instantiate cleanly
	var required_scenes: Array[String] = [
		"res://scenes/main/main_menu.tscn",
		"res://scenes/ui/loading_screen.tscn",
		"res://scenes/ui/hud.tscn",
		"res://scenes/player/player.tscn",
		"res://scenes/facilities/rooms/consultation_room.tscn",
		"res://scenes/facilities/rooms/six_bed_ward.tscn",
		"res://scenes/facilities/rhu/rooms/reception_room.tscn",
		"res://scenes/facilities/rhu/rooms/waiting_room.tscn",
		"res://scenes/facilities/rhu/rooms/consultation_room.tscn",
		"res://scenes/facilities/rhu/rooms/treatment_room.tscn",
		"res://scenes/facilities/rhu/rooms/dental_room.tscn",
		"res://scenes/facilities/rhu/rooms/pharmacy_room.tscn",
		"res://scenes/facilities/rhu/rooms/staff_room.tscn",
		"res://scenes/facilities/rhu/rooms/restroom.tscn",
		"res://scenes/facilities/rhu/rhu_exterior.tscn",
		"res://scenes/facilities/rhu/rhu_interior.tscn",
		"res://scenes/facilities/rhu/rhu_main.tscn",
		"res://scenes/development/asset_gallery.tscn",
		"res://scenes/development/character_animation_lab.tscn",
	]
	for sp in required_scenes:
		var ps := load(sp) as PackedScene
		var ok := ps != null
		if ok:
			var inst := ps.instantiate()
			ok = inst != null
			if inst != null:
				inst.free()
		_assert(ok, "Load & instantiate scene: " + sp)

	# 4. Verify equipment, reception, and character wrapper scenes
	var wrapper_samples: Array[String] = [
		"res://scenes/equipment/dental/dental_chair.tscn",
		"res://scenes/equipment/diagnostic/ecg_machine.tscn",
		"res://scenes/equipment/diagnostic/ct_scanner.tscn",
		"res://scenes/equipment/diagnostic/xray_machine.tscn",
		"res://scenes/equipment/diagnostic/ultrasound_machine.tscn",
		"res://scenes/equipment/medical/hospital_bed.tscn",
		"res://scenes/equipment/medical/examination_table.tscn",
		"res://scenes/equipment/medical/wheelchair.tscn",
		"res://scenes/equipment/medical/stretcher.tscn",
		"res://scenes/equipment/medical/patient_monitor.tscn",
		"res://scenes/furniture/reception/reception_desk.tscn",
		"res://scenes/furniture/reception/reception_desk_v2.tscn",
		"res://scenes/characters/staff/female_doctor.tscn",
		"res://scenes/characters/patients/casual_man.tscn",
	]
	for wp in wrapper_samples:
		var ps := load(wp) as PackedScene
		var ok := ps != null
		if ok:
			var inst := ps.instantiate()
			ok = inst != null
			if inst != null:
				inst.free()
		_assert(ok, "Load wrapper scene: " + wp)

	# 5. Verify rigged animation source has Skeleton3D + 36 animations
	var anim_src := load("res://assets/characters/animations/mannequin-man-36anims.glb") as PackedScene
	var anim_ok := false
	if anim_src != null:
		var inst := anim_src.instantiate()
		var ap := _find_by_class(inst, "AnimationPlayer") as AnimationPlayer
		var sk := _find_by_class(inst, "Skeleton3D") as Skeleton3D
		if ap != null and sk != null and ap.get_animation_list().size() == 36:
			anim_ok = true
		inst.free()
	_assert(anim_ok, "Verify mannequin-man-36anims.glb has Skeleton3D and 36 clips")

	# 6. Verify offline SaveManager round-trip
	GameManager.start_new_game("QA Test RHU")
	GameManager.set_budget(225000)
	var saved := SaveManager.save_game("qa_test_slot")
	_assert(saved, "Offline SaveManager.save_game()")
	GameManager.set_budget(100)
	var loaded := SaveManager.load_game("qa_test_slot")
	_assert(not loaded.is_empty() and GameManager.current_budget_php == 225000 and GameManager.facility_name == "QA Test RHU", "Offline SaveManager.load_game() restores exact state")
	SaveManager.delete_save("qa_test_slot")
	_assert(not SaveManager.has_save("qa_test_slot"), "Offline SaveManager.delete_save() cleanup")

	# 7. Verify SettingsManager quality presets & camera toggle
	SettingsManager.apply_graphics_quality(SettingsManager.QualityPreset.LOW)
	_assert(SettingsManager.quality_preset == SettingsManager.QualityPreset.LOW, "SettingsManager LOW quality preset")
	SettingsManager.apply_graphics_quality(SettingsManager.QualityPreset.MEDIUM)
	_assert(SettingsManager.quality_preset == SettingsManager.QualityPreset.MEDIUM, "SettingsManager MEDIUM quality preset")
	SettingsManager.apply_graphics_quality(SettingsManager.QualityPreset.HIGH)
	_assert(SettingsManager.quality_preset == SettingsManager.QualityPreset.HIGH, "SettingsManager HIGH quality preset")

	# 8. Verify Data Resources & Catalog
	_assert(FileAccess.file_exists("res://assets/_catalog/asset_inventory.json"), "Catalog asset_inventory.json exists")
	var pat := PatientData.from_dict({"unique_id": "pat_qa", "display_name": "Juan Dela Cruz"})
	_assert(pat.unique_id == "pat_qa" and pat.display_name == "Juan Dela Cruz", "PatientData Resource round-trip")
	var stf := StaffData.new()
	stf.unique_id = "stf_qa"
	_assert(stf.to_dict()["unique_id"] == "stf_qa", "StaffData Resource serialization")

	print("=== SUMMARY: %d passed, %d failed ===" % [passed, failed])
	get_tree().quit(0 if failed == 0 else 1)


func _find_by_class(node: Node, cls: String) -> Node:
	if node.is_class(cls):
		return node
	for c in node.get_children():
		var f := _find_by_class(c, cls)
		if f != null:
			return f
	return null
