# Art Direction — Stylized Realistic 3D

## Visual Identity

- **Style**: Stylized Realistic 3D with realistic proportions, clean geometry, optimized PBR materials, and warm tropical daylight.
- **Primary Palette**: Warm White, Medical White, Soft Teal (`#248A94`), Light Blue, Light Grey, Natural Oak, Stainless Steel.
- **Lighting**: Warm tropical sun (`DirectionalLight3D` with soft shadows) paired with shadowless soft interior fill lights for mobile performance.

## Material Guidelines

- **Interior Clinic Floors**: Clean smooth polished concrete (`assets/materials/floors/clean_clinic_floor.tres`). Worn concrete is strictly restricted to exterior sidewalks and service areas.
- **Walls**: White stucco (`assets/materials/walls/white_stucco.tres`) with soft teal wainscoting accents (`assets/materials/walls/teal_accent_wall.tres`).
- **Glass**: Four reusable materials (`clear_glass`, `frosted_glass`, `blue_tinted_glass`, `reflective_glass`) placed sparingly to minimize mobile transparent overdraw.
- **Vegetation**: Filipino tropical flora (`coconut-palm-tree`, `areca-palm`, `potted-monstera`, Quaternius tropical bushes/ferns). Temperate pine/birch/dead trees are excluded from the RHU.
