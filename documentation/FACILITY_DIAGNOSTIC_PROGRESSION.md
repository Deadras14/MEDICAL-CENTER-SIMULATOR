# Facility Diagnostic Progression

Configured via `resources/departments/diagnostic/diagnostic_unlocks.tres` (`DiagnosticUnlocksConfig`):

| Facility Stage | Unlocked Equipment & Services | Unlocked Technician Roles |
|---|---|---|
| **Stage 1 — Small RHU** | `EQ-MONITOR-01` (Patient Monitor), `EQ-ECG-01` (ECG), `EQ-LAB-BENCH-01` | `diagnostic_technician` |
| **Stage 2 — Expanded RHU** | `EQ-LAB-MICROSCOPE-01`, `EQ-LAB-CENTRIFUGE-01`, Full Laboratory Services | `lab_technician` |
| **Stage 3 — Private Clinic** | `EQ-ULTRASOUND-01` (Ultrasound Service) | Expanded Diagnostic Staff |
| **Stage 4 — Community Hospital** | `EQ-XRAY-01` (X-Ray Diagnostic Service) | `radiology_technician` |
| **Stage 5 — Modern Multi-Specialty Hospital** | `EQ-CT-01` (CT Imaging Service) | Advanced Imaging Staff |

Locked equipment models remain catalogued in `scenes/equipment/diagnostic/` and display `FACILITY UPGRADE REQUIRED` until unlocked.
