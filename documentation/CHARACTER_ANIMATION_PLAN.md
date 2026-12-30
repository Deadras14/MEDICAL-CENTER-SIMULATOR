# Character & Animation Integration Plan

## Verified Character Classification

### 1. Rigged & Animated Characters (8 Unique Models)
- **4 Rigged Patients**: `casual-man.glb`, `casual-woman.glb`, `business-man.glb`, `business-woman.glb` — 19-node skeleton, 1 skin, 3 clips (`Idle`, `Walk`, `Run`). Ready for immediate locomotion in Phase 1.
- **2 Full-Library Mannequins**: `mannequin-man-36anims.glb`, `mannequin-woman-36anims.glb` — 36 humanoid animations covering Locomotion (`Idle`, `Walk`, `Run`, `Walk Backward`), Idle Variations (`Look Around`, `Thinking`, `Shrug`), Social (`Wave`, `Pointing`, `Talking On Phone`, `Bow`), Seated (`Sitting Idle`), and Interactions (`Pick Up`, `Push`).
- **2 Vinish Reference Mannequins**: `vd-mannequin-man.glb`, `vd-mannequin-woman.glb` — 4 clips (`Walk`, `Run`, `Idle`, `Wave`).

### 2. Static Medical Staff & Gown Patient Models (11 Models — Rigging Required)
`dentist-character.glb`, `female-doctor-character.glb`, `male-doctor-character.glb`, `female-paramedic.glb`, `female-scientist-in-lab-coat.glb`, `female-surgeon-in-scrubs.glb`, `male-nurse-in-scrubs.glb`, `nurse-in-scrubs.glb`, `nurse-in-white-uniform.glb`, `pharmacist-character.glb`, `hospital-patient-in-gown.glb`.

- **Technical Finding**: Single-mesh static GLBs with `0` skins and `0` animations.
- **Phase 0 Handling**: Preserved untouched, wrapped as static character scenes with flush ground alignment, and NEVER falsely labeled as animated.
- **Phase 1 Rigging Workflow**: Auto-rig each preserved GLB in Blender/AccuRIG/Mixamo with a standard humanoid `Skeleton3D`, verify rest pose and clothing weights, then retarget the 36-clip library via Godot's `BoneMap` (`SkeletonProfileHumanoid`).

### 3. Missing Animation Pack
- The **Vinish.Dev 143 Animation Library** was not present in the supplied files. Clinical-specific clips (`Typing`, `Sit Down`, `Stand Up`, `Lie Down`, `Get Up`, `Open Door`) are logged in `MISSING_ASSETS.md`.
