# Technician Employee Integration

- **Shared Phase 5 Reuse**: Reuses `EmployeeManager`, `EmployeeRoleCatalog`, `EmployeeTaskManager`, and `EmployeePerformanceManager` — zero duplicate employee rosters.
- **Configured Roles**:
  - `diagnostic_technician` — Stage 1 (Small RHU) for ECG & Patient Monitoring
  - `lab_technician` — Stage 2 (Expanded RHU) for Laboratory Workstations
  - `radiology_technician` — Stage 4 (Community Hospital) for X-Ray & CT Imaging
- **Eligibility Checks**: Rejects off-duty (`OFF_DUTY`), on-break (`ON_BREAK`), or already-tasked employees and reports `NO QUALIFIED TECHNICIAN AVAILABLE` when none is eligible.
- **Visual Model**: `female-scientist-in-lab-coat.glb` is a static mesh (`0` bones) preserved without incompatible animations; `LaboratoryTechnicianBehavior` and `DiagnosticTechnicianBehavior` manage workplace order state cleanly.
