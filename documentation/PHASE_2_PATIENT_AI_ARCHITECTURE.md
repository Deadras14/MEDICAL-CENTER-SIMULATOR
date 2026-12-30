# Phase 2 — Patient AI Architecture

## Core Components
- **Patient Scene**: `scenes/characters/patient/patient_npc.tscn` (`CharacterBody3D` on layer `4`, mask `1`).
- **State Machine**: `scripts/characters/patient/patient_state_machine.gd` (`PatientStateMachine` with 18 states and strict `ALLOWED_TRANSITIONS` validation preventing invalid calls or duplicate departures).
- **Navigation**: `scripts/characters/patient/patient_navigation.gd` (`PatientNavigation` driving `CharacterBody3D` from `NavigationAgent3D` path points with map-sync checks and stuck-timeout recovery).
- **Animation**: `scripts/characters/patient/patient_animation_controller.gd` (`PatientAnimationController` syncing `Walk` speed to ground velocity and adding randomized idle variation).
- **Data Model**: `scripts/characters/patient/patient_data.gd` (`PatientSimulationData` with fictional names, queue ticket, patience timer, reserved seat ID, and serialization).
- **Player Interaction**: `scripts/characters/patient/patient_interactable.gd` (`PatientInteractable` integrating into Phase 1 `InteractionManager` and reusable `InteractionPanelUI`).
- **Managers**: `PatientSpawnManager`, `PatientQueueManager`, `WaitingSeatManager`, `PatientCallManager`.
