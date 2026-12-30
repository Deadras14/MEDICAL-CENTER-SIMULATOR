# Phase 1 — Mobile Touch Controls & Accessibility

## Files
- Scene: `scenes/ui/mobile/mobile_controls.tscn`
- Script: `scripts/ui/mobile/mobile_controls.gd`
- Settings Persistence: `autoload/settings_manager.gd`, HUD Controls Modal in `scenes/ui/hud.tscn`

## Implemented Touch Features
- **Multitouch Isolation**: Independent finger tracking (`_joy_finger`, `_cam_finger`, `_pinch_finger`) allows moving with the virtual joystick while orbiting or pinching the camera simultaneously.
- **Virtual Joystick**: Configurable deadzone (`0.14`), radial clamping, scalable size (`0.75x – 1.4x`), automatic neutral snap on touch release.
- **Camera Swipe & Pinch Region**: Right-side touch region ignores taps over UI buttons to prevent camera jumps.
- **Dynamic Interact Button**: Hidden by default; appears only when a valid interactable is in range, updating its label (`Open Door`, `Close Door`, `Sit on Waiting Chair`, `Stand Up`, `Inspect Reception Desk`, etc.).
- **Additional Controls**: Quick Walk toggle, Zoom `+`/`-`, Controls Settings, Pause.
- **Left-Handed & Right-Handed Layouts**: Mirroring toggle persisted in `user://settings.cfg`.

## Platform Validation Limitation
- Verified via Godot 4.8 desktop/headless automated tests (`test_mobile_input.gd`). Physical Android/iOS touch hardware testing and APK/IPA export validation remain pending platform SDK setup.

