"""Shared Blender 4.0 low-poly dark-gothic modeling, rigging, animation, and glTF export helpers."""

import math
import os
import bpy
import bmesh
from mathutils import Matrix, Vector


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.unit_settings.system = "METRIC"
    scene.unit_settings.scale_length = 1.0
    scene.render.fps = 30
    return scene


def make_mat(name: str, rgba, metallic: float = 0.0, roughness: float = 0.85, emission=None, emission_strength: float = 2.4):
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
                bsdf.inputs["Emission Strength"].default_value = emission_strength
    return mat


def create_box(name: str, size, loc, rot_deg=(0.0, 0.0, 0.0), mat=None, bevel: float = 0.0, taper_top: float = 1.0):
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    sx, sy, sz = size
    for v in bm.verts:
        v.co.x *= sx
        v.co.y *= sy
        v.co.z *= sz
        if taper_top != 1.0 and v.co.z > 0.0:
            v.co.x *= taper_top
            v.co.y *= taper_top
    if bevel > 0.0:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel, segments=1, affect="EDGES", clamp_overlap=True)
    bm.to_mesh(mesh)
    bm.free()

    obj = bpy.data.objects.new(name, mesh)
    obj.location = Vector(loc)
    obj.rotation_euler = tuple(math.radians(a) for a in rot_deg)
    bpy.context.scene.collection.objects.link(obj)
    if mat is not None:
        obj.data.materials.append(mat)
    return obj


def create_cylinder(name: str, r_bottom: float, r_top: float, height: float, loc, rot_deg=(0.0, 0.0, 0.0), segments: int = 8, mat=None):
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    bmesh.ops.create_cone(
        bm,
        cap_ends=True,
        cap_tris=False,
        segments=segments,
        radius1=r_bottom,
        radius2=r_top,
        depth=height,
    )
    bm.to_mesh(mesh)
    bm.free()

    obj = bpy.data.objects.new(name, mesh)
    obj.location = Vector(loc)
    obj.rotation_euler = tuple(math.radians(a) for a in rot_deg)
    bpy.context.scene.collection.objects.link(obj)
    if mat is not None:
        obj.data.materials.append(mat)
    return obj


def create_icosphere(name: str, radius: float, loc, scale=(1.0, 1.0, 1.0), subdivisions: int = 2, mat=None):
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=subdivisions, radius=radius)
    for v in bm.verts:
        v.co.x *= scale[0]
        v.co.y *= scale[1]
        v.co.z *= scale[2]
    bm.to_mesh(mesh)
    bm.free()

    obj = bpy.data.objects.new(name, mesh)
    obj.location = Vector(loc)
    bpy.context.scene.collection.objects.link(obj)
    if mat is not None:
        obj.data.materials.append(mat)
    return obj


def apply_transforms(objs):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)


def assign_vertex_group(obj, bone_name: str):
    vg = obj.vertex_groups.get(bone_name) or obj.vertex_groups.new(name=bone_name)
    vg.add([v.index for v in obj.data.vertices], 1.0, "REPLACE")


def join_objects(objs, final_name: str):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    joined = bpy.context.active_object
    joined.name = final_name
    # Keep flat-shaded faceted low-poly gothic aesthetic cleanly
    for poly in joined.data.polygons:
        poly.use_smooth = False
    return joined


def create_armature(name: str, bone_defs):
    """bone_defs: list of (bone_name, parent_name_or_None, head_tuple, tail_tuple)"""
    arm_data = bpy.data.armatures.new(name)
    arm_obj = bpy.data.objects.new(name, arm_data)
    bpy.context.scene.collection.objects.link(arm_obj)
    bpy.context.view_layer.objects.active = arm_obj
    arm_obj.select_set(True)

    bpy.ops.object.mode_set(mode="EDIT")
    ebones = {}
    for bname, parent_name, head, tail in bone_defs:
        eb = arm_data.edit_bones.new(bname)
        eb.head = Vector(head)
        eb.tail = Vector(tail)
        # Align local Z to World +X for vertical bones, or World +Z for horizontal bones,
        # guaranteeing local X rotation always pitches cleanly in the 2.5D XZ side-scrolling plane!
        direction = (eb.tail - eb.head).normalized()
        if abs(direction.x) > 0.75:
            eb.align_roll(Vector((0.0, 0.0, 1.0)))
        else:
            eb.align_roll(Vector((1.0, 0.0, 0.0)))
        if parent_name and parent_name in ebones:
            eb.parent = ebones[parent_name]
        ebones[bname] = eb

    bpy.ops.object.mode_set(mode="OBJECT")
    for pb in arm_obj.pose.bones:
        pb.rotation_mode = "XYZ"
    return arm_obj


def bind_mesh_to_armature(mesh_obj, arm_obj):
    mesh_obj.parent = arm_obj
    mod = mesh_obj.modifiers.new(name="Armature", type="ARMATURE")
    mod.object = arm_obj


def add_action_nla(arm_obj, action_name: str, keyframes: dict, end_frame: int):
    """
    keyframes: {frame_int: {bone_name: {"rot": (rx, ry, rz_deg), "loc": (lx, ly, lz)}}}
    Creates an Action, keys all specified pose bones, and pushes it to an NLA strip for glTF export.
    """
    if arm_obj.animation_data is None:
        arm_obj.animation_data_create()

    action = bpy.data.actions.new(name=action_name)
    arm_obj.animation_data.action = action

    # Reset all pose bones to rest pose first
    for pb in arm_obj.pose.bones:
        pb.rotation_mode = "XYZ"
        pb.location = Vector((0.0, 0.0, 0.0))
        pb.rotation_euler = (0.0, 0.0, 0.0)

    # Collect every bone touched in this action so all frames stay clean
    touched_bones = set()
    for bone_map in keyframes.values():
        touched_bones.update(bone_map.keys())

    for frame in sorted(keyframes.keys()):
        bone_map = keyframes[frame]
        for bname in touched_bones:
            pb = arm_obj.pose.bones.get(bname)
            if pb is None:
                continue
            spec = bone_map.get(bname, {})
            rot = spec.get("rot", (0.0, 0.0, 0.0))
            loc = spec.get("loc", (0.0, 0.0, 0.0))
            pb.rotation_euler = tuple(math.radians(a) for a in rot)
            pb.location = Vector(loc)
            pb.keyframe_insert(data_path="rotation_euler", frame=frame)
            pb.keyframe_insert(data_path="location", frame=frame)

    # Push to muted NLA track (so .blend stays tidy) and mark fake user so every Action exports cleanly in isolation
    action.use_fake_user = True
    action.frame_range = (1, end_frame)
    track = arm_obj.animation_data.nla_tracks.new()
    track.name = action_name
    strip = track.strips.new(action_name, 1, action)
    strip.action_frame_start = 1
    strip.action_frame_end = end_frame
    strip.extrapolation = "NOTHING"
    track.mute = True
    arm_obj.animation_data.action = None

    # Reset pose to rest after pushing
    for pb in arm_obj.pose.bones:
        pb.location = Vector((0.0, 0.0, 0.0))
        pb.rotation_euler = (0.0, 0.0, 0.0)


def save_and_export(blend_path: str, glb_path: str, export_objs):
    os.makedirs(os.path.dirname(blend_path), exist_ok=True)
    os.makedirs(os.path.dirname(glb_path), exist_ok=True)

    bpy.ops.wm.save_as_mainfile(filepath=blend_path)

    bpy.ops.object.select_all(action="DESELECT")
    for o in export_objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = export_objs[0]

    bpy.ops.export_scene.gltf(
        filepath=glb_path,
        export_format="GLB",
        use_selection=True,
        export_yup=True,
        export_apply=False,  # Preserve Armature modifier & skinning!
        export_materials="EXPORT",
        export_animations=True,
        export_animation_mode="ACTIONS",
        export_optimize_animation_size=False,
    )
    print(f"[GothicGen] Saved {blend_path} and exported {glb_path}")
