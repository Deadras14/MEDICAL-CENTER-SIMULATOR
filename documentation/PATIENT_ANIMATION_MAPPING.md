# Patient Animation Mapping

## Verified Clips Used
- `casual-man.glb`, `casual-woman.glb`, `business-man.glb`, `business-woman.glb`: Verified `Skeleton3D` + `AnimationPlayer` with `Idle`, `Walk`, `Run`.
- State mapping in `PatientAnimationController`:
  - `SPAWNING`, `QUEUED`, `AWAITING_SERVICE`: `Idle`
  - `ENTERING_FACILITY`, `WALKING_TO_RECEPTION`, `WALKING_TO_SEAT`, `WALKING_TO_CONSULTATION`, `WALKING_TO_EXIT`, `LEAVING`: `Walk` (playback speed synchronized to horizontal velocity `/ 1.25`)
  - `SITTING`, `WAITING_FOR_SERVICE`: `Sitting Idle` if present on model, otherwise stable seated alignment with `Idle` and randomized timing variation (zero skeleton distortion).
- Static model `hospital-patient-in-gown.glb` (0 bones, 0 skins) is excluded from animated NPC spawning and retained in the rigging backlog.
