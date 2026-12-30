# Consultation System Architecture

- **Status**: **Fully Implemented** (Fictional, Non-Clinical Entertainment Simulation)
- **Core Files**: `scripts/management/consultation_manager.gd`, `scripts/data/consultation_data.gd`, `scripts/data/consultation_outcome.gd`
- **Encounter IDs**: Unique `ENC-000001+` persisted across saves, preventing duplicate active encounters per visit.
- **15-State Lifecycle**: `CREATED -> PATIENT_ASSIGNED -> ROOM_RESERVED -> ROOM_PREPARATION -> PATIENT_ENTERING -> PATIENT_SEATED -> ENCOUNTER_READY -> CONSULTATION_ACTIVE -> DIALOGUE_ACTIVE -> OUTCOME_RECORDED -> SERVICE_COMPLETED -> PATIENT_DEPARTING -> COMPLETED` (+ `CANCELLED`, `BLOCKED`).
- **Synchronization**: Updates `PatientVisitManager` (`CALLED -> IN_SERVICE -> COMPLETED/CANCELLED`), `ConsultationRoomManager`, `ServiceStaffAssignment`, equipment registry, and live `PatientNPC` navigation.
