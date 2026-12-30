class_name PatientCallManager
extends Node
## Coordinates calling the next eligible waiting patient to the consultation doorway and demo service completion.

signal patient_called(npc: PatientNPC)
signal demo_service_completed(npc: PatientNPC)
signal call_notice(message: String)

var _queue_manager: PatientQueueManager = null
var _seat_manager: WaitingSeatManager = null
var _spawn_manager: Node = null
var _consultation_slot: Marker3D = null
var _exit_marker: Marker3D = null

var active_called_patient: PatientNPC = null


func setup(queue_mgr: PatientQueueManager, seat_mgr: WaitingSeatManager, spawn_mgr: Node, consult_slot: Marker3D, exit_m: Marker3D) -> void:
	_queue_manager = queue_mgr
	_seat_manager = seat_mgr
	_spawn_manager = spawn_mgr
	_consultation_slot = consult_slot
	_exit_marker = exit_m


func call_next_patient() -> String:
	if _queue_manager == null or _spawn_manager == null:
		return "CALL SYSTEM NOT READY"

	# Do not send multiple patients into the same consultation doorway
	if is_instance_valid(active_called_patient) and not active_called_patient.is_departing():
		var msg := "CONSULTATION SLOT OCCUPIED BY #%s" % active_called_patient.data.get_formatted_queue_number()
		call_notice.emit(msg)
		return msg

	var next_entry := _queue_manager.pop_next_waiting_patient()
	if next_entry.is_empty():
		call_notice.emit("NO PATIENTS WAITING")
		return "NO PATIENTS WAITING"

	var pid: String = str(next_entry["patient_id"])
	var npc: PatientNPC = _spawn_manager.call("get_patient_by_id", pid)
	if npc == null or not is_instance_valid(npc) or npc.is_departing():
		call_notice.emit("NO PATIENTS WAITING")
		return "NO PATIENTS WAITING"

	# Release occupied or reserved waiting seat and stand up cleanly
	if _seat_manager != null and not npc.data.reserved_seat_id.is_empty():
		var exit_pos := _seat_manager.get_exit_position(npc.data.reserved_seat_id)
		npc.stand_from_seat(exit_pos)
		_seat_manager.release_patient_seat(pid)
		npc.data.reserved_seat_id = ""

	if not npc.transition_to(PatientStateMachine.State.CALLED):
		return "PATIENT CANNOT BE CALLED"

	active_called_patient = npc
	npc.transition_to(PatientStateMachine.State.WALKING_TO_CONSULTATION)
	var target_pos := _consultation_slot.global_position if _consultation_slot != null else Vector3(-10.0, 0.05, -0.8)
	var face_yaw := _consultation_slot.global_transform.basis.get_euler().y if _consultation_slot != null else 0.0
	npc.move_to(target_pos, face_yaw, true, "Proceeding to Consultation Room")

	var notice := "CALLING #%s — %s" % [npc.data.get_formatted_queue_number(), npc.data.display_name]
	patient_called.emit(npc)
	call_notice.emit(notice)
	return notice


func complete_demo_service() -> String:
	if not is_instance_valid(active_called_patient):
		call_notice.emit("NO PATIENT AT CONSULTATION")
		return "NO PATIENT AT CONSULTATION"

	var npc := active_called_patient
	active_called_patient = null

	if npc.get_current_state() == PatientStateMachine.State.WALKING_TO_CONSULTATION:
		npc.transition_to(PatientStateMachine.State.AWAITING_SERVICE)
	if npc.get_current_state() == PatientStateMachine.State.AWAITING_SERVICE:
		npc.transition_to(PatientStateMachine.State.SERVICE_IN_PROGRESS)
	npc.transition_to(PatientStateMachine.State.SERVICE_COMPLETED)
	npc.data.departure_reason = "Demo service completed"
	npc.transition_to(PatientStateMachine.State.WALKING_TO_EXIT)

	if _queue_manager != null:
		_queue_manager.remove_patient(npc.data.patient_id, true)

	var exit_pos := _exit_marker.global_position if _exit_marker != null else Vector3(0.0, 0.05, 16.5)
	npc.move_to(exit_pos, 0.0, false, "Leaving RHU")

	var notice := "DEMO SERVICE COMPLETED — #%s DEPARTING" % npc.data.get_formatted_queue_number()
	demo_service_completed.emit(npc)
	call_notice.emit(notice)
	return notice
