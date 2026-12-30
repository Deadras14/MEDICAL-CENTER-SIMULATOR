# Medical Equipment Interaction & Reservation

- **Status**: **Fully Implemented**
- **Files**: `scripts/interaction/medical_equipment_interactable.gd`, `scripts/management/consultation_manager.gd`
- **States**: `AVAILABLE`, `RESERVED`, `IN_USE`, `NEEDS_MAINTENANCE`, `UNAVAILABLE`.
- **Stage 1 RHU Registered Equipment**: `exam_table_01`, `bp_monitor_01`, `hospital_bed_01`, `ecg_machine_01`, `dental_chair_01` (advanced Stage 2–5 imaging equipment remains reserved for later upgrades).
- **Guarantees**: Reserved or in-use equipment cannot be double-assigned and is automatically released upon encounter completion or interrupted-session recovery.
