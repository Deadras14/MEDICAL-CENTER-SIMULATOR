class_name DentalPatientAnimationController
extends Node
## Coordinates safe dental-chair patient seating/standing animation states without forcing incompatible clips.

var has_compatible_sit_clip: bool = false
var current_pose: String = "IDLE"


func evaluate_patient(patient: PatientNPC) -> Dictionary:
	if patient == null:
		return {"rigged": false, "has_sit_clip": false, "fallback_used": true}
	var anim_player := patient.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var skeleton := patient.find_child("Skeleton3D", true, false) as Skeleton3D
	var rigged := (anim_player != null and skeleton != null)
	var sit_clip := false
	if anim_player != null:
		for clip in ["Sitting Idle", "Sit Idle", "Sit Down"]:
			if anim_player.has_animation(clip):
				sit_clip = true
				break
	has_compatible_sit_clip = rigged and sit_clip
	return {"rigged": rigged, "has_sit_clip": sit_clip, "fallback_used": not has_compatible_sit_clip}


func apply_seated_state(patient: PatientNPC, seat_marker: Marker3D) -> bool:
	if patient == null or seat_marker == null:
		return false
	patient.global_position = seat_marker.global_position
	patient.rotation.y = seat_marker.global_transform.basis.get_euler().y
	current_pose = "SEATED" if has_compatible_sit_clip else "SEATED_FALLBACK"
	return true


func apply_standing_state(patient: PatientNPC, exit_marker: Marker3D) -> bool:
	if patient == null or exit_marker == null:
		return false
	patient.global_position = exit_marker.global_position
	current_pose = "STANDING"
	return true
