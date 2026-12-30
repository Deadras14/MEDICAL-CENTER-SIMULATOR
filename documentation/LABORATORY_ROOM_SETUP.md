# Laboratory Room Setup

- **Scene**: `scenes/facilities/rooms/laboratory_room.tscn`
- **Navigation**: Dedicated `NavigationRegion3D` covering walkable floor around bench, fridge, and result desk.
- **Stations Mounted**: `LaboratoryBenchStation` (`lab-bench.glb`, `analytical-balance.glb`, `test-tube-rack.glb`, `blood-collection-tubes.glb`), `MicroscopeStation` (`microscope.tscn`), `CentrifugeStation` (`centrifuge.tscn`), `StorageArea` (`lab-fridge.glb`), and `ResultProcessingStation`.
- **Markers**: `LaboratoryEntranceMarker`, `PatientWaitingMarker`, `TechnicianStation`, `PatientExitMarker`.
- **Interactables**: `LaboratoryStationInteractable` (`LAB-WS-BENCH-01`, `LAB-STORAGE-01`, `LAB-WS-RESULT-01`) with solid `StaticBody3D` collision shapes.
