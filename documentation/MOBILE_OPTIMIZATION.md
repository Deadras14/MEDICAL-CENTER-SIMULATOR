# Mobile Optimization Report (Android & iOS)

## Renderer & Compression
- **Renderer**: Godot 4.8 **Mobile** renderer (`renderer/rendering_method="mobile"`).
- **VRAM Compression**: `textures/vram_compression/import_etc2_astc=true` enabled for Android (ETC2) and iOS (ASTC).
- **Export Templates**: Android SDK / iOS Xcode export templates were NOT tested or exported during Phase 0; real on-device profiling is required before promising target FPS.

## Optimizations Implemented in Phase 0
1. **Texture Downscaling**: 4K source textures preserved in `_source_imports/` behind `.gdignore`; runtime textures resized to 2K (walls/floors/facade) and 1K (wood/metal/nature).
2. **Duplicate Format Exclusion**: Quaternius FBX/OBJ copies and 49 duplicate mannequin downloads excluded from Godot runtime import via `.gdignore`.
3. **Lighting Budget**: Single shadow-casting `DirectionalLight3D` (tropical sun, 55m max shadow distance); interior `OmniLight3D` nodes have `shadow_enabled = false`.
4. **Quality Presets (`SettingsManager`)**:
   - `LOW`: 0.75× 3D render scale, MSAA off, 1024 shadow atlas.
   - `MEDIUM`: 0.90× 3D render scale, 2× MSAA, 2048 shadow atlas.
   - `HIGH`: 1.00× 3D render scale, 4× MSAA, 4096 shadow atlas.
5. **Collision**: Simple `BoxShape3D` colliders on architectural walls and interactable equipment wrappers.
