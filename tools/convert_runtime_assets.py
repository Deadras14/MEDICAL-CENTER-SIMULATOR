import bpy
from pathlib import Path

ROOT = Path("/Users/emerson/medical-center-simulator")

# 1. Convert KHR_mesh_quantization / EXT_meshopt_compression GLBs to standard Godot-compatible glTF 2.0 GLBs
GLB_JOBS = [
    (
        ROOT / "assets/_source_imports/original_glb/model.glb",
        ROOT / "assets/buildings/rural_health_unit/consultation_room_source.glb",
    ),
    (
        ROOT / "assets/_source_imports/original_glb/model (1).glb",
        ROOT / "assets/buildings/community_hospital/six_bed_ward_source.glb",
    ),
    (
        ROOT / "assets/_source_imports/original_glb/reception-desk-v2-lod0.glb",
        ROOT / "assets/furniture/reception/reception-desk-v2-lod0.glb",
    ),
]

for src, dst in GLB_JOBS:
    if not src.exists():
        print("Missing source GLB:", src)
        continue
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(src))
    bpy.ops.export_scene.gltf(
        filepath=str(dst),
        export_format="GLB",
        export_materials="EXPORT",
        export_texcoords=True,
        export_normals=True,
        export_draco_mesh_compression_enable=False,
    )
    print("Converted GLB ->", dst)

# 2. Convert Poly Haven DWAA EXR normal/roughness maps to clean mobile-optimized PNGs
EXR_JOBS = [
    ("white_stucco_4k/textures/white_stucco_nor_gl_4k.exr", "walls/white_stucco/white_stucco_nor_gl_4k.png", 2048),
    ("white_stucco_4k/textures/white_stucco_rough_4k.exr", "walls/white_stucco/white_stucco_rough_4k.png", 2048),
    ("concrete_floor_worn_001_4k/textures/concrete_floor_worn_001_nor_gl_4k.exr", "floors/worn_concrete/concrete_floor_worn_001_nor_gl_4k.png", 1024),
    ("concrete_floor_worn_001_4k/textures/concrete_floor_worn_001_rough_4k.exr", "floors/worn_concrete/concrete_floor_worn_001_rough_4k.png", 1024),
    ("oak_wood_planks_4k/textures/oak_wood_planks_nor_gl_4k.exr", "wood/oak_wood_planks/oak_wood_planks_nor_gl_4k.png", 1024),
    ("oak_wood_planks_4k/textures/oak_wood_planks_rough_4k.exr", "wood/oak_wood_planks/oak_wood_planks_rough_4k.png", 1024),
    ("blue_metal_plate_4k/textures/blue_metal_plate_nor_gl_4k.exr", "metal/blue_metal_plate/blue_metal_plate_nor_gl_4k.png", 1024),
    ("blue_metal_plate_4k/textures/blue_metal_plate_rough_4k.exr", "metal/blue_metal_plate/blue_metal_plate_rough_4k.png", 1024),
]

for rel_src, rel_dst, size in EXR_JOBS:
    src = ROOT / "assets/_source_imports/material_sources" / rel_src
    dst = ROOT / "assets/materials" / rel_dst
    if not src.exists():
        print("Missing EXR:", src)
        continue
    img = bpy.data.images.load(str(src))
    img.colorspace_settings.name = "Non-Color"
    img.scale(size, size)
    img.file_format = "PNG"
    img.filepath_raw = str(dst)
    img.save()
    bpy.data.images.remove(img)
    print(f"Converted EXR -> PNG ({size}px):", dst)
