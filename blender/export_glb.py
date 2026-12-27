"""
Salt Vertical Slice — One-Click Blender -> Godot 4 (.glb) Exporter
------------------------------------------------------------------
HOW TO USE IN BLENDER:
1. Put your finished mesh(es) and Armature inside the `EXPORT_ASSET` collection
   (or select the objects you want to export).
2. Open this file in Blender's Scripting tab.
3. Set `EXPORT_NAME` below to one of:
   - "hero"
   - "hollow_soldier"
   - "cultist_archer"
   - "sunken_warden"
   - "sanctuary"
4. Click Play ("Run Script").

It validates common transform pitfalls and writes directly to:
    <project_root>/assets/models/<EXPORT_NAME>.glb
"""

import os
import bpy

# Change this to match the Godot ModelRig filename you are replacing:
EXPORT_NAME = "hero"

# If True, exports everything in the `EXPORT_ASSET` collection automatically.
# If False, exports only your currently selected objects.
USE_EXPORT_COLLECTION = True


def resolve_output_path(export_name: str) -> str:
    # Try locating project root relative to this script or saved .blend file
    base_dir = ""
    if bpy.data.filepath:
        blend_dir = os.path.dirname(bpy.data.filepath)
        if os.path.basename(blend_dir) == "blender":
            base_dir = os.path.dirname(blend_dir)
        else:
            base_dir = blend_dir
    if not base_dir:
        base_dir = os.path.expanduser("~")

    models_dir = os.path.join(base_dir, "assets", "models")
    os.makedirs(models_dir, exist_ok=True)
    return os.path.join(models_dir, f"{export_name}.glb")


def validate_objects(objs):
    warnings = []
    for obj in objs:
        if obj.type in {"MESH", "ARMATURE"}:
            sx, sy, sz = obj.scale
            if abs(sx - 1.0) > 0.01 or abs(sy - 1.0) > 0.01 or abs(sz - 1.0) > 0.01:
                warnings.append(
                    f"  - '{obj.name}' has unapplied scale ({sx:.2f}, {sy:.2f}, {sz:.2f}). "
                    "Press Ctrl+A -> Scale before exporting!"
                )
            if abs(obj.location.z) > 0.05 and obj.parent is None:
                warnings.append(
                    f"  - '{obj.name}' root Z location is {obj.location.z:.2f}m (expected 0.0m at feet)."
                )
    return warnings


def export_glb():
    if bpy.ops.object.mode_set.poll():
        bpy.ops.object.mode_set(mode="OBJECT")

    if USE_EXPORT_COLLECTION and "EXPORT_ASSET" in bpy.data.collections:
        bpy.ops.object.select_all(action="DESELECT")
        export_col = bpy.data.collections["EXPORT_ASSET"]
        objs = list(export_col.all_objects)
        for obj in objs:
            obj.select_set(True)
    else:
        objs = list(bpy.context.selected_objects)

    if not objs:
        print("[Salt Export] ERROR: No objects found in EXPORT_ASSET collection or selection!")
        return

    warnings = validate_objects(objs)
    if warnings:
        print("[Salt Export] WARNINGS found (exporting anyway, check these if sizing looks off):")
        for w in warnings:
            print(w)

    out_path = resolve_output_path(EXPORT_NAME)

    bpy.ops.export_scene.gltf(
        filepath=out_path,
        export_format="GLB",
        use_selection=True,
        export_yup=True,
        export_apply=True,
        export_materials="EXPORT",
        export_animations=True,
        export_nla_strips=True,
        export_optimize_animation_size=False,
    )

    print(f"[Salt Export] SUCCESS! Exported {len(objs)} object(s) to:\n  {out_path}")
    print("[Salt Export] Switch back to Godot 4 — your model will hot-reload automatically!")


if __name__ == "__main__":
    export_glb()
