extends Node
## Master Phase 1 Godot 4.8 Automated Test Runner — executes all 7 Phase 1 test modules + RHU Main walkthrough check.

const TestMovement = preload("res://tests/player/test_player_movement.gd")
const TestCamera = preload("res://tests/player/test_camera_controls.gd")
const TestInteraction = preload("res://tests/interaction/test_interaction_detection.gd")
const TestDoor = preload("res://tests/interaction/test_door_interaction.gd")
const TestChair = preload("res://tests/interaction/test_chair_interaction.gd")
const TestMobile = preload("res://tests/mobile/test_mobile_input.gd")
const TestSave = preload("res://tests/save/test_player_save_restore.gd")

var passed: int = 0
var failed: int = 0


func _assert(cond: bool, label: String) -> void:
	if cond:
		passed += 1
		print("[PASS] ", label)
	else:
		failed += 1
		printerr("[FAIL] ", label)


func _ready() -> void:
	print("=== MEDICAL CENTER SIMULATOR — PHASE 1 TEST SUITE ===")
	var fn := Callable(self, "_assert")

	TestMovement.run(self, fn)
	TestCamera.run(self, fn)
	TestInteraction.run(self, fn)
	TestDoor.run(self, fn)
	TestChair.run(self, fn)
	TestMobile.run(self, fn)
	TestSave.run(self, fn)

	# Full RHU Main scene walkthrough integration check
	var rhu_ps := load("res://scenes/facilities/rhu/rhu_main.tscn") as PackedScene
	_assert(rhu_ps != null, "RHUWalkthrough: rhu_main.tscn loads cleanly")
	if rhu_ps != null:
		var rhu := rhu_ps.instantiate()
		add_child(rhu)
		_assert(rhu.get_node_or_null("RHUExterior/BuildingShell/MainEntranceDoor") != null, "RHUWalkthrough: MainEntranceDoor present in RHU exterior")
		_assert(rhu.get_node_or_null("RHUInterior/InteriorLights/LobbyLightSwitch") != null, "RHUWalkthrough: LobbyLightSwitch present in RHU interior")
		_assert(rhu.get_node_or_null("HUD/MobileControls") != null, "RHUWalkthrough: MobileControls active in HUD")
		_assert(rhu.get_node_or_null("HUD/InteractionPanel") != null, "RHUWalkthrough: InteractionPanel active in HUD")
		rhu.queue_free()

	print("=== PHASE 1 SUMMARY: %d passed, %d failed ===" % [passed, failed])
	get_tree().quit(0 if failed == 0 else 1)

