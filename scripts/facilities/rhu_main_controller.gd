extends Node3D
## Connects PlayerController, MobileControls, InteractionPanel, HUD, offline Save/Restore (v3),
## and Phase 2 autonomous Patient AI (Navigation, Spawning, Queue, Waiting Seats, Calling, Debugger).

const DEFAULT_SPAWN_POS: Vector3 = Vector3(0.0, 0.1, 12.2)

@onready var player: PlayerController = $Player
@onready var hud: CanvasLayer = $HUD
@onready var rhu_nav: RHUNavigationRegion = $RHUNavigation
@onready var waiting_seats: WaitingSeatManager = $WaitingAreaSeats
@onready var queue_mgr: PatientQueueManager = $PatientQueueSystem
@onready var spawn_mgr: PatientSpawnManager = $PatientSpawnSystem
@onready var call_mgr: PatientCallManager = $PatientCallManager
@onready var reception_mgr: ReceptionManager = $ReceptionManager
@onready var consultation_mgr: ConsultationManager = $ConsultationManager
@onready var treatment_mgr: TreatmentRoomManager = $TreatmentRoomManager
@onready var employee_mgr: EmployeeManager = $EmployeeManager
@onready var pharmacy_mgr: PharmacyManager = $PharmacyManager


func _ready() -> void:
	GameManager.set_game_state(GameManager.GameState.PLAYING)
	GameManager.current_scene_path = "res://scenes/facilities/rhu/rhu_main.tscn"

	# Bind Phase 2, Phase 3, Phase 4 & Phase 5 managers
	spawn_mgr.bind_managers(queue_mgr, waiting_seats, call_mgr)
	reception_mgr.bind_world_managers(queue_mgr, spawn_mgr, waiting_seats, call_mgr)
	consultation_mgr.bind_reception(reception_mgr)
	treatment_mgr.bind_consultation_manager(consultation_mgr)
	employee_mgr.bind_consultation_manager(consultation_mgr)
	pharmacy_mgr.bind_world_managers(employee_mgr, reception_mgr, consultation_mgr)
	reception_mgr.load_all_records()
	consultation_mgr.load_encounters()
	employee_mgr.load_all_employee_data()
	pharmacy_mgr.load_all_pharmacy_data()

	# Bind HUD Queue Display, Reception Dashboard & Dev Debuggers
	if hud != null:
		var qdisp := hud.get_node_or_null("PatientQueueDisplay") as PatientQueueDisplay
		if qdisp != null:
			qdisp.bind_managers(queue_mgr, waiting_seats)
		var dbg := hud.get_node_or_null("PatientAIDebugger") as PatientAIDebugger
		if dbg != null:
			dbg.bind_systems(spawn_mgr, queue_mgr, waiting_seats, call_mgr)
		var rdash := hud.get_node_or_null("ReceptionDashboard") as ReceptionDashboardUI
		if rdash != null:
			rdash.bind_reception(reception_mgr)
			rdash.dashboard_opened.connect(func() -> void:
				if player != null: player.set_movement_locked(true)
			)
			rdash.dashboard_closed.connect(func() -> void:
				if player != null: player.set_movement_locked(false)
			)
			var rec_desk := get_node_or_null("RHUInterior/Rooms/ReceptionRoom/ReceptionDesk/Interactable") as ReceptionInteractable
			if rec_desk != null:
				rec_desk.reception_dashboard_requested.connect(rdash.open_dashboard)
		var rdbg := hud.get_node_or_null("ReceptionDebugger") as ReceptionDebugger
		if rdbg != null:
			rdbg.bind_reception(reception_mgr)

		var cscr := hud.get_node_or_null("ConsultationScreen") as ConsultationScreenUI
		if cscr != null:
			cscr.bind_manager(consultation_mgr)
			cscr.screen_opened.connect(func() -> void:
				if player != null: player.set_movement_locked(true)
			)
			cscr.screen_closed.connect(func() -> void:
				if player != null: player.set_movement_locked(false)
			)
			var cst := get_node_or_null("RHUInterior/Rooms/ConsultationRoom/ConsultationStation") as ConsultationStationInteractable
			if cst != null:
				cst.station_opened.connect(func(rid: String, _is_t: bool) -> void: cscr.open_for_room(rid))

		var tscr := hud.get_node_or_null("TreatmentScreen") as TreatmentScreenUI
		if tscr != null:
			tscr.bind_managers(consultation_mgr, treatment_mgr)
			tscr.screen_opened.connect(func() -> void:
				if player != null: player.set_movement_locked(true)
			)
			tscr.screen_closed.connect(func() -> void:
				if player != null: player.set_movement_locked(false)
			)

		var cdbg := hud.get_node_or_null("ConsultationDebugger") as ConsultationDebugger
		if cdbg != null:
			cdbg.bind_manager(consultation_mgr)

		var escr := hud.get_node_or_null("EmployeeManagementScreen") as EmployeeManagementScreenUI
		if escr != null:
			escr.bind_manager(employee_mgr)
			escr.screen_opened.connect(func() -> void:
				if player != null: player.set_movement_locked(true)
			)
			escr.screen_closed.connect(func() -> void:
				if player != null: player.set_movement_locked(false)
			)
			var staff_btn := hud.get_node_or_null("TopBar/HBox/StaffBtn") as Button
			if staff_btn != null:
				staff_btn.pressed.connect(escr.open_screen)

		var sdbg := hud.get_node_or_null("StaffAIDebugger") as StaffAIDebugger
		if sdbg != null:
			sdbg.bind_manager(employee_mgr)

		var phdash := hud.get_node_or_null("PharmacyDashboard") as PharmacyDashboardUI
		if phdash != null:
			phdash.bind_manager(pharmacy_mgr)
			phdash.dashboard_opened.connect(func() -> void:
				if player != null: player.set_movement_locked(true)
			)
			phdash.dashboard_closed.connect(func() -> void:
				if player != null: player.set_movement_locked(false)
			)
			var ph_btn := hud.get_node_or_null("TopBar/HBox/PharmacyBtn") as Button
			if ph_btn != null:
				ph_btn.pressed.connect(func() -> void: phdash.open_dashboard(0))
			var ph_cnt := get_node_or_null("RHUInterior/Rooms/PharmacyRoom/PharmacyCounterZone") as PharmacyCounterInteractable
			if ph_cnt != null:
				ph_cnt.pharmacy_dashboard_requested.connect(phdash.open_dashboard)
			var ph_pck := get_node_or_null("RHUInterior/Rooms/PharmacyRoom/PickupCounterZone") as PharmacyPickupInteractable
			if ph_pck != null:
				ph_pck.pickup_counter_opened.connect(func() -> void: phdash.open_dashboard(7))
			var ph_shf := get_node_or_null("RHUInterior/Rooms/PharmacyRoom/PharmacyStorage/ShelfZone") as PharmacyShelfInteractable
			if ph_shf != null:
				ph_shf.shelf_inspected.connect(func(_loc: String) -> void: phdash.open_dashboard(2))
			var ph_drw := get_node_or_null("RHUInterior/Rooms/PharmacyRoom/PharmacyStorage/DrawerZone") as PharmacyStorageInteractable
			if ph_drw != null:
				ph_drw.storage_opened.connect(func(_loc: String, _rcv: bool) -> void: phdash.open_dashboard(2))
			var ph_frg := get_node_or_null("RHUInterior/Rooms/PharmacyRoom/PharmacyStorage/FridgeZone") as PharmacyStorageInteractable
			if ph_frg != null:
				ph_frg.storage_opened.connect(func(_loc: String, _rcv: bool) -> void: phdash.open_dashboard(2))
			var ph_rcv := get_node_or_null("RHUInterior/Rooms/PharmacyRoom/ReceivingArea/ReceivingCounter") as PharmacyStorageInteractable
			if ph_rcv != null:
				ph_rcv.storage_opened.connect(func(_loc: String, _rcv: bool) -> void: phdash.open_dashboard(6))

		var phdbg := hud.get_node_or_null("PharmacyDebugger") as PharmacyDebugger
		if phdbg != null:
			phdbg.bind_manager(pharmacy_mgr)

		pharmacy_mgr.pharmacy_notice.connect(func(msg: String) -> void: hud.show_toast(msg, 3.5))
		employee_mgr.staff_notice.connect(func(msg: String) -> void: hud.show_toast(msg, 3.5))

		consultation_mgr.consultation_notice.connect(func(msg: String) -> void: hud.show_toast(msg, 3.5))

		reception_mgr.operation_notice.connect(func(msg: String) -> void: hud.show_toast(msg, 3.5))
		spawn_mgr.status_event.connect(func(msg: String) -> void: hud.show_toast(msg, 4.0))
		call_mgr.call_notice.connect(func(msg: String) -> void: hud.show_toast(msg, 3.5))

	# Restore saved player transform & camera if continuing
	var saved_player := SaveManager.consume_pending_player_data()
	if not saved_player.is_empty() and player != null:
		var restored := player.restore_save_data(saved_player, DEFAULT_SPAWN_POS)
		if hud != null:
			hud.show_toast("Restored saved RHU position." if restored else "Saved position was invalid; reset to RHU entrance.", 3.5)
	elif hud != null:
		hud.show_toast("Welcome to " + GameManager.facility_name + " (F3: Patient AI Debugger)", 4.5)

	# Restore saved Phase 2 patients after navigation synchronization (or start fresh)
	var saved_patients := SaveManager.consume_pending_patients_data()
	if not saved_patients.is_empty():
		spawn_mgr.call_deferred("restore_simulation", saved_patients)

	if player == null or hud == null:
		return

	# Player -> HUD signals
	player.interaction_target_changed.connect(hud.set_interaction_prompt)
	player.interaction_panel_requested.connect(hud.open_interaction_panel)
	player.interaction_feedback.connect(hud.show_toast)

	# MobileControls -> Player unified input API
	var mob: MobileControls = hud.mobile_controls
	mob.move_input_changed.connect(player.set_virtual_move_input)
	mob.camera_dragged.connect(func(d: Vector2) -> void: player.apply_camera_look_delta(d, true))
	mob.zoom_requested.connect(player.request_zoom)
	mob.interact_pressed.connect(player.request_interact)
	mob.fast_walk_toggled.connect(player.set_virtual_fast_walk)

	# InteractionPanel -> Player movement lock & secondary actions
	var ipanel: InteractionPanelUI = hud.interaction_panel
	ipanel.panel_opened.connect(func() -> void: player.set_movement_locked(true))
	ipanel.panel_closed.connect(func() -> void: player.set_movement_locked(false))
	ipanel.secondary_action_triggered.connect(func(src: Object) -> void:
		if src is ReceptionInteractable:
			call_mgr.call_next_patient()
		elif src != null and src.has_method("execute_secondary_action"):
			src.call("execute_secondary_action", player)
	)

	# Settings live sync -> PlayerCameraController
	SettingsManager.settings_changed.connect(func() -> void:
		if player != null and player.camera_controller != null:
			player.camera_controller.apply_user_preferences()
	)

	# Save button -> saves GameManager + Player + Patient simulation + Phase 3 Reception records
	hud.save_requested.connect(func() -> void:
		var ok1 := SaveManager.save_game(
			SaveManager.DEFAULT_SLOT,
			{},
			player.get_save_data(),
			spawn_mgr.serialize_simulation()
		)
		var ok2 := reception_mgr.save_all_records()
		var ok3 := consultation_mgr.save_encounters()
		var ok4 := employee_mgr.save_all_employee_data()
		var ok5 := pharmacy_mgr.save_all_pharmacy_data()
		hud.show_toast("Offline save completed (all facility, patient, staff & pharmacy records)." if (ok1 and ok2 and ok3 and ok4 and ok5) else "Save failed!")
	)
