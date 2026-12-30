#!/usr/bin/env python3
"""
Generates Godot 4.8 wrapper .tscn scenes for rooms, medical equipment, furniture, characters, and vegetation.
Each scene wraps the original imported GLB without modifying source models.
"""

from pathlib import Path

PROJECT_ROOT = Path(__file__).resolve().parent.parent

# (scene_rel_path, glb_res_path, display_name, category, stage, target_height_m, is_rigged, interactable_cat, action_prompt, col_size)
SCENES = [
    # Pre-assembled Room Modules (Part 4.1) — keep native scale (target_height_m=0.0)
    ("scenes/facilities/rooms/consultation_room.tscn", "res://assets/buildings/rural_health_unit/consultation_room_source.glb",
     "Consultation Room Module", "rooms", 1, 0.0, False, None, "", None),
    ("scenes/facilities/rooms/six_bed_ward.tscn", "res://assets/buildings/community_hospital/six_bed_ward_source.glb",
     "Six-Bed Inpatient Ward", "rooms", 4, 0.0, False, None, "", None),

    # Medical Equipment (Part 4.2 — exact required paths)
    ("scenes/equipment/dental/dental_chair.tscn", "res://assets/medical_equipment/dental/dental-patient-chair.glb",
     "Dental Patient Chair", "medical_equipment/dental", 1, 1.35, False, 1, "Inspect", (1.2, 1.35, 1.6)),
    ("scenes/equipment/diagnostic/ecg_machine.tscn", "res://assets/medical_equipment/diagnostic/ecg-machine.glb",
     "ECG Machine", "medical_equipment/diagnostic", 1, 1.25, False, 1, "Inspect", (0.7, 1.25, 0.7)),
    ("scenes/equipment/diagnostic/ct_scanner.tscn", "res://assets/medical_equipment/diagnostic/ct-scanner-machine.glb",
     "CT Scanner", "medical_equipment/diagnostic", 5, 2.1, False, 1, "Inspect", (2.2, 2.1, 2.0)),
    ("scenes/equipment/diagnostic/xray_machine.tscn", "res://assets/medical_equipment/diagnostic/x-ray-machine.glb",
     "X-Ray Machine", "medical_equipment/diagnostic", 3, 2.1, False, 1, "Inspect", (1.0, 2.1, 1.8)),
    ("scenes/equipment/diagnostic/ultrasound_machine.tscn", "res://assets/medical_equipment/diagnostic/ultrasound-machine.glb",
     "Ultrasound Machine", "medical_equipment/diagnostic", 2, 1.45, False, 1, "Inspect", (0.7, 1.45, 0.9)),
    ("scenes/equipment/medical/hospital_bed.tscn", "res://assets/medical_equipment/hospital/adjustable-hospital-bed.glb",
     "Adjustable Hospital Bed", "medical_equipment/hospital", 1, 1.05, False, 5, "Inspect", (1.0, 1.05, 2.1)),
    ("scenes/equipment/medical/examination_table.tscn", "res://assets/medical_equipment/consultation/hospital-exam-table.glb",
     "Examination Table", "medical_equipment/consultation", 1, 0.95, False, 5, "Inspect", (0.8, 0.95, 1.9)),
    ("scenes/equipment/medical/wheelchair.tscn", "res://assets/medical_equipment/general/electric-wheelchair.glb",
     "Electric Wheelchair", "medical_equipment/general", 1, 1.05, False, 1, "Inspect", (0.75, 1.05, 1.0)),
    ("scenes/equipment/medical/stretcher.tscn", "res://assets/medical_equipment/emergency/hospital-gurney-stretcher.glb",
     "Hospital Gurney Stretcher", "medical_equipment/emergency", 3, 0.95, False, 5, "Inspect", (0.85, 0.95, 1.95)),
    ("scenes/equipment/medical/patient_monitor.tscn", "res://assets/medical_equipment/diagnostic/hospital-patient-monitor.glb",
     "Patient Vital Monitor", "medical_equipment/diagnostic", 2, 1.45, False, 1, "Inspect", (0.6, 1.45, 0.6)),

    # Additional RHU Medical & Triage Equipment
    ("scenes/equipment/medical/blood_pressure_monitor.tscn", "res://assets/medical_equipment/consultation/blood-pressure-monitor.glb",
     "Blood Pressure Monitor", "medical_equipment/consultation", 1, 0.25, False, 1, "Use", (0.3, 0.25, 0.3)),
    ("scenes/equipment/medical/hand_sanitizer_stand.tscn", "res://assets/medical_equipment/general/hand-sanitizer-dispenser-stand.glb",
     "Hand Sanitizer Dispenser", "medical_equipment/general", 1, 1.35, False, 1, "Use", (0.4, 1.35, 0.4)),
    ("scenes/equipment/medical/privacy_screen.tscn", "res://assets/medical_equipment/general/hospital-privacy-screen.glb",
     "Medical Privacy Screen", "medical_equipment/general", 1, 1.8, False, 1, "Inspect", (1.6, 1.8, 0.5)),
    ("scenes/equipment/medical/bedside_cabinet.tscn", "res://assets/medical_equipment/hospital/hospital-bedside-cabinet.glb",
     "Bedside Medical Cabinet", "medical_equipment/hospital", 1, 0.85, False, 4, "Open", (0.6, 0.85, 0.5)),
    ("scenes/equipment/medical/biohazard_bin.tscn", "res://assets/medical_equipment/general/biohazard-waste-bag-bin.glb",
     "Biohazard Waste Bin", "medical_equipment/general", 1, 0.75, False, 1, "Inspect", (0.45, 0.75, 0.45)),
    ("scenes/equipment/dental/dental_xray.tscn", "res://assets/medical_equipment/dental/dental-x-ray-machine.glb",
     "Dental X-Ray Unit", "medical_equipment/dental", 2, 1.4, False, 1, "Inspect", (0.5, 1.4, 1.2)),
    ("scenes/equipment/laboratory/microscope.tscn", "res://assets/medical_equipment/laboratory/microscope.glb",
     "Optical Microscope", "medical_equipment/laboratory", 2, 0.0, False, 1, "Inspect", (0.25, 0.4, 0.25)),
    ("scenes/equipment/laboratory/centrifuge.tscn", "res://assets/medical_equipment/laboratory/centrifuge.glb",
     "Lab Centrifuge", "medical_equipment/laboratory", 2, 0.0, False, 1, "Inspect", (0.45, 0.5, 0.5)),

    # Reception & Waiting Furniture (Part 4.3)
    ("scenes/furniture/reception/reception_desk.tscn", "res://assets/furniture/reception/reception-desk.glb",
     "Reception Desk", "furniture/reception", 1, 1.1, False, 0, "Check In", (2.2, 1.1, 0.8)),
    ("scenes/furniture/reception/reception_desk_v2.tscn", "res://assets/furniture/reception/reception-desk-v2-lod0.glb",
     "Modern Reception Desk (V2)", "furniture/reception", 2, 1.15, False, 0, "Check In", (2.4, 1.15, 0.9)),
    ("scenes/furniture/waiting_area/waiting_room_chairs.tscn", "res://assets/furniture/waiting_area/waiting-room-chairs.glb",
     "Waiting Room Chairs", "furniture/waiting_area", 1, 0.88, False, 6, "Sit", (2.1, 0.88, 0.65)),

    # Pharmacy Furniture
    ("scenes/furniture/pharmacy/dispensing_counter.tscn", "res://assets/furniture/pharmacy/pharmacy-dispensing-counter.glb",
     "Pharmacy Dispensing Counter", "furniture/pharmacy", 1, 0.0, False, 7, "Dispense", (2.4, 1.2, 0.8)),
    ("scenes/furniture/pharmacy/wall_shelving.tscn", "res://assets/furniture/pharmacy/pharmacy-wall-shelving.glb",
     "Pharmacy Wall Shelving", "furniture/pharmacy", 1, 0.0, False, 4, "Inspect Stock", (2.0, 2.1, 0.45)),
    ("scenes/furniture/pharmacy/medicine_drawer_wall.tscn", "res://assets/furniture/pharmacy/medicine-drawer-wall.glb",
     "Medicine Drawer Wall", "furniture/pharmacy", 1, 0.0, False, 4, "Inspect Stock", (2.0, 2.1, 0.5)),
    ("scenes/furniture/pharmacy/medicine_refrigerator.tscn", "res://assets/furniture/pharmacy/medicine-refrigerator.glb",
     "Vaccine & Medicine Refrigerator", "furniture/pharmacy", 1, 0.0, False, 4, "Check Vaccines", (0.65, 1.85, 0.7)),
    ("scenes/furniture/pharmacy/prescription_bins.tscn", "res://assets/furniture/pharmacy/prescription-bag-bins.glb",
     "Prescription Pickup Bins", "furniture/pharmacy", 1, 0.0, False, 7, "Inspect", (1.8, 1.7, 0.45)),

    # Staff Room & Office Furniture
    ("scenes/furniture/staff_room/office_desk.tscn", "res://assets/furniture/staff_room/wooden-office-desk.glb",
     "Staff Office Desk", "furniture/staff_room", 1, 0.78, False, 3, "Use Desk", (1.6, 0.78, 0.8)),
    ("scenes/furniture/staff_room/office_chair.tscn", "res://assets/furniture/staff_room/office-desk-chair.glb",
     "Office Chair", "furniture/staff_room", 1, 1.0, False, 6, "Sit", (0.65, 1.0, 0.65)),
    ("scenes/furniture/staff_room/filing_cabinet.tscn", "res://assets/furniture/staff_room/office-filing-cabinet.glb",
     "Records Filing Cabinet", "furniture/staff_room", 1, 1.35, False, 4, "View Records", (0.6, 1.35, 0.65)),
    ("scenes/furniture/staff_room/wooden_bookshelf.tscn", "res://assets/furniture/staff_room/wooden-bookshelf.glb",
     "Reference Bookshelf", "furniture/staff_room", 1, 1.9, False, 4, "Inspect", (0.9, 1.9, 0.4)),

    # Restroom Fixtures
    ("scenes/furniture/restroom/toilet.tscn", "res://assets/furniture/restroom/toilet.glb",
     "Toilet", "furniture/restroom", 1, 0.0, False, 1, "Inspect", (0.45, 0.82, 0.65)),
    ("scenes/furniture/restroom/pedestal_basin.tscn", "res://assets/furniture/restroom/pedestal-basin.glb",
     "Pedestal Washbasin", "furniture/restroom", 1, 0.0, False, 1, "Wash Hands", (0.6, 0.93, 0.5)),
    ("scenes/furniture/restroom/mirror_cabinet.tscn", "res://assets/furniture/restroom/mirror-cabinet.glb",
     "Mirror Cabinet", "furniture/restroom", 1, 0.0, False, 4, "Inspect", (0.6, 0.7, 0.2)),
    ("scenes/furniture/restroom/bathroom_scale.tscn", "res://assets/furniture/restroom/bathroom-scale.glb",
     "Patient Weight Scale", "furniture/restroom", 1, 0.0, False, 1, "Check Weight", (0.35, 0.1, 0.35)),

    # Staff Characters (Static meshes — Part 4.4)
    ("scenes/characters/staff/dentist.tscn", "res://assets/characters/dentists/dentist-character.glb",
     "Dentist (Static)", "characters/dentists", 1, 1.72, False, 9, "Talk", (0.55, 1.72, 0.45)),
    ("scenes/characters/staff/female_doctor.tscn", "res://assets/characters/doctors/female-doctor-character.glb",
     "Female Doctor (Static)", "characters/doctors", 1, 1.66, False, 9, "Talk", (0.55, 1.66, 0.45)),
    ("scenes/characters/staff/male_doctor.tscn", "res://assets/characters/doctors/male-doctor-character.glb",
     "Male Doctor (Static)", "characters/doctors", 1, 1.75, False, 9, "Talk", (0.55, 1.75, 0.45)),
    ("scenes/characters/staff/female_paramedic.tscn", "res://assets/characters/paramedics/female-paramedic.glb",
     "Female Paramedic (Static)", "characters/paramedics", 4, 1.68, False, 9, "Talk", (0.55, 1.68, 0.45)),
    ("scenes/characters/staff/female_scientist.tscn", "res://assets/characters/scientists/female-scientist-in-lab-coat.glb",
     "Lab Scientist (Static)", "characters/scientists", 2, 1.67, False, 9, "Talk", (0.55, 1.67, 0.45)),
    ("scenes/characters/staff/female_surgeon.tscn", "res://assets/characters/doctors/female-surgeon-in-scrubs.glb",
     "Female Surgeon (Static)", "characters/doctors", 4, 1.67, False, 9, "Talk", (0.55, 1.67, 0.45)),
    ("scenes/characters/staff/male_nurse.tscn", "res://assets/characters/nurses/male-nurse-in-scrubs.glb",
     "Male Nurse (Static)", "characters/nurses", 1, 1.74, False, 9, "Talk", (0.55, 1.74, 0.45)),
    ("scenes/characters/staff/nurse_scrubs.tscn", "res://assets/characters/nurses/nurse-in-scrubs.glb",
     "Nurse in Scrubs (Static)", "characters/nurses", 1, 1.64, False, 9, "Talk", (0.55, 1.64, 0.45)),
    ("scenes/characters/staff/nurse_white_uniform.tscn", "res://assets/characters/nurses/nurse-in-white-uniform.glb",
     "Nurse in White Uniform (Static)", "characters/nurses", 1, 1.64, False, 9, "Talk", (0.55, 1.64, 0.45)),
    ("scenes/characters/staff/pharmacist.tscn", "res://assets/characters/pharmacists/pharmacist-character.glb",
     "Pharmacist (Static)", "characters/pharmacists", 1, 1.66, False, 9, "Talk", (0.55, 1.66, 0.45)),

    # Patient Characters (4 Rigged + 1 Static)
    ("scenes/characters/patients/hospital_patient_gown.tscn", "res://assets/characters/patients/hospital-patient-in-gown.glb",
     "Hospital Patient in Gown (Static)", "characters/patients", 2, 1.68, False, 9, "Check", (0.55, 1.68, 0.45)),
    ("scenes/characters/patients/casual_man.tscn", "res://assets/characters/patients/casual-man.glb",
     "Walk-In Patient (Male, Rigged)", "characters/patients", 1, 1.75, True, 9, "Greet", (0.55, 1.75, 0.45)),
    ("scenes/characters/patients/casual_woman.tscn", "res://assets/characters/patients/casual-woman.glb",
     "Walk-In Patient (Female, Rigged)", "characters/patients", 1, 1.64, True, 9, "Greet", (0.55, 1.64, 0.45)),
    ("scenes/characters/patients/business_man.tscn", "res://assets/characters/patients/business-man.glb",
     "Visitor / Patient (Male, Rigged)", "characters/patients", 1, 1.76, True, 9, "Greet", (0.55, 1.76, 0.45)),
    ("scenes/characters/patients/business_woman.tscn", "res://assets/characters/patients/business-woman.glb",
     "Visitor / Patient (Female, Rigged)", "characters/patients", 1, 1.65, True, 9, "Greet", (0.55, 1.65, 0.45)),

    # Vegetation & Exterior Props (Part 4.5)
    ("scenes/environment/coconut_palm.tscn", "res://assets/environment/trees/coconut-palm-tree.glb",
     "Coconut Palm Tree", "environment/trees", 1, 6.2, False, None, "", None),
    ("scenes/environment/areca_palm.tscn", "res://assets/environment/vegetation/areca-palm-in-white-planter.glb",
     "Areca Palm Planter", "environment/vegetation", 1, 1.65, False, None, "", None),
    ("scenes/environment/potted_monstera.tscn", "res://assets/environment/vegetation/potted-monstera-plant.glb",
     "Potted Monstera Plant", "environment/vegetation", 1, 1.15, False, None, "", None),
    ("scenes/environment/street_light.tscn", "res://assets/environment/street_furniture/modern-led-street-light.glb",
     "Modern LED Street Light", "environment/street_furniture", 1, 5.2, False, None, "", None),
    ("scenes/environment/park_bench.tscn", "res://assets/environment/street_furniture/wooden-park-bench.glb",
     "Wooden Park Bench", "environment/street_furniture", 1, 0.9, False, 6, "Sit", (1.6, 0.9, 0.7)),
    ("scenes/environment/road_segment.tscn", "res://assets/environment/roads/asphalt-road-segment.glb",
     "Asphalt Road Segment", "environment/roads", 1, 0.0, False, None, "", None),
    ("scenes/environment/wheeled_trash_bin.tscn", "res://assets/environment/exterior_props/wheeled-trash-bin.glb",
     "Wheeled Trash Bin", "environment/exterior_props", 1, 1.05, False, 1, "Inspect", (0.6, 1.05, 0.65)),
]


def write_wrapper(entry):
    scene_rel, glb_res, display_name, category, stage, target_h, is_rigged, inter_cat, prompt, col_size = entry
    out_path = PROJECT_ROOT / scene_rel
    out_path.parent.mkdir(parents=True, exist_ok=True)
    node_name = out_path.stem.title().replace("_", "")

    lines = [
        '[gd_scene format=3]',
        '',
        '[ext_resource type="Script" path="res://scripts/utilities/asset_wrapper.gd" id="1_wrap"]',
        f'[ext_resource type="PackedScene" path="{glb_res}" id="2_glb"]',
    ]
    if inter_cat is not None:
        lines.append('[ext_resource type="Script" path="res://scripts/interaction/interactable.gd" id="3_inter"]')
        lines.append('')
        lines.append('[sub_resource type="BoxShape3D" id="BoxShape3D_col"]')
        lines.append(f'size = Vector3({col_size[0]}, {col_size[1]}, {col_size[2]})')

    lines.extend([
        '',
        f'[node name="{node_name}" type="Node3D"]',
        'script = ExtResource("1_wrap")',
        f'asset_id = "{out_path.stem}"',
        f'display_name = "{display_name}"',
        f'asset_category = "{category}"',
        f'facility_stage = {stage}',
        f'is_rigged_character = {"true" if is_rigged else "false"}',
        f'target_height_m = {target_h}',
        'align_bottom_to_floor = true',
        f'auto_play_idle = {"true" if is_rigged else "false"}',
        '',
        '[node name="Model" parent="." instance=ExtResource("2_glb")]',
    ])

    if inter_cat is not None:
        cy = round(col_size[1] * 0.5, 3)
        lines.extend([
            '',
            '[node name="Interactable" type="StaticBody3D" parent="."]',
            'script = ExtResource("3_inter")',
            f'display_name = "{display_name}"',
            f'action_prompt = "{prompt}"',
            f'category = {inter_cat}',
            f'facility_stage_required = {stage}',
            f'interaction_description = "{display_name} — Stage {stage} asset ({category})."',
            '',
            '[node name="CollisionShape3D" type="CollisionShape3D" parent="Interactable"]',
            f'transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, {cy}, 0)',
            'shape = SubResource("BoxShape3D_col")',
        ])

    out_path.write_text("\n".join(lines) + "\n", encoding="utf-8")


def main():
    for entry in SCENES:
        write_wrapper(entry)
    print(f"Generated {len(SCENES)} wrapper .tscn scenes.")


if __name__ == "__main__":
    main()
