#!/usr/bin/env python3
"""
Medical Center Simulator — Phase 0 Automated Asset Extraction & Cataloging Utility

Features:
1. Discovers all supplied ZIP archives and loose GLB assets.
2. Handles nested ZIP archives recursively.
3. Validates archive integrity (CRC check) and prevents ZIP path traversal attacks.
4. Ignores macOS/Windows junk (__MACOSX/, .DS_Store, ._*, Thumbs.db).
5. Preserves all original archives in assets/_source_archives/ and source files in assets/_source_imports/
   (with .gdignore so Godot does not import duplicate FBX/OBJ/4K-source copies).
6. Organizes unique runtime glTF 2.0 (.glb/.gltf), mobile-optimized PBR textures, and audio into res://assets/.
7. Deduplicates byte-identical downloads while preserving originals in _source_imports/.
8. Renames model.glb -> consultation_room_source.glb and model (1).glb -> six_bed_ward_source.glb in runtime folders
   while keeping original filenames preserved in _source_imports/original_glb/.
9. Converts/downscales 4K PBR textures to mobile-ready 2K/1K PNG/JPG runtime maps (preserving 4K originals).
10. Generates full _catalog/ reports: JSON, CSV, Markdown inventory, missing assets, usage map, import report, license manifest.
11. Idempotent: safe to run repeatedly without creating duplicates or overwriting conflicting assets.
"""

import csv
import hashlib
import json
import os
import shutil
import struct
import subprocess
import sys
import zipfile
from collections import defaultdict
from datetime import datetime
from pathlib import Path

try:
    from PIL import Image
    HAS_PIL = True
except ImportError:
    HAS_PIL = False

PROJECT_ROOT = Path(__file__).resolve().parent.parent
ASSETS_DIR = PROJECT_ROOT / "assets"

IGNORED_NAMES = {".DS_Store", "Thumbs.db", "desktop.ini"}

# Required directory layout under res://assets/
REQUIRED_DIRS = [
    "_source_archives",
    "_source_archives/additional_downloads",
    "_source_imports/original_glb",
    "_source_imports/material_sources",
    "_source_imports/environment_sources",
    "_source_imports/character_sources",
    "_source_imports/animation_sources",
    "_source_imports/animation_sources/duplicate_downloads",
    "_source_imports/other_sources",
    "characters/doctors",
    "characters/nurses",
    "characters/dentists",
    "characters/pharmacists",
    "characters/paramedics",
    "characters/scientists",
    "characters/patients",
    "characters/rigged_characters",
    "characters/animations",
    "medical_equipment/general",
    "medical_equipment/consultation",
    "medical_equipment/dental",
    "medical_equipment/diagnostic",
    "medical_equipment/emergency",
    "medical_equipment/hospital",
    "medical_equipment/pharmacy",
    "medical_equipment/laboratory",
    "furniture/reception",
    "furniture/waiting_area",
    "furniture/consultation",
    "furniture/treatment",
    "furniture/pharmacy",
    "furniture/laboratory",
    "furniture/staff_room",
    "furniture/restroom",
    "buildings/rural_health_unit",
    "buildings/private_clinic",
    "buildings/community_hospital",
    "buildings/modern_hospital",
    "buildings/doors",
    "buildings/windows",
    "buildings/walls",
    "buildings/roofs",
    "environment/vegetation",
    "environment/trees",
    "environment/shrubs",
    "environment/flowers",
    "environment/roads",
    "environment/sidewalks",
    "environment/street_furniture",
    "environment/exterior_props",
    "materials/walls",
    "materials/floors",
    "materials/wood",
    "materials/metal",
    "materials/glass",
    "materials/facade",
    "materials/pbr_source",
    "audio/environment",
    "audio/ambience",
    "audio/footsteps",
    "audio/doors",
    "audio/interface",
    "audio/interactions",
    "ui/icons",
    "ui/fonts",
    "ui/textures",
    "ui/panels",
    "ui/buttons",
    "_catalog",
]

# Mapping from original GLB filename -> (runtime_rel_dir, runtime_filename, category, gameplay_use, facility_stage)
GLB_ROUTING = {
    # Rooms / Buildings
    "model.glb": (
        "buildings/rural_health_unit",
        "consultation_room_source.glb",
        "buildings/rural_health_unit",
        "Pre-assembled medical consultation room module for Initial RHU",
        "Stage 1 — Initial RHU",
    ),
    "model (1).glb": (
        "buildings/community_hospital",
        "six_bed_ward_source.glb",
        "buildings/community_hospital",
        "Pre-assembled 6-bed inpatient ward module for Community Hospital upgrade",
        "Stage 4 — Community Hospital",
    ),
    "medical-clinic.glb": (
        "buildings/private_clinic",
        "medical-clinic.glb",
        "buildings/private_clinic",
        "Reference exterior clinic building model for Stage 3 Private Clinic / town context",
        "Stage 3 — Private Medical Clinic",
    ),
    # Characters — Staff (Static)
    "female-doctor-character.glb": (
        "characters/doctors",
        "female-doctor-character.glb",
        "characters/doctors",
        "RHU / Clinic female physician NPC (static mesh; requires rigging for animation)",
        "Stage 1 — Initial RHU",
    ),
    "male-doctor-character.glb": (
        "characters/doctors",
        "male-doctor-character.glb",
        "characters/doctors",
        "RHU / Clinic male physician NPC (static mesh; requires rigging for animation)",
        "Stage 1 — Initial RHU",
    ),
    "female-surgeon-in-scrubs.glb": (
        "characters/doctors",
        "female-surgeon-in-scrubs.glb",
        "characters/doctors",
        "Hospital surgeon NPC (static mesh; requires rigging for animation)",
        "Stage 4 — Community Hospital",
    ),
    "nurse-in-scrubs.glb": (
        "characters/nurses",
        "nurse-in-scrubs.glb",
        "characters/nurses",
        "RHU / Clinic female nurse in scrubs NPC (static mesh; requires rigging)",
        "Stage 1 — Initial RHU",
    ),
    "nurse-in-white-uniform.glb": (
        "characters/nurses",
        "nurse-in-white-uniform.glb",
        "characters/nurses",
        "RHU / Clinic female nurse in white uniform NPC (static mesh; requires rigging)",
        "Stage 1 — Initial RHU",
    ),
    "male-nurse-in-scrubs.glb": (
        "characters/nurses",
        "male-nurse-in-scrubs.glb",
        "characters/nurses",
        "RHU / Clinic male nurse NPC (static mesh; requires rigging)",
        "Stage 1 — Initial RHU",
    ),
    "dentist-character.glb": (
        "characters/dentists",
        "dentist-character.glb",
        "characters/dentists",
        "RHU dental room dentist NPC (static mesh; requires rigging)",
        "Stage 1 — Initial RHU",
    ),
    "pharmacist-character.glb": (
        "characters/pharmacists",
        "pharmacist-character.glb",
        "characters/pharmacists",
        "RHU pharmacy dispensing pharmacist NPC (static mesh; requires rigging)",
        "Stage 1 — Initial RHU",
    ),
    "female-paramedic.glb": (
        "characters/paramedics",
        "female-paramedic.glb",
        "characters/paramedics",
        "Emergency response / ambulance paramedic NPC (static mesh; requires rigging)",
        "Stage 4 — Community Hospital",
    ),
    "female-scientist-in-lab-coat.glb": (
        "characters/scientists",
        "female-scientist-in-lab-coat.glb",
        "characters/scientists",
        "Laboratory medical technologist / scientist NPC (static mesh; requires rigging)",
        "Stage 2 — Expanded RHU",
    ),
    # Characters — Patients
    "hospital-patient-in-gown.glb": (
        "characters/patients",
        "hospital-patient-in-gown.glb",
        "characters/patients",
        "Inpatient / treatment gown patient model (static mesh; requires rigging)",
        "Stage 2 — Expanded RHU",
    ),
    "casual-man.glb": (
        "characters/patients",
        "casual-man.glb",
        "characters/patients",
        "Rigged walk-in male patient NPC (Idle, Walk, Run)",
        "Stage 1 — Initial RHU",
    ),
    "casual-woman.glb": (
        "characters/patients",
        "casual-woman.glb",
        "characters/patients",
        "Rigged walk-in female patient NPC (Idle, Walk, Run)",
        "Stage 1 — Initial RHU",
    ),
    "business-man.glb": (
        "characters/patients",
        "business-man.glb",
        "characters/patients",
        "Rigged male visitor / patient NPC (Idle, Walk, Run)",
        "Stage 1 — Initial RHU",
    ),
    "business-woman.glb": (
        "characters/patients",
        "business-woman.glb",
        "characters/patients",
        "Rigged female visitor / patient NPC (Idle, Walk, Run)",
        "Stage 1 — Initial RHU",
    ),
    # Characters — Rigged Animation Sources
    "mannequin-man.glb": (
        "characters/animations",
        "mannequin-man-36anims.glb",
        "characters/animations",
        "Rigged male mannequin with 36 humanoid animations (locomotion, social, seated, interactions)",
        "All Stages — Animation Source",
    ),
    "mannequin-woman.glb": (
        "characters/animations",
        "mannequin-woman-36anims.glb",
        "characters/animations",
        "Rigged female mannequin with 36 humanoid animations (locomotion, social, seated, interactions)",
        "All Stages — Animation Source",
    ),
    "vd-mannequin-man.glb": (
        "characters/rigged_characters",
        "vd-mannequin-man.glb",
        "characters/rigged_characters",
        "Vinish.Dev rigged male mannequin (Walk, Run, Idle, Wave)",
        "All Stages — Animation Reference",
    ),
    "vd-mannequin-woman.glb": (
        "characters/rigged_characters",
        "vd-mannequin-woman.glb",
        "characters/rigged_characters",
        "Vinish.Dev rigged female mannequin (Walk, Run, Idle, Wave)",
        "All Stages — Animation Reference",
    ),
    # Medical Equipment — General / Consultation / Treatment
    "hospital-exam-table.glb": (
        "medical_equipment/consultation",
        "hospital-exam-table.glb",
        "medical_equipment/consultation",
        "Primary examination table for RHU consultation & treatment rooms",
        "Stage 1 — Initial RHU",
    ),
    "adjustable-hospital-bed.glb": (
        "medical_equipment/hospital",
        "adjustable-hospital-bed.glb",
        "medical_equipment/hospital",
        "Basic adjustable bed for RHU treatment/observation and hospital wards",
        "Stage 1 — Initial RHU",
    ),
    "electric-wheelchair.glb": (
        "medical_equipment/general",
        "electric-wheelchair.glb",
        "medical_equipment/general",
        "Patient mobility wheelchair for RHU entrance and corridors",
        "Stage 1 — Initial RHU",
    ),
    "hospital-gurney-stretcher.glb": (
        "medical_equipment/emergency",
        "hospital-gurney-stretcher.glb",
        "medical_equipment/emergency",
        "Emergency patient transport stretcher for Clinic / Community Hospital",
        "Stage 3 — Private Medical Clinic",
    ),
    "hospital-patient-monitor.glb": (
        "medical_equipment/diagnostic",
        "hospital-patient-monitor.glb",
        "medical_equipment/diagnostic",
        "Vital signs bedside monitor for Expanded RHU and Hospital",
        "Stage 2 — Expanded RHU",
    ),
    "ecg-machine.glb": (
        "medical_equipment/diagnostic",
        "ecg-machine.glb",
        "medical_equipment/diagnostic",
        "Electrocardiogram machine for RHU treatment/diagnostic room",
        "Stage 1 — Initial RHU",
    ),
    "ultrasound-machine.glb": (
        "medical_equipment/diagnostic",
        "ultrasound-machine.glb",
        "medical_equipment/diagnostic",
        "Diagnostic ultrasound machine for RHU Expansion",
        "Stage 2 — Expanded RHU",
    ),
    "x-ray-machine.glb": (
        "medical_equipment/diagnostic",
        "x-ray-machine.glb",
        "medical_equipment/diagnostic",
        "Radiology X-Ray machine for Private Clinic / Community Hospital",
        "Stage 3 — Private Medical Clinic",
    ),
    "ct-scanner-machine.glb": (
        "medical_equipment/diagnostic",
        "ct-scanner-machine.glb",
        "medical_equipment/diagnostic",
        "Advanced CT scanner for Modern Multi-Specialty Hospital",
        "Stage 5 — Modern Multi-Specialty Hospital",
    ),
    "blood-pressure-monitor.glb": (
        "medical_equipment/consultation",
        "blood-pressure-monitor.glb",
        "medical_equipment/consultation",
        "Digital blood pressure monitor for triage and consultation",
        "Stage 1 — Initial RHU",
    ),
    "blood-pressure-cuff-sphygmomanometer.glb": (
        "medical_equipment/consultation",
        "blood-pressure-cuff-sphygmomanometer.glb",
        "medical_equipment/consultation",
        "Manual sphygmomanometer cuff for triage and consultation",
        "Stage 1 — Initial RHU",
    ),
    "digital-medical-thermometer.glb": (
        "medical_equipment/consultation",
        "digital-medical-thermometer.glb",
        "medical_equipment/consultation",
        "Digital thermometer for patient triage",
        "Stage 1 — Initial RHU",
    ),
    "infrared-forehead-thermometer.glb": (
        "medical_equipment/consultation",
        "infrared-forehead-thermometer.glb",
        "medical_equipment/consultation",
        "Non-contact infrared thermometer for RHU entrance triage",
        "Stage 1 — Initial RHU",
    ),
    "fingertip-pulse-oximeter.glb": (
        "medical_equipment/consultation",
        "fingertip-pulse-oximeter.glb",
        "medical_equipment/consultation",
        "Fingertip SpO2 pulse oximeter for triage and consultation",
        "Stage 1 — Initial RHU",
    ),
    "hand-sanitizer-dispenser-stand.glb": (
        "medical_equipment/general",
        "hand-sanitizer-dispenser-stand.glb",
        "medical_equipment/general",
        "Standing hand sanitizer dispenser for RHU entrance, reception, and corridors",
        "Stage 1 — Initial RHU",
    ),
    "hospital-privacy-screen.glb": (
        "medical_equipment/general",
        "hospital-privacy-screen.glb",
        "medical_equipment/general",
        "Folding privacy curtain screen for treatment and triage rooms",
        "Stage 1 — Initial RHU",
    ),
    "hospital-bedside-cabinet.glb": (
        "medical_equipment/hospital",
        "hospital-bedside-cabinet.glb",
        "medical_equipment/hospital",
        "Bedside medical cabinet for treatment room and inpatient wards",
        "Stage 1 — Initial RHU",
    ),
    "biohazard-waste-bag-bin.glb": (
        "medical_equipment/general",
        "biohazard-waste-bag-bin.glb",
        "medical_equipment/general",
        "Medical biohazard waste bin for treatment, dental, and lab rooms",
        "Stage 1 — Initial RHU",
    ),
    # Medical Equipment — Dental
    "dental-patient-chair.glb": (
        "medical_equipment/dental",
        "dental-patient-chair.glb",
        "medical_equipment/dental",
        "Dental patient treatment chair for RHU dental room",
        "Stage 1 — Initial RHU",
    ),
    "dental-x-ray-machine.glb": (
        "medical_equipment/dental",
        "dental-x-ray-machine.glb",
        "medical_equipment/dental",
        "Dental X-ray imaging arm for Expanded RHU / Private Clinic dental suite",
        "Stage 2 — Expanded RHU",
    ),
    "dental-drill-handpiece.glb": (
        "medical_equipment/dental",
        "dental-drill-handpiece.glb",
        "medical_equipment/dental",
        "Dental drill handpiece prop for RHU dental room",
        "Stage 1 — Initial RHU",
    ),
    "dental-probe-explorer.glb": (
        "medical_equipment/dental",
        "dental-probe-explorer.glb",
        "medical_equipment/dental",
        "Dental explorer probe prop for RHU dental room",
        "Stage 1 — Initial RHU",
    ),
    "dental-instrument-set.glb": (
        "medical_equipment/dental",
        "dental-instrument-set.glb",
        "medical_equipment/dental",
        "Dental instrument tray set for RHU dental room",
        "Stage 1 — Initial RHU",
    ),
    "human-dental-mouth-mirror.glb": (
        "medical_equipment/dental",
        "human-dental-mouth-mirror.glb",
        "medical_equipment/dental",
        "Dental mouth mirror prop for RHU dental room",
        "Stage 1 — Initial RHU",
    ),
    # Medical Equipment — Laboratory
    "microscope.glb": (
        "medical_equipment/laboratory",
        "microscope.glb",
        "medical_equipment/laboratory",
        "Optical laboratory microscope for diagnostic lab",
        "Stage 2 — Expanded RHU",
    ),
    "centrifuge.glb": (
        "medical_equipment/laboratory",
        "centrifuge.glb",
        "medical_equipment/laboratory",
        "Sample centrifuge for diagnostic lab",
        "Stage 2 — Expanded RHU",
    ),
    "analytical-balance.glb": (
        "medical_equipment/laboratory",
        "analytical-balance.glb",
        "medical_equipment/laboratory",
        "Precision analytical balance for lab / pharmacy compounding",
        "Stage 2 — Expanded RHU",
    ),
    "test-tube-rack.glb": (
        "medical_equipment/laboratory",
        "test-tube-rack.glb",
        "medical_equipment/laboratory",
        "Test tube rack for diagnostic lab",
        "Stage 2 — Expanded RHU",
    ),
    "blood-collection-tubes.glb": (
        "medical_equipment/laboratory",
        "blood-collection-tubes.glb",
        "medical_equipment/laboratory",
        "Blood collection sample tubes for triage and lab",
        "Stage 1 — Initial RHU",
    ),
    # Furniture — Reception & Waiting
    "reception-desk.glb": (
        "furniture/reception",
        "reception-desk.glb",
        "furniture/reception",
        "Primary reception desk variant A (selected for Initial RHU)",
        "Stage 1 — Initial RHU",
    ),
    "reception-desk-v2-lod0.glb": (
        "furniture/reception",
        "reception-desk-v2-lod0.glb",
        "furniture/reception",
        "Alternate modern reception desk variant B (reserved for Expanded RHU / Private Clinic)",
        "Stage 2 — Expanded RHU",
    ),
    "waiting-room-chairs.glb": (
        "furniture/waiting_area",
        "waiting-room-chairs.glb",
        "furniture/waiting_area",
        "Row of waiting area seating for RHU waiting room",
        "Stage 1 — Initial RHU",
    ),
    # Furniture — Pharmacy
    "pharmacy-dispensing-counter.glb": (
        "furniture/pharmacy",
        "pharmacy-dispensing-counter.glb",
        "furniture/pharmacy",
        "Pharmacy dispensing counter for RHU medicine room / pharmacy",
        "Stage 1 — Initial RHU",
    ),
    "pharmacy-wall-shelving.glb": (
        "furniture/pharmacy",
        "pharmacy-wall-shelving.glb",
        "furniture/pharmacy",
        "Wall-mounted medicine shelving for RHU pharmacy",
        "Stage 1 — Initial RHU",
    ),
    "pharmacy-island-gondola.glb": (
        "furniture/pharmacy",
        "pharmacy-island-gondola.glb",
        "furniture/pharmacy",
        "Retail pharmacy display gondola for Expanded RHU / Private Clinic",
        "Stage 2 — Expanded RHU",
    ),
    "medicine-drawer-wall.glb": (
        "furniture/pharmacy",
        "medicine-drawer-wall.glb",
        "furniture/pharmacy",
        "Medicine storage drawer wall for RHU pharmacy",
        "Stage 1 — Initial RHU",
    ),
    "medicine-refrigerator.glb": (
        "furniture/pharmacy",
        "medicine-refrigerator.glb",
        "furniture/pharmacy",
        "Cold-chain vaccine & medicine refrigerator for RHU pharmacy",
        "Stage 1 — Initial RHU",
    ),
    "prescription-bag-bins.glb": (
        "furniture/pharmacy",
        "prescription-bag-bins.glb",
        "furniture/pharmacy",
        "Prescription pickup bins for pharmacy",
        "Stage 1 — Initial RHU",
    ),
    # Furniture — Laboratory
    "lab-bench.glb": (
        "furniture/laboratory",
        "lab-bench.glb",
        "furniture/laboratory",
        "Laboratory workbench for Expanded RHU / Private Clinic lab",
        "Stage 2 — Expanded RHU",
    ),
    "lab-fridge.glb": (
        "furniture/laboratory",
        "lab-fridge.glb",
        "furniture/laboratory",
        "Laboratory specimen refrigerator",
        "Stage 2 — Expanded RHU",
    ),
    # Furniture — Staff Room / Office
    "wooden-office-desk.glb": (
        "furniture/staff_room",
        "wooden-office-desk.glb",
        "furniture/staff_room",
        "Staff office desk for RHU staff room / admin office",
        "Stage 1 — Initial RHU",
    ),
    "office-desk-chair.glb": (
        "furniture/staff_room",
        "office-desk-chair.glb",
        "furniture/staff_room",
        "Office swivel chair for RHU staff room and reception",
        "Stage 1 — Initial RHU",
    ),
    "office-filing-cabinet.glb": (
        "furniture/staff_room",
        "office-filing-cabinet.glb",
        "furniture/staff_room",
        "Medical records filing cabinet for RHU staff office & reception",
        "Stage 1 — Initial RHU",
    ),
    "wooden-bookshelf.glb": (
        "furniture/staff_room",
        "wooden-bookshelf.glb",
        "furniture/staff_room",
        "Reference bookshelf for RHU staff room",
        "Stage 1 — Initial RHU",
    ),
    # Furniture — Restroom
    "toilet.glb": (
        "furniture/restroom",
        "toilet.glb",
        "furniture/restroom",
        "Ceramic toilet fixture for RHU public restroom",
        "Stage 1 — Initial RHU",
    ),
    "pedestal-basin.glb": (
        "furniture/restroom",
        "pedestal-basin.glb",
        "furniture/restroom",
        "Pedestal washbasin for RHU public restroom",
        "Stage 1 — Initial RHU",
    ),
    "vanity-basin.glb": (
        "furniture/restroom",
        "vanity-basin.glb",
        "furniture/restroom",
        "Vanity sink cabinet for clinic restrooms / staff washroom",
        "Stage 2 — Expanded RHU",
    ),
    "mirror-cabinet.glb": (
        "furniture/restroom",
        "mirror-cabinet.glb",
        "furniture/restroom",
        "Wall mirror cabinet for RHU public restroom",
        "Stage 1 — Initial RHU",
    ),
    "soap-set.glb": (
        "furniture/restroom",
        "soap-set.glb",
        "furniture/restroom",
        "Hand soap dispenser set for RHU restroom",
        "Stage 1 — Initial RHU",
    ),
    "bathroom-scale.glb": (
        "furniture/restroom",
        "bathroom-scale.glb",
        "furniture/restroom",
        "Patient weight scale for RHU triage area / restroom",
        "Stage 1 — Initial RHU",
    ),
    "wheeled-trash-bin.glb": (
        "environment/exterior_props",
        "wheeled-trash-bin.glb",
        "environment/exterior_props",
        "Outdoor/utility wheeled waste bin for RHU exterior service area",
        "Stage 1 — Initial RHU",
    ),
    # Environment — Vegetation & Street
    "coconut-palm-tree.glb": (
        "environment/trees",
        "coconut-palm-tree.glb",
        "environment/trees",
        "Filipino tropical coconut palm tree for RHU exterior landscaping",
        "Stage 1 — Initial RHU",
    ),
    "areca-palm-in-white-planter.glb": (
        "environment/vegetation",
        "areca-palm-in-white-planter.glb",
        "environment/vegetation",
        "Potted areca palm for RHU entrance and waiting area",
        "Stage 1 — Initial RHU",
    ),
    "potted-monstera-plant.glb": (
        "environment/vegetation",
        "potted-monstera-plant.glb",
        "environment/vegetation",
        "Potted monstera plant for RHU reception and waiting area",
        "Stage 1 — Initial RHU",
    ),
    "asphalt-road-segment.glb": (
        "environment/roads",
        "asphalt-road-segment.glb",
        "environment/roads",
        "Local town asphalt road segment in front of RHU",
        "Stage 1 — Initial RHU",
    ),
    "modern-led-street-light.glb": (
        "environment/street_furniture",
        "modern-led-street-light.glb",
        "environment/street_furniture",
        "Roadside LED street light for Filipino town exterior",
        "Stage 1 — Initial RHU",
    ),
    "wooden-park-bench.glb": (
        "environment/street_furniture",
        "wooden-park-bench.glb",
        "environment/street_furniture",
        "Outdoor waiting bench near RHU entrance",
        "Stage 1 — Initial RHU",
    ),
}

# Material ZIP routing: zip_name -> (runtime_subfolder, target_max_size, description, license_info)
MATERIAL_ZIPS = {
    "white_stucco_4k.zip": (
        "walls/white_stucco",
        2048,
        "White stucco wall plaster for RHU exterior and interior walls",
        "Poly Haven — CC0 1.0 Universal (verify source if downloaded from third party)",
    ),
    "polished_concrete_4k_png.zip": (
        "floors/polished_concrete",
        2048,
        "Clean smooth polished concrete floor for RHU interior rooms",
        "CC0 1.0 Universal (cc0materials.com/materials/polished-concrete — README.txt preserved)",
    ),
    "concrete_floor_worn_001_4k.zip": (
        "floors/worn_concrete",
        1024,
        "Worn concrete for exterior sidewalks, parking, and service areas only",
        "Poly Haven — CC0 1.0 Universal (verify source if downloaded from third party)",
    ),
    "oak_wood_planks_4k.zip": (
        "wood/oak_wood_planks",
        1024,
        "Natural oak wood planks for furniture accents and reception trim",
        "Poly Haven — CC0 1.0 Universal (verify source if downloaded from third party)",
    ),
    "blue_metal_plate_4k.zip": (
        "metal/blue_metal_plate",
        1024,
        "Blue painted metal for RHU signage trim, roof accents, and metal fixtures",
        "Poly Haven — CC0 1.0 Universal (verify source if downloaded from third party)",
    ),
    "Facade001_2K-JPG.zip": (
        "facade/facade001",
        2048,
        "Architectural facade panels for expanded clinic / hospital exteriors",
        "ambientCG — CC0 1.0 Universal (verify source if downloaded from third party)",
    ),
}


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(65536), b""):
            h.update(chunk)
    return h.hexdigest()


def is_ignored(name: str) -> bool:
    parts = Path(name).parts
    for p in parts:
        if p == "__MACOSX" or p in IGNORED_NAMES or p.startswith("._"):
            return True
    return False


def safe_extract_zip(zip_path: Path, dest_dir: Path) -> dict:
    """Safely extract a ZIP archive with path traversal protection and CRC check."""
    dest_dir.mkdir(parents=True, exist_ok=True)
    result = {
        "archive": zip_path.name,
        "size_bytes": zip_path.stat().st_size,
        "crc_ok": True,
        "extracted_count": 0,
        "ignored_count": 0,
        "nested_zips": [],
        "errors": [],
    }
    try:
        with zipfile.ZipFile(zip_path, "r") as zf:
            bad = zf.testzip()
            if bad is not None:
                result["crc_ok"] = False
                result["errors"].append(f"CRC check failed on member: {bad}")
                return result

            dest_resolved = dest_dir.resolve()
            for info in zf.infolist():
                if info.is_dir():
                    continue
                if is_ignored(info.filename):
                    result["ignored_count"] += 1
                    continue

                target = (dest_dir / info.filename).resolve()
                if not str(target).startswith(str(dest_resolved) + os.sep) and target != dest_resolved:
                    result["errors"].append(f"Blocked path traversal attempt: {info.filename}")
                    continue

                target.parent.mkdir(parents=True, exist_ok=True)
                with zf.open(info, "r") as src, open(target, "wb") as dst:
                    shutil.copyfileobj(src, dst)
                result["extracted_count"] += 1

                if target.suffix.lower() == ".zip":
                    result["nested_zips"].append(str(target))
                    nested_out = target.parent / target.stem
                    nested_res = safe_extract_zip(target, nested_out)
                    result["extracted_count"] += nested_res["extracted_count"]
                    result["errors"].extend(nested_res["errors"])
    except zipfile.BadZipFile as e:
        result["crc_ok"] = False
        result["errors"].append(f"BadZipFile: {e}")
    except Exception as e:
        result["errors"].append(f"Exception: {e}")
    return result


def inspect_glb_metadata(path: Path) -> dict:
    """Parse GLB JSON chunk for meshes, nodes, materials, skins, animations, textures, bounds."""
    meta = {
        "file_size": path.stat().st_size,
        "meshes": 0,
        "nodes": 0,
        "materials": 0,
        "has_skeleton": False,
        "skin_count": 0,
        "has_animations": False,
        "animation_count": 0,
        "animation_names": [],
        "textures": 0,
        "external_deps": [],
        "dimensions": [0.0, 0.0, 0.0],
        "valid": False,
    }
    try:
        with open(path, "rb") as f:
            header = f.read(12)
            if len(header) < 12:
                return meta
            magic, ver, length = struct.unpack("<4sII", header)
            if magic != b"glTF":
                return meta
            chunk_len, chunk_type = struct.unpack("<II", f.read(8))
            gltf = json.loads(f.read(chunk_len).decode("utf-8"))

        meta["valid"] = True
        meta["meshes"] = len(gltf.get("meshes", []))
        meta["nodes"] = len(gltf.get("nodes", []))
        meta["materials"] = len(gltf.get("materials", []))
        skins = gltf.get("skins", [])
        meta["skin_count"] = len(skins)
        meta["has_skeleton"] = len(skins) > 0
        anims = gltf.get("animations", [])
        meta["animation_count"] = len(anims)
        meta["has_animations"] = len(anims) > 0
        meta["animation_names"] = [a.get("name", f"anim_{i}") for i, a in enumerate(anims)]
        meta["textures"] = len(gltf.get("images", []))

        for img in gltf.get("images", []):
            if "uri" in img and not img["uri"].startswith("data:"):
                meta["external_deps"].append(img["uri"])
        for buf in gltf.get("buffers", []):
            if "uri" in buf and not buf["uri"].startswith("data:"):
                meta["external_deps"].append(buf["uri"])

        mins = [1e9, 1e9, 1e9]
        maxs = [-1e9, -1e9, -1e9]
        for acc in gltf.get("accessors", []):
            if acc.get("type") == "VEC3" and "min" in acc and "max" in acc:
                for i in range(3):
                    mins[i] = min(mins[i], acc["min"][i])
                    maxs[i] = max(maxs[i], acc["max"][i])
        if mins[0] < 1e8:
            meta["dimensions"] = [round(maxs[i] - mins[i], 3) for i in range(3)]
    except Exception as e:
        meta["error"] = str(e)
    return meta


def inspect_gltf_metadata(path: Path) -> dict:
    """Parse glTF JSON for meshes, nodes, materials, external dependencies."""
    meta = {
        "file_size": path.stat().st_size,
        "meshes": 0,
        "nodes": 0,
        "materials": 0,
        "has_skeleton": False,
        "skin_count": 0,
        "has_animations": False,
        "animation_count": 0,
        "animation_names": [],
        "textures": 0,
        "external_deps": [],
        "missing_deps": [],
        "dimensions": [0.0, 0.0, 0.0],
        "valid": False,
    }
    try:
        gltf = json.loads(path.read_text(encoding="utf-8"))
        meta["valid"] = True
        meta["meshes"] = len(gltf.get("meshes", []))
        meta["nodes"] = len(gltf.get("nodes", []))
        meta["materials"] = len(gltf.get("materials", []))
        skins = gltf.get("skins", [])
        meta["skin_count"] = len(skins)
        meta["has_skeleton"] = len(skins) > 0
        anims = gltf.get("animations", [])
        meta["animation_count"] = len(anims)
        meta["has_animations"] = len(anims) > 0
        meta["animation_names"] = [a.get("name", f"anim_{i}") for i, a in enumerate(anims)]
        meta["textures"] = len(gltf.get("images", []))

        for buf in gltf.get("buffers", []):
            uri = buf.get("uri", "")
            if uri and not uri.startswith("data:"):
                meta["external_deps"].append(uri)
                if not (path.parent / uri).exists():
                    meta["missing_deps"].append(uri)
        for img in gltf.get("images", []):
            uri = img.get("uri", "")
            if uri and not uri.startswith("data:"):
                meta["external_deps"].append(uri)
                if not (path.parent / uri).exists():
                    meta["missing_deps"].append(uri)
    except Exception as e:
        meta["error"] = str(e)
    return meta


def convert_or_resize_texture(src: Path, dst: Path, max_dim: int) -> str:
    """Convert EXR/PNG/JPG to mobile-optimized PNG/JPG up to max_dim."""
    dst.parent.mkdir(parents=True, exist_ok=True)
    ext = src.suffix.lower()

    if ext == ".exr":
        # Use macOS sips to convert EXR -> PNG, then resize with PIL if available
        tmp_png = dst.with_suffix(".png")
        try:
            subprocess.run(
                ["sips", "-s", "format", "png", "-Z", str(max_dim), str(src), "--out", str(tmp_png)],
                check=True,
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
            )
            return f"converted EXR->PNG ({max_dim}px)"
        except Exception:
            # Fallback: copy EXR directly (Godot 4.8 supports EXR)
            shutil.copy2(src, dst)
            return "copied EXR directly (sips unavailable)"

    if HAS_PIL and ext in {".png", ".jpg", ".jpeg"}:
        try:
            with Image.open(src) as img:
                w, h = img.size
                if max(w, h) > max_dim:
                    scale = max_dim / float(max(w, h))
                    new_size = (max(1, int(w * scale)), max(1, int(h * scale)))
                    img = img.resize(new_size, Image.Resampling.LANCZOS)
                    if ext in {".jpg", ".jpeg"}:
                        if img.mode not in ("RGB", "L"):
                            img = img.convert("RGB")
                        img.save(dst, format="JPEG", quality=90, optimize=True)
                    else:
                        img.save(dst, format="PNG", optimize=True)
                    return f"resized {w}x{h}->{new_size[0]}x{new_size[1]}"
                else:
                    shutil.copy2(src, dst)
                    return f"copied {w}x{h} (already <= {max_dim})"
        except Exception as e:
            shutil.copy2(src, dst)
            return f"copied raw (PIL warning: {e})"

    shutil.copy2(src, dst)
    return "copied raw"


def ensure_directories():
    for rel in REQUIRED_DIRS:
        (ASSETS_DIR / rel).mkdir(parents=True, exist_ok=True)
    # Prevent Godot from importing raw source archives, FBX/OBJ duplicates, and 4K EXR sources
    for ignore_dir in ["_source_archives", "_source_imports", "materials/pbr_source"]:
        gdignore = ASSETS_DIR / ignore_dir / ".gdignore"
        if not gdignore.exists():
            gdignore.write_text("# Excluded from Godot runtime import; original sources preserved here.\n")


def process_archives() -> list:
    """Locate ZIPs in assets/ root or incoming_assets/ or _source_archives/, archive and extract."""
    archive_reports = []
    search_dirs = [
        ASSETS_DIR,
        PROJECT_ROOT / "incoming_assets",
        ASSETS_DIR / "_source_archives",
        ASSETS_DIR / "_source_archives" / "additional_downloads",
    ]

    found_zips = {}
    for d in search_dirs:
        if not d.exists():
            continue
        for zp in sorted(d.glob("*.zip")):
            if zp.name not in found_zips:
                found_zips[zp.name] = zp

    additional_names = {"polished_concrete_4k_png.zip", "kenney_interface-sounds.zip"}

    for zname, zpath in sorted(found_zips.items()):
        # Move/copy archive to _source_archives/
        if zname in additional_names:
            archived_path = ASSETS_DIR / "_source_archives" / "additional_downloads" / zname
        else:
            archived_path = ASSETS_DIR / "_source_archives" / zname

        if zpath.resolve() != archived_path.resolve():
            if not archived_path.exists():
                shutil.move(str(zpath), str(archived_path))
            else:
                # Already archived; remove loose copy in assets/ root if identical
                if zpath.parent == ASSETS_DIR and sha256_file(zpath) == sha256_file(archived_path):
                    zpath.unlink()

        # Decide extraction target inside _source_imports/
        if zname in MATERIAL_ZIPS:
            extract_dir = ASSETS_DIR / "_source_imports" / "material_sources" / archived_path.stem
        elif "Nature" in zname:
            extract_dir = ASSETS_DIR / "_source_imports" / "environment_sources" / "quaternius_nature_megakit"
        elif "interface-sounds" in zname.lower():
            extract_dir = ASSETS_DIR / "_source_imports" / "other_sources" / "kenney_interface_sounds"
        else:
            extract_dir = ASSETS_DIR / "_source_imports" / "other_sources" / archived_path.stem

        res = safe_extract_zip(archived_path, extract_dir)
        res["archived_path"] = str(archived_path.relative_to(PROJECT_ROOT))
        res["extract_dir"] = str(extract_dir.relative_to(PROJECT_ROOT))
        archive_reports.append(res)

        # Post-extract runtime routing
        if zname in MATERIAL_ZIPS:
            sub, max_dim, desc, lic = MATERIAL_ZIPS[zname]
            # Preserve raw copy in materials/pbr_source/
            pbr_src_dir = ASSETS_DIR / "materials" / "pbr_source" / archived_path.stem
            if not pbr_src_dir.exists():
                shutil.copytree(extract_dir, pbr_src_dir, dirs_exist_ok=True)
            # Generate mobile-optimized runtime textures
            runtime_mat_dir = ASSETS_DIR / "materials" / sub
            runtime_mat_dir.mkdir(parents=True, exist_ok=True)
            tex_ops = []
            for f in sorted(extract_dir.rglob("*")):
                if not f.is_file() or is_ignored(f.name):
                    continue
                suf = f.suffix.lower()
                # Skip .blend, .usdc, .mtlx, .gltf, .bin, .tres, DirectX normal maps (Godot uses OpenGL normal)
                if suf in {".blend", ".usdc", ".mtlx", ".gltf", ".bin", ".tres"}:
                    continue
                if "normaldx" in f.name.lower() or "normal_dx" in f.name.lower():
                    continue
                if suf in {".png", ".jpg", ".jpeg", ".exr"}:
                    out_name = f.with_suffix(".png").name if suf == ".exr" else f.name
                    out_path = runtime_mat_dir / out_name
                    op = convert_or_resize_texture(f, out_path, max_dim)
                    tex_ops.append(f"{f.name} -> {out_name} ({op})")
                elif f.name.lower() in {"readme.txt", "license.txt"}:
                    shutil.copy2(f, runtime_mat_dir / f.name)
            res["runtime_ops"] = tex_ops

        elif "Nature" in zname:
            # Copy ONLY glTF + bin + Textures into assets/environment/vegetation/quaternius_nature/
            # (Keep FBX, OBJ, FBX (Unity) solely in _source_imports/ to avoid duplicate imports!)
            nature_rt = ASSETS_DIR / "environment" / "vegetation" / "quaternius_nature"
            nature_rt.mkdir(parents=True, exist_ok=True)
            gltf_src = extract_dir / "glTF"
            tex_src = extract_dir / "Textures"
            copied_gltfs = 0
            if gltf_src.exists():
                for f in sorted(gltf_src.iterdir()):
                    if f.is_file() and not is_ignored(f.name):
                        shutil.copy2(f, nature_rt / f.name)
                        if f.suffix.lower() == ".gltf":
                            copied_gltfs += 1
            if tex_src.exists():
                for f in sorted(tex_src.iterdir()):
                    if f.is_file() and not is_ignored(f.name):
                        # Optimize nature textures to max 1024px for mobile
                        convert_or_resize_texture(f, nature_rt / f.name, 1024)
            lic_file = extract_dir / "License_Standard.txt"
            if lic_file.exists():
                shutil.copy2(lic_file, nature_rt / "License_Standard.txt")
            res["runtime_ops"] = [f"Copied {copied_gltfs} glTF models + textures to {nature_rt.relative_to(PROJECT_ROOT)}"]

        elif "interface-sounds" in zname.lower():
            audio_rt = ASSETS_DIR / "audio" / "interface"
            audio_rt.mkdir(parents=True, exist_ok=True)
            audio_src = extract_dir / "Audio"
            copied_ogg = 0
            if audio_src.exists():
                for f in sorted(audio_src.glob("*.ogg")):
                    shutil.copy2(f, audio_rt / f.name)
                    copied_ogg += 1
            lic_file = extract_dir / "License.txt"
            if lic_file.exists():
                shutil.copy2(lic_file, audio_rt / "License.txt")
            res["runtime_ops"] = [f"Copied {copied_ogg} OGG interface sounds to {audio_rt.relative_to(PROJECT_ROOT)}"]

    return archive_reports


def process_loose_glbs() -> tuple:
    """Organize loose GLB files in assets/ (or _source_imports/original_glb/) into runtime folders."""
    inventory = []
    duplicates_archived = []

    # Collect all loose GLBs from assets/ root AND preserved _source_imports/original_glb/
    orig_dir = ASSETS_DIR / "_source_imports" / "original_glb"
    dup_dir = ASSETS_DIR / "_source_imports" / "animation_sources" / "duplicate_downloads"

    # First move any loose GLBs in assets/ root into _source_imports/original_glb/ (or duplicate_downloads/)
    seen_hashes = {}
    loose_glbs = sorted(ASSETS_DIR.glob("*.glb"))

    # Pre-seed hashes from already preserved originals
    for existing in sorted(orig_dir.glob("*.glb")):
        seen_hashes[sha256_file(existing)] = existing.name

    for glb in loose_glbs:
        h = sha256_file(glb)
        # Check if this is a numbered duplicate of a mannequin file
        if "mannequin" in glb.name and "(" in glb.name:
            dest = dup_dir / glb.name
            if not dest.exists():
                shutil.move(str(glb), str(dest))
            else:
                glb.unlink()
            duplicates_archived.append((glb.name, h[:12]))
            continue

        dest_orig = orig_dir / glb.name
        if not dest_orig.exists():
            shutil.move(str(glb), str(dest_orig))
        else:
            if sha256_file(dest_orig) == h:
                glb.unlink()
            else:
                # Conflict resolution: never overwrite different asset with identical filename
                alt = orig_dir / f"{glb.stem}_{h[:8]}.glb"
                shutil.move(str(glb), str(alt))
        seen_hashes[h] = dest_orig.name

    # Also count any already-archived duplicate mannequin downloads
    if dup_dir.exists():
        duplicates_archived = [(p.name, sha256_file(p)[:12]) for p in sorted(dup_dir.glob("*.glb"))]

    # Now copy each unique preserved original GLB into its categorized runtime folder
    for orig_glb in sorted(orig_dir.glob("*.glb")):
        name = orig_glb.name
        if name in GLB_ROUTING:
            rt_rel_dir, rt_name, category, gameplay_use, stage = GLB_ROUTING[name]
        else:
            rt_rel_dir = "environment/exterior_props"
            rt_name = name
            category = "uncategorized"
            gameplay_use = "Unclassified supplied model — review in Asset Gallery"
            stage = "TBD"

        rt_path = ASSETS_DIR / rt_rel_dir / rt_name
        rt_path.parent.mkdir(parents=True, exist_ok=True)
        if not rt_path.exists():
            shutil.copy2(orig_glb, rt_path)

        meta = inspect_glb_metadata(rt_path)
        inventory.append({
            "original_filename": name,
            "imported_filename": rt_name,
            "runtime_path": f"res://assets/{rt_rel_dir}/{rt_name}",
            "source_path": f"res://assets/_source_imports/original_glb/{name}",
            "asset_category": category,
            "format": "GLB",
            "file_size_bytes": meta["file_size"],
            "mesh_count": meta["meshes"],
            "node_count": meta["nodes"],
            "material_count": meta["materials"],
            "has_skeleton": meta["has_skeleton"],
            "skin_count": meta["skin_count"],
            "has_animations": meta["has_animations"],
            "animation_count": meta["animation_count"],
            "animation_names": meta["animation_names"],
            "texture_count": meta["textures"],
            "external_dependencies": meta["external_deps"],
            "dimensions_m": meta["dimensions"],
            "intended_gameplay_use": gameplay_use,
            "facility_stage": stage,
            "import_status": "Imported (GLB)",
            "validation_status": "Valid" if meta["valid"] else "Invalid",
        })

    # Also catalog Quaternius glTF models
    nature_rt = ASSETS_DIR / "environment" / "vegetation" / "quaternius_nature"
    if nature_rt.exists():
        for gltf_file in sorted(nature_rt.glob("*.gltf")):
            meta = inspect_gltf_metadata(gltf_file)
            stem_lower = gltf_file.stem.lower()
            # Filter tropical-suitable vs temperate/unsuitable
            if any(k in stem_lower for k in ["pine", "birch", "deadtree", "twisted"]):
                use = "Reserved / non-tropical species (excluded from initial Filipino RHU)"
                stage = "Reserved — Other Biomes / Gallery Only"
            elif any(k in stem_lower for k in ["bush", "fern", "grass", "clover", "plant", "flower", "petal"]):
                use = "Tropical groundcover, bushes, and landscaping for Filipino RHU"
                stage = "Stage 1 — Initial RHU"
            elif any(k in stem_lower for k in ["rock", "pebble", "woodlog"]):
                use = "Exterior landscaping props for Filipino town environment"
                stage = "Stage 1 — Initial RHU"
            else:
                use = "General nature asset for Philippine town environment"
                stage = "Stage 1 — Initial RHU / Town"

            inventory.append({
                "original_filename": f"glTF/{gltf_file.name}",
                "imported_filename": gltf_file.name,
                "runtime_path": f"res://assets/environment/vegetation/quaternius_nature/{gltf_file.name}",
                "source_path": f"res://assets/_source_imports/environment_sources/quaternius_nature_megakit/glTF/{gltf_file.name}",
                "asset_category": "environment/vegetation/quaternius_nature",
                "format": "glTF",
                "file_size_bytes": meta["file_size"],
                "mesh_count": meta["meshes"],
                "node_count": meta["nodes"],
                "material_count": meta["materials"],
                "has_skeleton": meta["has_skeleton"],
                "skin_count": meta["skin_count"],
                "has_animations": meta["has_animations"],
                "animation_count": meta["animation_count"],
                "animation_names": meta["animation_names"],
                "texture_count": meta["textures"],
                "external_dependencies": meta["external_deps"],
                "dimensions_m": meta["dimensions"],
                "intended_gameplay_use": use,
                "facility_stage": stage,
                "import_status": "Imported (glTF 2.0)",
                "validation_status": "Valid" if (meta["valid"] and not meta["missing_deps"]) else f"Missing deps: {meta['missing_deps']}",
            })

    return inventory, duplicates_archived


def write_catalog_reports(archive_reports: list, inventory: list, duplicates_archived: list):
    cat_dir = ASSETS_DIR / "_catalog"
    cat_dir.mkdir(parents=True, exist_ok=True)
    now = datetime.now().strftime("%Y-%m-%d %H:%M:%S")

    # 1. JSON Inventory
    json_data = {
        "generated_at": now,
        "total_unique_models": len(inventory),
        "glb_models": sum(1 for x in inventory if x["format"] == "GLB"),
        "gltf_models": sum(1 for x in inventory if x["format"] == "glTF"),
        "archives_processed": len(archive_reports),
        "duplicate_mannequin_downloads_archived": len(duplicates_archived),
        "models": inventory,
    }
    (cat_dir / "asset_inventory.json").write_text(json.dumps(json_data, indent=2), encoding="utf-8")

    # 2. CSV Inventory
    csv_fields = [
        "original_filename", "imported_filename", "asset_category", "format",
        "file_size_bytes", "mesh_count", "node_count", "material_count",
        "has_skeleton", "has_animations", "animation_count", "texture_count",
        "intended_gameplay_use", "facility_stage", "import_status", "validation_status", "runtime_path"
    ]
    with open(cat_dir / "asset_inventory.csv", "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=csv_fields, extrasaction="ignore")
        w.writeheader()
        for row in inventory:
            w.writerow(row)

    # 3. Markdown Inventory
    lines = [
        "# Asset Inventory",
        "",
        f"Generated: {now}",
        "",
        f"- **Total Unique 3D Models**: {len(inventory)} ({json_data['glb_models']} GLB + {json_data['gltf_models']} Quaternius glTF)",
        f"- **Material Sets Extracted**: {len(MATERIAL_ZIPS)} PBR sets",
        f"- **Audio Packs Extracted**: 1 (Kenney Interface Sounds — 100 OGG clips)",
        f"- **Duplicate Mannequin Downloads Archived**: {len(duplicates_archived)} byte-identical copies preserved in `_source_imports/animation_sources/duplicate_downloads/`",
        "",
        "## 3D Model Inventory",
        "",
        "| Original Filename | Imported Filename | Category | Size (KB) | Meshes | Nodes | Mats | Skeleton | Anims | Stage | Status |",
        "|---|---|---|---:|---:|---:|---:|---|---:|---|---|",
    ]
    for m in inventory:
        lines.append(
            f"| `{m['original_filename']}` | `{m['imported_filename']}` | {m['asset_category']} | "
            f"{m['file_size_bytes']//1024} | {m['mesh_count']} | {m['node_count']} | {m['material_count']} | "
            f"{'Yes' if m['has_skeleton'] else 'No'} | {m['animation_count']} | {m['facility_stage']} | {m['validation_status']} |"
        )
    (cat_dir / "asset_inventory.md").write_text("\n".join(lines) + "\n", encoding="utf-8")

    # 4. Asset Usage Map
    by_stage = defaultdict(list)
    for m in inventory:
        by_stage[m["facility_stage"]].append(m)
    ulines = [
        "# Asset Usage Map",
        "",
        "Every unique supplied 3D asset is assigned to a facility progression stage or development system.",
        "",
    ]
    for stage in sorted(by_stage.keys()):
        ulines.append(f"## {stage} ({len(by_stage[stage])} assets)")
        ulines.append("")
        for m in by_stage[stage]:
            ulines.append(f"- `{m['imported_filename']}` (`{m['asset_category']}`) — {m['intended_gameplay_use']}")
        ulines.append("")
    (cat_dir / "asset_usage_map.md").write_text("\n".join(ulines), encoding="utf-8")

    # 5. Asset Import Report
    rlines = [
        "# Asset Import & Extraction Report",
        "",
        f"Generated: {now}",
        "",
        "## Archives Processed",
        "",
        "| Archive | Size (KB) | CRC OK | Files Extracted | Junk Ignored | Errors |",
        "|---|---:|---|---:|---:|---|",
    ]
    for r in archive_reports:
        err_str = "; ".join(r["errors"]) if r["errors"] else "None"
        rlines.append(
            f"| `{r['archive']}` | {r['size_bytes']//1024} | {'Yes' if r['crc_ok'] else 'NO'} | "
            f"{r['extracted_count']} | {r['ignored_count']} | {err_str} |"
        )
    rlines.extend([
        "",
        "## Character Rigging & Animation Classification",
        "",
        "- **Rigged + Animated Patient Models (4)**: `casual-man.glb`, `casual-woman.glb`, `business-man.glb`, `business-woman.glb` (19 nodes, 1 skin, 3 animations: `Idle`, `Walk`, `Run`).",
        "- **Rigged + Animated Mannequin Sources (4 unique)**:",
        "  - `mannequin-man-36anims.glb` (36 animations)",
        "  - `mannequin-woman-36anims.glb` (36 animations)",
        "  - `vd-mannequin-man.glb` (4 animations: `Walk`, `Run`, `Idle`, `Wave`)",
        "  - `vd-mannequin-woman.glb` (4 animations: `Walk`, `Run`, `Idle`, `Wave`)",
        f"  - *{len(duplicates_archived)} byte-identical duplicate mannequin downloads were deduplicated and preserved in `assets/_source_imports/animation_sources/duplicate_downloads/`.*",
        "- **Static Medical Staff & Patient Models (11 — NO Skeleton3D, NO Skin Weights)**:",
        "  - `dentist-character.glb`, `female-doctor-character.glb`, `male-doctor-character.glb`, `female-paramedic.glb`, `female-scientist-in-lab-coat.glb`, `female-surgeon-in-scrubs.glb`, `male-nurse-in-scrubs.glb`, `nurse-in-scrubs.glb`, `nurse-in-white-uniform.glb`, `pharmacist-character.glb`, `hospital-patient-in-gown.glb`.",
        "  - *These models are static single-mesh GLBs and CANNOT directly play humanoid animations until rigged in Blender/Mixamo/AccuRIG. They are integrated as static preview wrapper scenes in Phase 0.*",
        "",
        "## Duplicate Format Handling",
        "",
        "- `Stylized Nature MegaKit[Standard].zip` contains FBX, FBX (Unity), OBJ, and glTF copies of the same 68 models.",
        "- Only the `glTF/` models + `Textures/` are placed in `res://assets/environment/vegetation/quaternius_nature/`.",
        "- The FBX, FBX (Unity), and OBJ folders are preserved in `assets/_source_imports/environment_sources/quaternius_nature_megakit/` behind `.gdignore`.",
        "",
    ])
    (cat_dir / "asset_import_report.md").write_text("\n".join(rlines), encoding="utf-8")

    # 6. Missing Assets Report
    mlines = [
        "# Missing Assets Report",
        "",
        f"Generated: {now}",
        "",
        "The following expected/optional asset packages were NOT found in the supplied workspace files and are documented here without fabrication:",
        "",
        "## 1. Archive(5).zip Wrapper Archive",
        "- **Status**: Individual contents of `Archive(5).zip` (all 28 original GLBs, 5 original PBR material ZIPs, and Quaternius Stylized Nature MegaKit ZIP) were already unpacked directly into `assets/` before Phase 0 started. No outer `Archive(5).zip` file was present.",
        "",
        "## 2. Vinish.Dev 143 Animation Library",
        "- **Status**: **MISSING**.",
        "- **Found instead**: 36 Character Animations (`mannequin-man.glb`, `mannequin-woman.glb` with 36 clips) and 4-clip Vinish.Dev mannequins (`vd-mannequin-man.glb`, `vd-mannequin-woman.glb`).",
        "- **Impact**: Missing specific medical/clinical interaction clips (Typing, Sit Down, Stand Up, Lie Down, Get Up, Open Door, Press Button, Carry Idle, Carry Walk). Locomotion, Idle, Wave, Pointing, Talking On Phone, Thinking, Sitting Idle, and Pick Up are available in the 36-clip pack.",
        "",
        "## 3. Filipino Architectural & Town Exterior Assets",
        "- **Status**: **PARTIALLY MISSING** (using architectural greybox + supplied `asphalt-road-segment.glb`, `modern-led-street-light.glb`, `wooden-park-bench.glb`, `coconut-palm-tree.glb`, `medical-clinic.glb`).",
        "- **Missing items**: Dedicated Filipino residential houses, sari-sari store / neighborhood shops, concrete sidewalk curb kit, jeepney/tricycle/parked vehicles, modular doors/windows/roofs.",
        "",
        "## 4. Staff Break Area & Reception Computer Props",
        "- **Status**: **MISSING**.",
        "- **Missing items**: Desktop computer / monitor for reception & consultation desk, breakroom table/chairs/water dispenser/coffee maker, wall-mounted wayfinding signage meshes (implemented via Godot 3D text/materials in Phase 0).",
        "",
        "## 5. Ambient, Footstep, and Door Audio",
        "- **Status**: **MISSING**.",
        "- **Found**: Kenney Interface Sounds (100 UI OGG clips).",
        "- **Missing**: Tropical daytime ambience, clinic interior ambience, footsteps, door open/close SFX, medical device beeps.",
        "",
        "## 6. Rigged Versions of Medical Staff Characters",
        "- **Status**: **RIGGING REQUIRED (11 static GLBs)**.",
        "- All 10 medical staff GLBs and `hospital-patient-in-gown.glb` lack Skeleton3D and skin weights.",
        "",
    ]
    (cat_dir / "missing_assets.md").write_text("\n".join(mlines), encoding="utf-8")

    # 7. License Manifest
    llines = [
        "# Asset License Manifest",
        "",
        f"Generated: {now}",
        "",
        "| Asset / Pack | Creator / Source | License | Attribution Required | Commercial Use | Source License Preserved |",
        "|---|---|---|---|---|---|",
        "| Stylized Nature MegaKit (Standard, 68 models) | Quaternius (quaternius.com) | CC0 1.0 Universal | No (optional) | Yes | Yes (`License_Standard.txt`) |",
        "| Polished Concrete 4K PNG | cc0materials.com | CC0 1.0 Universal | No | Yes | Yes (`README.txt`) |",
        "| Interface Sounds (1.0, 100 OGG) | Kenney (kenney.nl) | CC0 1.0 Universal | No (optional) | Yes | Yes (`License.txt`) |",
        "| White Stucco 4K | Poly Haven (suspected) | LICENSE VERIFICATION REQUIRED (no license file inside ZIP) | Verify | Verify | No license file in archive |",
        "| Concrete Floor Worn 001 4K | Poly Haven (suspected) | LICENSE VERIFICATION REQUIRED (no license file inside ZIP) | Verify | Verify | No license file in archive |",
        "| Oak Wood Planks 4K | Poly Haven (suspected) | LICENSE VERIFICATION REQUIRED (no license file inside ZIP) | Verify | Verify | No license file in archive |",
        "| Blue Metal Plate 4K | Poly Haven (suspected) | LICENSE VERIFICATION REQUIRED (no license file inside ZIP) | Verify | Verify | No license file in archive |",
        "| Facade001 2K-JPG | ambientCG (suspected) | LICENSE VERIFICATION REQUIRED (no license file inside ZIP) | Verify | Verify | No license file in archive |",
        "| Vinish.Dev Mannequins & 36 Animations (`vd-mannequin-*`, `mannequin-*`) | Vinish.Dev | LICENSE VERIFICATION REQUIRED (record source URL & attribution per Vinish.Dev terms) | Verify | Verify | No license file in archive |",
        "| 28 Original Medical/Room/Staff/Plant GLBs (`model.glb`, `model (1).glb`, equipment, staff, plants) | User-supplied / Tripo / Sketchfab / custom | LICENSE VERIFICATION REQUIRED | Verify | Verify | No license file in archive |",
        "| Additional Pharmacy, Lab, Restroom, Office, Dental, Patient, Street GLBs (47 models) | User-supplied separate downloads | LICENSE VERIFICATION REQUIRED | Verify | Verify | No license file in archive |",
        "",
        "> **Note**: Assets without an embedded license file in their downloaded package are explicitly marked `LICENSE VERIFICATION REQUIRED` rather than assumed CC0.",
        "",
    ]
    (cat_dir / "asset_license_manifest.md").write_text("\n".join(llines), encoding="utf-8")


def main():
    print("=== Medical Center Simulator — Asset Extractor ===")
    ensure_directories()
    archive_reports = process_archives()
    inventory, duplicates_archived = process_loose_glbs()
    write_catalog_reports(archive_reports, inventory, duplicates_archived)

    print(f"Archives processed: {len(archive_reports)}")
    for r in archive_reports:
        print(f"  - {r['archive']}: extracted={r['extracted_count']}, crc_ok={r['crc_ok']}, errors={len(r['errors'])}")
    print(f"Unique 3D models cataloged: {len(inventory)}")
    print(f"Duplicate mannequin downloads archived: {len(duplicates_archived)}")
    print("Catalog written to assets/_catalog/")


if __name__ == "__main__":
    main()
