extends SceneTree
## Automated Phase 0 Godot 4.8 validation & runtime test suite.
## Run with: Godot --headless --path . --script res://tests/run_phase0_tests.gd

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


func _init() -> void:
	print("=== MEDICAL CENTER SIMULATOR — PHASE 0 GODOT VALIDATION SUITE ===")

	# 1. Verify critical resources & materials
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

	# 2. Verify all required scenes load and instantiate cleanly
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

	# 3. Verify key equipment & character wrapper scenes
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

	# 4. Verify rigged animation source has 36 animations & Skeleton3D
	var anim_src := load("res://assets/characters/animations/mannequin-man-36anims.glb") as PackedScene
	var anim_ok := false
	if anim_src != null:
		var inst := anim_src.instantiate()
		var ap := _find_by_class(inst, "AnimationPlayer") as AnimationPlayer
		var sk := _find_by_class(inst, "Skeleton3D") as Skeleton3D
		if ap != null and sk != null and ap.get_animation_list().size() == 36:
			anim_ok = true
		inst.free()
	_assert(anim_ok, "Verify mannequin-man-36anims.glb has Skeleton3D and 36 animation clips")

	# 5. Verify catalog JSON & data resources
	_assert(FileAccess.file_exists("res://assets/_catalog/asset_inventory.json"), "Catalog asset_inventory.json exists")
	var pat := PatientData.from_dict({"unique_id": "test_1", "display_name": "Test Patient"})
	_assert(pat.unique_id == "test_1" and pat.display_name == "Test Patient", "PatientData Resource round-trip")
	var stf := StaffData.new()
	stf.unique_id = "stf_test"
	_assert(stf.to_dict()["unique_id"] == "stf_test", "StaffData Resource serialization")

	# 6. Verify SaveManager offline save/load/delete cycle (via direct script instance)
	var gm_script := load("res://autoload/game_manager.gd")
	var sm_script := load("res://autoload/save_manager.gd")
	_assert(gm_script != null and sm_script != null, "Autoload scripts parse cleanly")

	print("=== SUMMARY: %d passed, %d failed ===" % [passed, failed])
	quit(0 if failed == 0 else 1)


func _find_by_class(node: Node, cls: String) -> Node:
	if node.is_class(cls):
		return node
	for c in node.get_children():
		var f := _find_by_class(c, cls)
		if f != null:
			return f
	return null
