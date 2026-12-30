# System Architecture

## Active Phase 0 Autoloads (`autoload/`)

1. **`GameManager`**: Global game state (`BOOT`, `MAIN_MENU`, `LOADING`, `PLAYING`, `PAUSED`, `DEV_GALLERY`, `DEV_ANIMATION_LAB`), facility stage (1–5), day counter, PHP budget, reputation, serialization.
2. **`SaveManager`**: Offline local JSON save/load under `user://saves/`, schema versioning (`v1`), atomic temp-file + rename writes, payload validation.
3. **`SettingsManager`**: Persistent `user://settings.cfg` for audio volumes, `LOW`/`MEDIUM`/`HIGH` mobile graphics presets, FP/TP camera mode, and `en`/`fil` language preference.
4. **`SceneManager`**: Safe scene transitions, loading screen overlay support, error signals.
5. **`AudioManager`**: Master, Music, SFX, Ambience, and UI channels wired to Kenney Interface Sounds OGG clips.

## Future System Contracts (`scripts/management/system_interfaces.gd`)

Documented interface stubs prepared for Phase 1+: `FacilityManagerInterface`, `RoomManagerInterface`, `DepartmentManagerInterface`, `PatientManagerInterface`, `EmployeeManagerInterface`, `AppointmentManagerInterface`, `InventoryManagerInterface`, `EconomyManagerInterface`, `ConstructionManagerInterface`, `ReputationManagerInterface`, `QuestManagerInterface`, `TimeManagerInterface`.
