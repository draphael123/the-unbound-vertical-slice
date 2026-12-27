"""
Salt Vertical Slice — Blender 2.5D Character & Prop Setup Script
----------------------------------------------------------------
HOW TO USE IN BLENDER (3.6 / 4.x):
1. Open a new Blender file (General).
2. Switch to the "Scripting" tab at the top.
3. Click "Open" and select this file: blender/setup_character_scene.py
4. Change CHARACTER_PRESET below to "hero", "soldier", "archer", "boss", or "sanctuary".
5. Click the Play icon ("Run Script").

WHAT THIS DOES:
- Sets Metric scale (1 Blender meter = 1 Godot meter) and 30 FPS.
- Creates a non-exported `REFERENCE_GUIDES` collection with:
  * Exact height cage so your model matches the Godot collider.
  * Ground arrow pointing along +X (the direction characters face in Godot!).
  * A 2.5D Side-Scroller Preview Camera (press Numpad 0 to see exact in-game framing!).
  * Moody dark-gothic lighting (cool moonlight + warm torchlight).
- Creates starter stylized dark-gothic materials ready to assign to your meshes.
"""

import math
import bpy
from mathutils import Vector

# Choose preset: "hero", "soldier", "archer", "boss", or "sanctuary"
CHARACTER_PRESET = "hero"

PRESETS = {
    "hero": {"height": 1.80, "width": 0.72, "depth": 0.72},
    "soldier": {"height": 1.75, "width": 0.72, "depth": 0.72},
    "archer": {"height": 1.75, "width": 0.70, "depth": 0.70},
    "boss": {"height": 3.15, "width": 1.45, "depth": 1.45},
    "sanctuary": {"height": 2.40, "width": 1.80, "depth": 1.20},
}


def get_or_create_collection(name: str, parent=None):
    if name in bpy.data.collections:
        return bpy.data.collections[name]
    col = bpy.data.collections.new(name)
    if parent is None:
        bpy.context.scene.collection.children.link(col)
    else:
        parent.children.link(col)
    return col


def link_exclusively(obj, collection):
    for col in list(obj.users_collection):
        col.objects.unlink(obj)
    collection.objects.link(obj)


def create_material(name: str, rgba, metallic: float = 0.0, roughness: float = 0.85, emission=None):
    mat = bpy.data.materials.get(name) or bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = rgba
        bsdf.inputs["Metallic"].default_value = metallic
        bsdf.inputs["Roughness"].default_value = roughness
        if emission is not None and "Emission Color" in bsdf.inputs:
            bsdf.inputs["Emission Color"].default_value = emission
            if "Emission Strength" in bsdf.inputs:
                bsdf.inputs["Emission Strength"].default_value = 2.5
    return mat


def setup_scene():
    scene = bpy.context.scene
    scene.unit_settings.system = "METRIC"
    scene.unit_settings.scale_length = 1.0
    scene.render.fps = 30

    # Clean old reference guides if re-running script
    guides_col = get_or_create_collection("REFERENCE_GUIDES")
    for obj in list(guides_col.objects):
        bpy.data.objects.remove(obj, do_unlink=True)

    # Create export target collection for your actual model + armature
    get_or_create_collection("EXPORT_ASSET")

    spec = PRESETS.get(CHARACTER_PRESET, PRESETS["hero"])
    h = spec["height"]
    w = spec["width"]
    d = spec["depth"]

    # 1. Scale Reference Cage (feet at Z = 0, top at Z = height)
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0.0, 0.0, h * 0.5))
    cage = bpy.context.active_object
    cage.name = f"REF_ScaleCage_{CHARACTER_PRESET}_{h:.2f}m"
    cage.scale = (w, d, h)
    cage.display_type = "WIRE"
    cage.hide_render = True
    cage.hide_select = True
    link_exclusively(cage, guides_col)

    # 2. Facing Direction Arrow pointing toward +X (Right in Godot 2.5D!)
    bpy.ops.mesh.primitive_cone_add(
        vertices=4, radius1=0.22, depth=0.6, location=(w * 0.5 + 0.45, 0.0, 0.05)
    )
    arrow = bpy.context.active_object
    arrow.name = "REF_FaceRight_PlusX"
    arrow.rotation_euler = (0.0, math.radians(90.0), 0.0)
    arrow.display_type = "WIRE"
    arrow.hide_render = True
    arrow.hide_select = True
    link_exclusively(arrow, guides_col)

    # 3. 2.5D Side-Scroller Preview Camera (matches Godot Camera25D FOV 48 deg)
    cam_data = bpy.data.cameras.new("REF_Camera25D")
    cam_data.lens_unit = "FOV"
    cam_data.angle = math.radians(48.0)
    cam_obj = bpy.data.objects.new("REF_Camera25D", cam_data)
    cam_obj.location = Vector((0.0, -9.5 if h < 2.5 else -13.0, h * 0.55))
    cam_obj.rotation_euler = (math.radians(90.0), 0.0, 0.0)
    link_exclusively(cam_obj, guides_col)
    scene.camera = cam_obj

    # 4. Moody Dark-Gothic Lighting (Cool Moon Rim + Warm Torch Fill)
    torch_data = bpy.data.lights.new(name="REF_TorchLight", type="POINT")
    torch_data.energy = 260.0
    torch_data.color = (1.0, 0.66, 0.32)
    torch_obj = bpy.data.objects.new("REF_TorchLight", torch_data)
    torch_obj.location = (2.4, -2.5, 2.6)
    link_exclusively(torch_obj, guides_col)

    moon_data = bpy.data.lights.new(name="REF_MoonRim", type="SUN")
    moon_data.energy = 1.6
    moon_data.color = (0.62, 0.76, 1.0)
    moon_obj = bpy.data.objects.new("REF_MoonRim", moon_data)
    moon_obj.rotation_euler = (math.radians(52.0), math.radians(-20.0), math.radians(150.0))
    link_exclusively(moon_obj, guides_col)

    # Dark world background
    if scene.world and scene.world.use_nodes:
        bg = scene.world.node_tree.nodes.get("Background")
        if bg:
            bg.inputs[0].default_value = (0.04, 0.045, 0.065, 1.0)
            bg.inputs[1].default_value = 0.45

    # 5. Starter Stylized Dark-Gothic Palette Materials
    # (Using these names lets the Godot Character Creator recolor your Blender Hero automatically!)
    create_material("Mat_DarkArmor", (0.18, 0.20, 0.25, 1.0), metallic=0.6, roughness=0.45)
    create_material("Mat_CrimsonCloak", (0.34, 0.09, 0.11, 1.0), metallic=0.0, roughness=0.92)
    create_material("Mat_Skin", (0.76, 0.61, 0.50, 1.0), metallic=0.0, roughness=0.78)
    create_material("Mat_Hair", (0.11, 0.11, 0.13, 1.0), metallic=0.05, roughness=0.85)
    create_material("Mat_TarnishedSteel", (0.62, 0.65, 0.70, 1.0), metallic=0.85, roughness=0.30)
    create_material("Mat_WeatheredLeather", (0.20, 0.14, 0.10, 1.0), metallic=0.0, roughness=0.85)
    create_material("Mat_GothicStone", (0.20, 0.21, 0.24, 1.0), metallic=0.0, roughness=0.94)
    create_material(
        "Mat_TorchEmber",
        (1.0, 0.72, 0.30, 1.0),
        metallic=0.0,
        roughness=0.2,
        emission=(1.0, 0.56, 0.16, 1.0),
    )

    print(f"[Salt Setup] Ready for '{CHARACTER_PRESET}' (Height: {h:.2f}m).")
    print("[Salt Setup] Model inside the EXPORT_ASSET collection, standing on Z=0, facing +X (Right).")
    print("[Salt Setup] Press Numpad 1 (Front View) or Numpad 0 (Camera) to preview exact Godot 2.5D look!")


if __name__ == "__main__":
    setup_scene()
