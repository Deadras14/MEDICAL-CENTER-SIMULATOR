# Staff Character Inventory

Inspected directly from `res://assets/characters/` and `assets/_catalog/asset_inventory.json`.

| Original Filename | Display Name | Role Suitability | Meshes | Mats | Skeleton | Skinned | Clips | Scale (m) | Import Status | Animation Compatibility | Intended Role |
|---|---|---|---:|---:|---|---|---:|---|---|---|---|
| `female-doctor-character.glb` | Female Doctor | General Physician | 1 | 1 | No | No | 0 | 1.66 | Valid | Static Only (Rigging Backlog) | `general_physician` |
| `male-doctor-character.glb` | Male Doctor | General Physician | 1 | 1 | No | No | 0 | 1.75 | Valid | Static Only (Rigging Backlog) | `general_physician` |
| `nurse-in-white-uniform.glb` | Nurse (White Uniform) | Reception / Nurse | 1 | 1 | No | No | 0 | 1.64 | Valid | Static Only (Rigging Backlog) | `receptionist` / `nurse` |
| `nurse-in-scrubs.glb` | Nurse (Scrubs) | Nurse | 1 | 1 | No | No | 0 | 1.64 | Valid | Static Only (Rigging Backlog) | `nurse` |
| `male-nurse-in-scrubs.glb` | Male Nurse | Nurse / Cleaner | 1 | 1 | No | No | 0 | 1.74 | Valid | Static Only (Rigging Backlog) | `nurse` |
| `dentist-character.glb` | Dentist | Dentist | 1 | 1 | No | No | 0 | 1.72 | Valid | Static Only (Rigging Backlog) | `dentist` |
| `pharmacist-character.glb` | Pharmacist | Pharmacist (Stage 2+) | 1 | 1 | No | No | 0 | 1.66 | Valid | Static Only (Rigging Backlog) | `pharmacist` |
| `female-scientist-in-lab-coat.glb` | Lab Scientist | Lab Tech (Stage 2+) | 1 | 1 | No | No | 0 | 1.67 | Valid | Static Only (Rigging Backlog) | `lab_technician` |
| `female-paramedic.glb` | Paramedic | Paramedic (Stage 4+) | 1 | 1 | No | No | 0 | 1.68 | Valid | Static Only (Rigging Backlog) | `paramedic` |
| `female-surgeon-in-scrubs.glb` | Surgeon | Surgeon (Stage 4+) | 1 | 1 | No | No | 0 | 1.67 | Valid | Static Only (Rigging Backlog) | `surgeon` |

## Rigged Reference Sources (Verified Compatible Skeletons)
- `business-man.glb`, `business-woman.glb`, `casual-man.glb`, `casual-woman.glb` (19-node `Skeleton3D`, `Idle`, `Walk`, `Run`) — usable for rigged administrative/support staff (e.g., Receptionist / Cleaner) when animated navigation is desired without distorting static medical staff meshes.
- `mannequin-man-36anims.glb`, `mannequin-woman-36anims.glb` (36 humanoid clips) — animation source library for future retargeting once the 10 static staff GLBs are rigged in Blender/AccuRIG.
