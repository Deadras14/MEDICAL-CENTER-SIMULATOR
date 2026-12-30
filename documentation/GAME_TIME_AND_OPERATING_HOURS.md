# Game Time & Facility Operating Hours

## File
- Autoload: `scripts/management/time_manager.gd` (`TimeManager`)

## Simulation Clock & Calendar
- Offline simulation clock starting `Day 1 (Mon) 08:00 AM` (`1 in-game minute = 1 real second`, configurable and pausable). Never uses the physical device clock.
- Operating Hours: Mon–Fri `07:00 AM – 05:00 PM`, Sat `07:00 AM – 12:00 PM`, Sun `Closed`.
- Exposes live status badge: `CLINIC OPEN`, `CLOSING SOON` (last 30 min), `CLINIC CLOSED`.
- Emits `day_changed` to trigger daily queue ticket sequence resets and `minute_changed` to drive automatic appointment no-show checks.
