# Laboratory Asset Inventory

All laboratory GLB models verified inside `res://assets/` and preserved unmodified.

| Asset Filename | Path | Status | Integration |
|---|---|---|---|
| `lab-bench.glb` | `assets/furniture/laboratory/` | Imported & Mounted | `scenes/facilities/rooms/laboratory_room.tscn` (`LaboratoryBenchStation`) |
| `lab-fridge.glb` | `assets/furniture/laboratory/` | Imported & Mounted | `scenes/facilities/rooms/laboratory_room.tscn` (`StorageArea` / `LAB-STORAGE-01`) |
| `microscope.glb` | `assets/medical_equipment/laboratory/` | Imported & Mounted | `scenes/equipment/laboratory/microscope.tscn` & `LaboratoryRoom` |
| `centrifuge.glb` | `assets/medical_equipment/laboratory/` | Imported & Mounted | `scenes/equipment/laboratory/centrifuge.tscn` & `LaboratoryRoom` |
| `analytical-balance.glb` | `assets/medical_equipment/laboratory/` | Imported & Mounted | `LaboratoryBenchStation` prop in `LaboratoryRoom` |
| `test-tube-rack.glb` | `assets/medical_equipment/laboratory/` | Imported & Mounted | `LaboratoryBenchStation` prop in `LaboratoryRoom` |
| `blood-collection-tubes.glb` | `assets/medical_equipment/laboratory/` | Imported & Mounted | `SamplePackageProp` in `LaboratoryRoom` (abstract package prop only) |
| `female-scientist-in-lab-coat.glb` | `assets/characters/scientists/` | Static Mesh (`0` bones) | Preserved unmodified as `lab_technician` / `diagnostic_technician` static visual; no forced animations |
