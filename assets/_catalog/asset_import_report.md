# Asset Import & Extraction Report

Generated: 2026-12-30 10:08:10

## Archives Processed

| Archive | Size (KB) | CRC OK | Files Extracted | Junk Ignored | Errors |
|---|---:|---|---:|---:|---|
| `Facade001_2K-JPG.zip` | 5414 | Yes | 11 | 0 | None |
| `Stylized Nature MegaKit[Standard].zip` | 101648 | Yes | 453 | 1 | None |
| `blue_metal_plate_4k.zip` | 33752 | Yes | 9 | 0 | None |
| `concrete_floor_worn_001_4k.zip` | 93705 | Yes | 9 | 0 | None |
| `kenney_interface-sounds.zip` | 814 | Yes | 103 | 0 | None |
| `oak_wood_planks_4k.zip` | 106670 | Yes | 9 | 0 | None |
| `polished_concrete_4k_png.zip` | 82486 | Yes | 8 | 0 | None |
| `white_stucco_4k.zip` | 79163 | Yes | 9 | 0 | None |

## Character Rigging & Animation Classification

- **Rigged + Animated Patient Models (4)**: `casual-man.glb`, `casual-woman.glb`, `business-man.glb`, `business-woman.glb` (19 nodes, 1 skin, 3 animations: `Idle`, `Walk`, `Run`).
- **Rigged + Animated Mannequin Sources (4 unique)**:
  - `mannequin-man-36anims.glb` (36 animations)
  - `mannequin-woman-36anims.glb` (36 animations)
  - `vd-mannequin-man.glb` (4 animations: `Walk`, `Run`, `Idle`, `Wave`)
  - `vd-mannequin-woman.glb` (4 animations: `Walk`, `Run`, `Idle`, `Wave`)
  - *49 byte-identical duplicate mannequin downloads were deduplicated and preserved in `assets/_source_imports/animation_sources/duplicate_downloads/`.*
- **Static Medical Staff & Patient Models (11 — NO Skeleton3D, NO Skin Weights)**:
  - `dentist-character.glb`, `female-doctor-character.glb`, `male-doctor-character.glb`, `female-paramedic.glb`, `female-scientist-in-lab-coat.glb`, `female-surgeon-in-scrubs.glb`, `male-nurse-in-scrubs.glb`, `nurse-in-scrubs.glb`, `nurse-in-white-uniform.glb`, `pharmacist-character.glb`, `hospital-patient-in-gown.glb`.
  - *These models are static single-mesh GLBs and CANNOT directly play humanoid animations until rigged in Blender/Mixamo/AccuRIG. They are integrated as static preview wrapper scenes in Phase 0.*

## Duplicate Format Handling

- `Stylized Nature MegaKit[Standard].zip` contains FBX, FBX (Unity), OBJ, and glTF copies of the same 68 models.
- Only the `glTF/` models + `Textures/` are placed in `res://assets/environment/vegetation/quaternius_nature/`.
- The FBX, FBX (Unity), and OBJ folders are preserved in `assets/_source_imports/environment_sources/quaternius_nature_megakit/` behind `.gdignore`.
