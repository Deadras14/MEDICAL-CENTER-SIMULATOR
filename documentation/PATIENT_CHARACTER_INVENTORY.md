# Patient Character Inventory

Verified directly against imported GLB assets in `res://assets/characters/patients/` and `res://assets/characters/animations/`.

| Character ID | Asset Filename | Appearance Description | Rigged | Skinned | Available Clips | Usable Idle | Usable Walk | Usable Sit | Usable Stand | Import Status | License Status |
|---|---|---|---|---|---|---|---|---|---|---|---|
| `pat_casual_male` | `casual-man.glb` | Adult male in casual jersey & denim | Yes (19 nodes) | Yes (1 skin) | `Idle`, `Walk`, `Run` | `Idle` | `Walk` | Fallback (`Idle`) | Fallback (`Idle`) | Valid (Godot 4.8) | LICENSE VERIFICATION REQUIRED |
| `pat_casual_female` | `casual-woman.glb` | Adult female in casual top & denim | Yes (19 nodes) | Yes (1 skin) | `Idle`, `Walk`, `Run` | `Idle` | `Walk` | Fallback (`Idle`) | Fallback (`Idle`) | Valid (Godot 4.8) | LICENSE VERIFICATION REQUIRED |
| `pat_business_male` | `business-man.glb` | Adult male in formal suit & oxford | Yes (19 nodes) | Yes (1 skin) | `Idle`, `Walk`, `Run` | `Idle` | `Walk` | Fallback (`Idle`) | Fallback (`Idle`) | Valid (Godot 4.8) | LICENSE VERIFICATION REQUIRED |
| `pat_business_female` | `business-woman.glb` | Adult female in formal business attire | Yes (19 nodes) | Yes (1 skin) | `Idle`, `Walk`, `Run` | `Idle` | `Walk` | Fallback (`Idle`) | Fallback (`Idle`) | Valid (Godot 4.8) | LICENSE VERIFICATION REQUIRED |
| `pat_gown_static` | `hospital-patient-in-gown.glb` | Hospital patient in inpatient gown | **No (Static)** | **No** | None (`0`) | None | None | None | None | Valid (Static Only) | LICENSE VERIFICATION REQUIRED |

## Missing Patient Categories (Documented — Not Fabricated)
- **Elderly Male**, **Elderly Female**, **Child**, **Wheelchair User**: No dedicated rigged models were present in the supplied asset collection. Their spawn probabilities in `patient_spawn_settings.tres` are automatically redistributed across the 4 verified rigged adult models without faking diversity via random scaling.
- **Dedicated Sit Down / Sitting Idle / Stand Up**: Present in `mannequin-man-36anims.glb` (`Sitting Idle` only), NOT present in the 4 everyday patient GLBs. Seated patients use a clean, stable seated posture aligned to `SeatMarker` with `Idle` clip (zero skeleton distortion).
