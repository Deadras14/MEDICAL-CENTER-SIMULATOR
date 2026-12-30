# Employee Animation Mapping

## Overview
`StaffAnimationController` (`scripts/characters/staff/staff_animation_controller.gd`) maps `StaffStateMachine` states to verified animation clips without ever forcing incompatible skeletons or mislabeling static meshes.

## Verified Rigged vs Static Staff Models
| Model Asset | Rigged / Skinned | Verified Clips | Used By Role(s) | Locomotion Mode |
|---|---|---|---|---|
| `business-woman.glb` | Yes (`Skeleton3D`, skinned) | `Idle`, `Walk`, `Run` | `receptionist` | Full `AnimationPlayer` `Idle`/`Walk` |
| `casual-man.glb` | Yes (`Skeleton3D`, skinned) | `Idle`, `Walk`, `Run` | `cleaner` | Full `AnimationPlayer` `Idle`/`Walk` |
| `casual-woman.glb` | Yes (`Skeleton3D`, skinned) | `Idle`, `Walk`, `Run` | `cleaner` | Full `AnimationPlayer` `Idle`/`Walk` |
| `female-doctor-character.glb` | No (static mesh, 0 bones) | None | `general_physician` | Safe static posture (no fake clips) |
| `male-doctor-character.glb` | No (static mesh, 0 bones) | None | `general_physician` | Safe static posture (no fake clips) |
| `nurse-in-scrubs.glb` | No (static mesh, 0 bones) | None | `nurse` | Safe static posture (no fake clips) |
| `nurse-in-white-uniform.glb` | No (static mesh, 0 bones) | None | `nurse` | Safe static posture (no fake clips) |
| `male-nurse-in-scrubs.glb` | No (static mesh, 0 bones) | None | `nurse` | Safe static posture (no fake clips) |
| `dentist-character.glb` | No (static mesh, 0 bones) | None | `dentist` | Safe static posture (no fake clips) |
| `pharmacist-character.glb` | No (static mesh, 0 bones) | None | `pharmacist` (Stage 2+) | Safe static posture (no fake clips) |
| `female-scientist-in-lab-coat.glb` | No (static mesh, 0 bones) | None | `lab_technician` (Stage 2+) | Safe static posture (no fake clips) |
| `female-paramedic.glb` | No (static mesh, 0 bones) | None | `paramedic` (Stage 4+) | Safe static posture (no fake clips) |
| `female-surgeon-in-scrubs.glb` | No (static mesh, 0 bones) | None | `surgeon` (Stage 4+) | Safe static posture (no fake clips) |

## State-to-Clip Mapping (Rigged Models)
- `ARRIVING_FOR_SHIFT`, `WALKING_TO_WORKSTATION`, `WALKING_TO_ROOM`, `WALKING_TO_BREAK`, `LEAVING_SHIFT` → `Walk`
- `IDLE_AT_WORKSTATION`, `PERFORMING_TASK`, `WAITING_FOR_PATIENT`, `IN_CONSULTATION`, `PREPARING_ROOM`, `CLEANING_ROOM`, `ON_BREAK` → `Idle`
- Static medical character GLBs preserve their original appearance and remain on the documented rigging backlog for future humanoid skinning.
