# Dental Animation Compatibility

## Patient Sitting & Reclined Chair Behavior (`DentalPatientAnimationController`)
- Script: `scripts/characters/patient/dental_patient_animation_controller.gd`
- **Rigged Characters**: When a patient NPC or the player uses a verified rigged humanoid skeleton (`Skeleton3D` with `Hips`, `LeftUpLeg`, `RightUpLeg`, `LeftLeg`, `RightLeg`), the controller applies a calibrated reclined seated posture aligned with `DentalPatientSeat` so the upper body rests cleanly against the dental chair backrest and legs remain forward without passing through the chair mesh.
- **Static Fallback**: If a character model lacks a compatible humanoid skeleton (`Skeleton3D` absent or unmapped), the controller cleanly positions the visual root at `DentalPatientStand` / `DentalPatientSeat` without forcing incompatible animation clips or logging bone errors.

## Dentist Character Compatibility (`dentist-character.glb`)
- Verified via GLB inspection: `0` skeleton nodes, `0` skinning weights, `0` embedded animation clips.
- **Policy**: Preserved intact as a static workstation visual model inside Phase 5's `StaffCharacterBase` wrapper. Incompatible Mixamo/65-bone animation clips are **never** forced onto it. Rigging remains tracked in the production backlog.
