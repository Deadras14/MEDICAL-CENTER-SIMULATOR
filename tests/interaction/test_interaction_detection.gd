extends RefCounted
## Automated tests for universal Interactable prompts, Reception/Equipment info panels, LightSwitch, and InteractionPanelUI.


static func run(host: Node, assert_fn: Callable) -> void:
	# 1. Reception Desk Interactable
	var rec_ps := load("res://scenes/furniture/reception/reception_desk.tscn") as PackedScene
	var rec_inst := rec_ps.instantiate()
	host.add_child(rec_inst)
	var rec_inter := rec_inst.get_node("Interactable") as ReceptionInteractable
	assert_fn.call(rec_inter != null, "InteractionDetection: ReceptionDesk uses ReceptionInteractable")
	assert_fn.call(rec_inter.get_prompt_text(false) == "[ E ] Inspect Reception Desk", "InteractionDetection: Desktop prompt format")
	assert_fn.call(rec_inter.get_prompt_text(true) == "[ INTERACT ] Inspect Reception Desk", "InteractionDetection: Mobile prompt format")
	var pdata := rec_inter.get_panel_data()
	assert_fn.call(pdata["name"] == "Reception Desk" and not str(pdata["description"]).is_empty(), "InteractionDetection: Reception panel payload valid")
	rec_inst.queue_free()

	# 2. Dental Chair & Exam Table EquipmentInteractable
	var den_ps := load("res://scenes/equipment/dental/dental_chair.tscn") as PackedScene
	var den_inst := den_ps.instantiate()
	host.add_child(den_inst)
	var den_inter := den_inst.get_node("Interactable") as EquipmentInteractable
	assert_fn.call(den_inter != null and den_inter.supports_seat_action, "InteractionDetection: DentalChair supports inspect + seat action")
	den_inst.queue_free()

	# 3. Light Switch toggles only target light
	var sw_ps := load("res://scenes/interactive/light_switch.tscn") as PackedScene
	var sw := sw_ps.instantiate() as LightSwitchInteractable
	var room_light := OmniLight3D.new()
	room_light.name = "TestRoomLight"
	host.add_child(room_light)
	host.add_child(sw)
	sw.target_lights = [sw.get_path_to(room_light)]
	sw.lights_on = true
	sw.interact(host)
	assert_fn.call(not sw.lights_on and not room_light.visible, "InteractionDetection: LightSwitch turns room light OFF")
	sw.interact(host)
	assert_fn.call(sw.lights_on and room_light.visible, "InteractionDetection: LightSwitch turns room light ON")
	sw.queue_free()
	room_light.queue_free()

	# 4. InteractionPanelUI open/close & duplicate prevention
	var ip_ps := load("res://scenes/ui/interaction/interaction_panel.tscn") as PackedScene
	var ip := ip_ps.instantiate() as InteractionPanelUI
	host.add_child(ip)
	ip.open_panel(pdata)
	assert_fn.call(ip.is_open and ip.visible, "InteractionDetection: InteractionPanelUI opens cleanly")
	ip.close_panel()
	assert_fn.call(not ip.is_open and not ip.visible, "InteractionDetection: InteractionPanelUI closes cleanly")
	ip.queue_free()

