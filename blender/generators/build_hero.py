"""Generates the rigged, animated Unbound Garrison Knight (hero.blend + assets/models/hero.glb).
Height: 1.80m, feet at Z=0, facing +X (Right in Godot 2.5D).
Uses exact Character Creator material names (Mat_DarkArmor, Mat_CrimsonCloak, Mat_Skin, Mat_Hair, Mat_EyeVisor)
so color swatches in the Godot Character Creator recolor this Blender model live!
"""

import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import gothic_lib as gl

PROJECT_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))


def build_hero():
    gl.clear_scene()

    # Exact material names recognized by ModelRig._tint_blender_hero_materials()
    armor_mat = gl.make_mat("Mat_DarkArmor", (0.24, 0.27, 0.34, 1.0), metallic=0.65, roughness=0.40)
    cloak_mat = gl.make_mat("Mat_CrimsonCloak", (0.38, 0.11, 0.13, 1.0), metallic=0.0, roughness=0.92)
    skin_mat = gl.make_mat("Mat_Skin", (0.64, 0.66, 0.69, 1.0), metallic=0.0, roughness=0.78)
    hair_mat = gl.make_mat("Mat_Hair", (0.12, 0.12, 0.14, 1.0), metallic=0.05, roughness=0.84)
    steel_mat = gl.make_mat("Mat_TarnishedSteel", (0.76, 0.79, 0.85, 1.0), metallic=0.88, roughness=0.24)
    leather_mat = gl.make_mat("Mat_WeatheredLeather", (0.20, 0.14, 0.10, 1.0), metallic=0.0, roughness=0.86)
    visor_mat = gl.make_mat(
        "Mat_EyeVisor",
        (0.95, 0.78, 0.40, 1.0),
        metallic=0.0,
        roughness=0.2,
        emission=(0.95, 0.78, 0.40, 1.0),
        emission_strength=2.6,
    )

    # 13-bone clean humanoid rig (facing +X, right side = -Y camera-facing, left side = +Y far-side)
    bone_defs = [
        ("Root", None, (0.0, 0.0, 0.0), (0.0, 0.0, 0.28)),
        ("Pelvis", "Root", (0.0, 0.0, 0.88), (0.0, 0.0, 1.04)),
        ("Spine", "Pelvis", (0.0, 0.0, 1.04), (0.0, 0.0, 1.44)),
        ("Head", "Spine", (0.0, 0.0, 1.44), (0.0, 0.0, 1.78)),
        ("Cloak", "Spine", (-0.18, 0.0, 1.38), (-0.28, 0.0, 0.42)),
        ("Arm_R", "Spine", (0.0, -0.30, 1.38), (0.04, -0.32, 1.02)),
        ("Forearm_R", "Arm_R", (0.04, -0.32, 1.02), (0.34, -0.32, 1.00)),
        ("Arm_L", "Spine", (0.0, 0.30, 1.38), (0.08, 0.32, 1.04)),
        ("Forearm_L", "Arm_L", (0.08, 0.32, 1.04), (0.34, 0.28, 1.06)),
        ("Thigh_R", "Pelvis", (0.0, -0.14, 0.88), (0.0, -0.14, 0.46)),
        ("Shin_R", "Thigh_R", (0.0, -0.14, 0.46), (0.0, -0.14, 0.04)),
        ("Thigh_L", "Pelvis", (0.0, 0.14, 0.88), (0.0, 0.14, 0.46)),
        ("Shin_L", "Thigh_L", (0.0, 0.14, 0.46), (0.0, 0.14, 0.04)),
    ]
    arm_obj = gl.create_armature("HeroArmature", bone_defs)

    parts = []

    def add_piece(bone_name: str, obj):
        gl.apply_transforms([obj])
        gl.assign_vertex_group(obj, bone_name)
        parts.append(obj)

    # Pelvis & war-belt / tassets
    add_piece("Pelvis", gl.create_box("WaistArmor", (0.32, 0.42, 0.22), (0.0, 0.0, 0.92), mat=leather_mat, bevel=0.02))
    add_piece("Pelvis", gl.create_box("FrontTabard", (0.06, 0.24, 0.42), (0.17, 0.0, 0.72), rot_deg=(0, -6, 0), mat=cloak_mat))
    add_piece("Pelvis", gl.create_box("TassetR", (0.24, 0.08, 0.28), (0.0, -0.23, 0.78), rot_deg=(10, 0, 0), mat=armor_mat, bevel=0.015))
    add_piece("Pelvis", gl.create_box("TassetL", (0.24, 0.08, 0.28), (0.0, 0.23, 0.78), rot_deg=(-10, 0, 0), mat=armor_mat, bevel=0.015))

    # Torso breastplate & gorget
    add_piece("Spine", gl.create_box("Cuirass", (0.36, 0.48, 0.46), (0.01, 0.0, 1.24), mat=armor_mat, bevel=0.035, taper_top=1.12))
    add_piece("Spine", gl.create_box("ChestTrim", (0.10, 0.36, 0.14), (0.17, 0.0, 1.32), mat=steel_mat, bevel=0.015))
    add_piece("Spine", gl.create_cylinder("Neck", 0.10, 0.09, 0.14, (0.0, 0.0, 1.47), segments=8, mat=skin_mat))

    # Tattered garrison cloak
    add_piece("Cloak", gl.create_box("CloakUpper", (0.14, 0.50, 0.48), (-0.21, 0.0, 1.18), rot_deg=(0, 10, 0), mat=cloak_mat, bevel=0.015))
    add_piece("Cloak", gl.create_box("CloakLower", (0.10, 0.56, 0.54), (-0.29, 0.0, 0.72), rot_deg=(0, 14, 0), mat=cloak_mat, taper_top=0.86))

    # Gothic Sallet / Greathelm + glowing visor + battle crest plume
    add_piece("Head", gl.create_box("HelmBase", (0.34, 0.30, 0.34), (0.02, 0.0, 1.61), mat=armor_mat, bevel=0.04, taper_top=0.88))
    add_piece("Head", gl.create_box("HelmBrow", (0.14, 0.32, 0.09), (0.16, 0.0, 1.67), rot_deg=(0, 14, 0), mat=steel_mat, bevel=0.015))
    add_piece("Head", gl.create_box("VisorGlow", (0.08, 0.22, 0.055), (0.18, 0.0, 1.61), mat=visor_mat))
    add_piece("Head", gl.create_box("HelmPlume", (0.38, 0.08, 0.18), (-0.06, 0.0, 1.82), rot_deg=(0, -18, 0), mat=hair_mat, bevel=0.015, taper_top=0.65))

    # Right Arm (Camera-side sword arm) + Gothic Broadsword
    add_piece("Arm_R", gl.create_box("PauldronR", (0.28, 0.24, 0.24), (0.0, -0.33, 1.38), rot_deg=(-12, 0, 0), mat=armor_mat, bevel=0.03))
    add_piece("Arm_R", gl.create_cylinder("UpperArmR", 0.09, 0.10, 0.36, (0.02, -0.31, 1.18), segments=8, mat=leather_mat))
    add_piece("Forearm_R", gl.create_box("GauntletR", (0.32, 0.15, 0.15), (0.20, -0.32, 1.01), mat=armor_mat, bevel=0.02))
    # Sword mounted in right gauntlet extending toward +X
    add_piece("Forearm_R", gl.create_cylinder("SwordGrip", 0.035, 0.035, 0.24, (0.32, -0.32, 0.99), rot_deg=(0, 90, 0), segments=6, mat=leather_mat))
    add_piece("Forearm_R", gl.create_icosphere("SwordPommel", 0.055, (0.19, -0.32, 0.99), subdivisions=1, mat=steel_mat))
    add_piece("Forearm_R", gl.create_box("SwordGuard", (0.07, 0.09, 0.34), (0.44, -0.32, 0.99), mat=armor_mat, bevel=0.01))
    add_piece("Forearm_R", gl.create_box("SwordBlade", (0.98, 0.045, 0.11), (0.95, -0.32, 0.99), mat=steel_mat, bevel=0.01))
    add_piece("Forearm_R", gl.create_cylinder("SwordTip", 0.058, 0.005, 0.22, (1.53, -0.32, 0.99), rot_deg=(0, 90, 0), segments=4, mat=steel_mat))

    # Left Arm (Far-side shield arm) + Beveled Kite Shield
    add_piece("Arm_L", gl.create_box("PauldronL", (0.28, 0.24, 0.24), (0.0, 0.33, 1.38), rot_deg=(12, 0, 0), mat=armor_mat, bevel=0.03))
    add_piece("Arm_L", gl.create_cylinder("UpperArmL", 0.09, 0.10, 0.36, (0.04, 0.31, 1.18), segments=8, mat=leather_mat))
    add_piece("Forearm_L", gl.create_box("GauntletL", (0.30, 0.15, 0.15), (0.21, 0.30, 1.05), mat=armor_mat, bevel=0.02))
    add_piece("Forearm_L", gl.create_box("KiteShield", (0.10, 0.44, 0.74), (0.39, 0.26, 1.02), mat=armor_mat, bevel=0.025, taper_top=1.18))
    add_piece("Forearm_L", gl.create_box("ShieldEmblem", (0.04, 0.22, 0.38), (0.45, 0.26, 1.05), mat=cloak_mat))
    add_piece("Forearm_L", gl.create_icosphere("ShieldBoss", 0.08, (0.46, 0.26, 1.06), scale=(0.6, 1.0, 1.0), subdivisions=1, mat=steel_mat))

    # Legs (Thighs + Armored Greaves + Sabatons standing cleanly on Z=0)
    add_piece("Thigh_R", gl.create_cylinder("ThighMeshR", 0.10, 0.12, 0.42, (0.0, -0.14, 0.66), segments=8, mat=leather_mat))
    add_piece("Shin_R", gl.create_box("GreaveR", (0.18, 0.17, 0.40), (0.0, -0.14, 0.26), mat=armor_mat, bevel=0.02, taper_top=1.12))
    add_piece("Shin_R", gl.create_box("BootR", (0.30, 0.17, 0.11), (0.06, -0.14, 0.055), mat=armor_mat, bevel=0.02))

    add_piece("Thigh_L", gl.create_cylinder("ThighMeshL", 0.10, 0.12, 0.42, (0.0, 0.14, 0.66), segments=8, mat=leather_mat))
    add_piece("Shin_L", gl.create_box("GreaveL", (0.18, 0.17, 0.40), (0.0, 0.14, 0.26), mat=armor_mat, bevel=0.02, taper_top=1.12))
    add_piece("Shin_L", gl.create_box("BootL", (0.30, 0.17, 0.11), (0.06, 0.14, 0.055), mat=armor_mat, bevel=0.02))

    hero_mesh = gl.join_objects(parts, "HeroKnight")
    gl.bind_mesh_to_armature(hero_mesh, arm_obj)

    # --- 14 Combat & Movement NLA Animations (30 FPS) ---
    # Local X rotation pitches in the 2.5D XZ plane:
    #   Upward bones (Pelvis/Spine/Head): +X tilts forward (+X)
    #   Downward bones (Arms/Legs/Cloak): -X swings forward (+X), +X swings backward (-X)
    #   Forward bones (Forearms): +X pitches down, -X pitches up!

    # 1. Idle (looping breathing combat stance)
    gl.add_action_nla(arm_obj, "Idle", {
        1: {
            "Pelvis": {"loc": (0.0, 0.0, 0.0)},
            "Spine": {"rot": (4, 0, 0)},
            "Arm_R": {"rot": (-12, 0, 0)},
            "Forearm_R": {"rot": (18, 0, 0)},
            "Arm_L": {"rot": (-18, 0, 0)},
            "Cloak": {"rot": (6, 0, 0)},
        },
        20: {
            "Pelvis": {"loc": (0.0, -0.025, 0.0)},
            "Spine": {"rot": (7, 0, 0)},
            "Arm_R": {"rot": (-8, 0, 0)},
            "Forearm_R": {"rot": (22, 0, 0)},
            "Arm_L": {"rot": (-22, 0, 0)},
            "Cloak": {"rot": (12, 0, 0)},
        },
        40: {
            "Pelvis": {"loc": (0.0, 0.0, 0.0)},
            "Spine": {"rot": (4, 0, 0)},
            "Arm_R": {"rot": (-12, 0, 0)},
            "Forearm_R": {"rot": (18, 0, 0)},
            "Arm_L": {"rot": (-18, 0, 0)},
            "Cloak": {"rot": (6, 0, 0)},
        },
    }, 40)

    # 2. Run (looping brisk stride)
    gl.add_action_nla(arm_obj, "Run", {
        1: {
            "Pelvis": {"loc": (0.0, 0.04, 0.0)},
            "Spine": {"rot": (14, 0, 0)},
            "Thigh_R": {"rot": (-42, 0, 0)}, "Shin_R": {"rot": (22, 0, 0)},
            "Thigh_L": {"rot": (36, 0, 0)}, "Shin_L": {"rot": (40, 0, 0)},
            "Arm_R": {"rot": (28, 0, 0)}, "Forearm_R": {"rot": (20, 0, 0)},
            "Arm_L": {"rot": (-32, 0, 0)},
            "Cloak": {"rot": (34, 0, 0)},
        },
        7: {
            "Pelvis": {"loc": (0.0, -0.03, 0.0)},
            "Spine": {"rot": (11, 0, 0)},
            "Thigh_R": {"rot": (0, 0, 0)}, "Shin_R": {"rot": (10, 0, 0)},
            "Thigh_L": {"rot": (0, 0, 0)}, "Shin_L": {"rot": (55, 0, 0)},
            "Arm_R": {"rot": (5, 0, 0)}, "Forearm_R": {"rot": (24, 0, 0)},
            "Arm_L": {"rot": (-14, 0, 0)},
            "Cloak": {"rot": (24, 0, 0)},
        },
        13: {
            "Pelvis": {"loc": (0.0, 0.04, 0.0)},
            "Spine": {"rot": (14, 0, 0)},
            "Thigh_R": {"rot": (36, 0, 0)}, "Shin_R": {"rot": (40, 0, 0)},
            "Thigh_L": {"rot": (-42, 0, 0)}, "Shin_L": {"rot": (22, 0, 0)},
            "Arm_R": {"rot": (-22, 0, 0)}, "Forearm_R": {"rot": (16, 0, 0)},
            "Arm_L": {"rot": (14, 0, 0)},
            "Cloak": {"rot": (38, 0, 0)},
        },
        19: {
            "Pelvis": {"loc": (0.0, -0.03, 0.0)},
            "Spine": {"rot": (11, 0, 0)},
            "Thigh_R": {"rot": (0, 0, 0)}, "Shin_R": {"rot": (55, 0, 0)},
            "Thigh_L": {"rot": (0, 0, 0)}, "Shin_L": {"rot": (10, 0, 0)},
            "Arm_R": {"rot": (8, 0, 0)}, "Forearm_R": {"rot": (22, 0, 0)},
            "Arm_L": {"rot": (-12, 0, 0)},
            "Cloak": {"rot": (26, 0, 0)},
        },
        24: {
            "Pelvis": {"loc": (0.0, 0.04, 0.0)},
            "Spine": {"rot": (14, 0, 0)},
            "Thigh_R": {"rot": (-42, 0, 0)}, "Shin_R": {"rot": (22, 0, 0)},
            "Thigh_L": {"rot": (36, 0, 0)}, "Shin_L": {"rot": (40, 0, 0)},
            "Arm_R": {"rot": (28, 0, 0)}, "Forearm_R": {"rot": (20, 0, 0)},
            "Arm_L": {"rot": (-32, 0, 0)},
            "Cloak": {"rot": (34, 0, 0)},
        },
    }, 24)

    # 3. Jump
    gl.add_action_nla(arm_obj, "Jump", {
        1: {
            "Spine": {"rot": (10, 0, 0)},
            "Thigh_R": {"rot": (-48, 0, 0)}, "Shin_R": {"rot": (65, 0, 0)},
            "Thigh_L": {"rot": (-24, 0, 0)}, "Shin_L": {"rot": (45, 0, 0)},
            "Arm_R": {"rot": (-35, 0, 0)}, "Forearm_R": {"rot": (-22, 0, 0)},
            "Arm_L": {"rot": (-40, 0, 0)},
            "Cloak": {"rot": (48, 0, 0)},
        },
        14: {
            "Spine": {"rot": (14, 0, 0)},
            "Thigh_R": {"rot": (-36, 0, 0)}, "Shin_R": {"rot": (52, 0, 0)},
            "Thigh_L": {"rot": (-18, 0, 0)}, "Shin_L": {"rot": (36, 0, 0)},
            "Arm_R": {"rot": (-25, 0, 0)}, "Forearm_R": {"rot": (-12, 0, 0)},
            "Arm_L": {"rot": (-32, 0, 0)},
            "Cloak": {"rot": (56, 0, 0)},
        },
    }, 14)

    # 4. Roll (full 360-degree forward combat tuck roll)
    gl.add_action_nla(arm_obj, "Roll", {
        1: {"Pelvis": {"rot": (0, 0, 0), "loc": (0.0, -0.25, 0.0)}, "Spine": {"rot": (42, 0, 0)}, "Thigh_R": {"rot": (-70, 0, 0)}, "Shin_R": {"rot": (95, 0, 0)}, "Thigh_L": {"rot": (-70, 0, 0)}, "Shin_L": {"rot": (95, 0, 0)}},
        5: {"Pelvis": {"rot": (120, 0, 0), "loc": (0.0, -0.40, 0.0)}, "Spine": {"rot": (48, 0, 0)}, "Thigh_R": {"rot": (-80, 0, 0)}, "Shin_R": {"rot": (105, 0, 0)}, "Thigh_L": {"rot": (-80, 0, 0)}, "Shin_L": {"rot": (105, 0, 0)}},
        9: {"Pelvis": {"rot": (240, 0, 0), "loc": (0.0, -0.35, 0.0)}, "Spine": {"rot": (45, 0, 0)}, "Thigh_R": {"rot": (-75, 0, 0)}, "Shin_R": {"rot": (95, 0, 0)}, "Thigh_L": {"rot": (-75, 0, 0)}, "Shin_L": {"rot": (95, 0, 0)}},
        13: {"Pelvis": {"rot": (360, 0, 0), "loc": (0.0, 0.0, 0.0)}, "Spine": {"rot": (8, 0, 0)}, "Thigh_R": {"rot": (0, 0, 0)}, "Shin_R": {"rot": (0, 0, 0)}, "Thigh_L": {"rot": (0, 0, 0)}, "Shin_L": {"rot": (0, 0, 0)}},
    }, 13)

    # 5. Windup (raised sword coil)
    gl.add_action_nla(arm_obj, "Windup", {
        1: {"Spine": {"rot": (-12, 0, 0)}, "Arm_R": {"rot": (-135, 0, 0)}, "Forearm_R": {"rot": (-35, 0, 0)}, "Arm_L": {"rot": (-18, 0, 0)}, "Cloak": {"rot": (15, 0, 0)}},
        10: {"Spine": {"rot": (-18, 0, 0)}, "Arm_R": {"rot": (-155, 0, 0)}, "Forearm_R": {"rot": (-45, 0, 0)}, "Arm_L": {"rot": (-12, 0, 0)}, "Cloak": {"rot": (22, 0, 0)}},
    }, 10)

    # 6. AttackLight1 (snappy downward diagonal slash)
    gl.add_action_nla(arm_obj, "AttackLight1", {
        1: {"Spine": {"rot": (-14, 0, 0)}, "Arm_R": {"rot": (-140, 0, 0)}, "Forearm_R": {"rot": (-35, 0, 0)}, "Cloak": {"rot": (20, 0, 0)}},
        5: {"Spine": {"rot": (22, 0, 0)}, "Arm_R": {"rot": (-25, 0, 0)}, "Forearm_R": {"rot": (45, 0, 0)}, "Thigh_R": {"rot": (-24, 0, 0)}, "Cloak": {"rot": (36, 0, 0)}},
        12: {"Spine": {"rot": (14, 0, 0)}, "Arm_R": {"rot": (-10, 0, 0)}, "Forearm_R": {"rot": (52, 0, 0)}, "Thigh_R": {"rot": (-16, 0, 0)}, "Cloak": {"rot": (22, 0, 0)}},
    }, 12)

    # 7. AttackLight2 (rising follow-up slash)
    gl.add_action_nla(arm_obj, "AttackLight2", {
        1: {"Spine": {"rot": (18, 0, 0)}, "Arm_R": {"rot": (10, 0, 0)}, "Forearm_R": {"rot": (55, 0, 0)}, "Cloak": {"rot": (24, 0, 0)}},
        5: {"Spine": {"rot": (-8, 0, 0)}, "Arm_R": {"rot": (-118, 0, 0)}, "Forearm_R": {"rot": (-45, 0, 0)}, "Thigh_L": {"rot": (-22, 0, 0)}, "Cloak": {"rot": (34, 0, 0)}},
        12: {"Spine": {"rot": (4, 0, 0)}, "Arm_R": {"rot": (-95, 0, 0)}, "Forearm_R": {"rot": (-25, 0, 0)}, "Cloak": {"rot": (16, 0, 0)}},
    }, 12)

    # 8. AttackHeavy (crushing high-overhead cleave)
    gl.add_action_nla(arm_obj, "AttackHeavy", {
        1: {"Spine": {"rot": (-22, 0, 0)}, "Arm_R": {"rot": (-168, 0, 0)}, "Forearm_R": {"rot": (-48, 0, 0)}, "Arm_L": {"rot": (-45, 0, 0)}, "Cloak": {"rot": (28, 0, 0)}},
        6: {"Pelvis": {"loc": (0.0, -0.08, 0.0)}, "Spine": {"rot": (34, 0, 0)}, "Arm_R": {"rot": (-12, 0, 0)}, "Forearm_R": {"rot": (65, 0, 0)}, "Thigh_R": {"rot": (-34, 0, 0)}, "Shin_R": {"rot": (32, 0, 0)}, "Cloak": {"rot": (48, 0, 0)}},
        16: {"Pelvis": {"loc": (0.0, -0.06, 0.0)}, "Spine": {"rot": (26, 0, 0)}, "Arm_R": {"rot": (-5, 0, 0)}, "Forearm_R": {"rot": (60, 0, 0)}, "Thigh_R": {"rot": (-24, 0, 0)}, "Cloak": {"rot": (26, 0, 0)}},
    }, 16)

    # 9. Block (shield squarely raised in guard)
    gl.add_action_nla(arm_obj, "Block", {
        1: {"Pelvis": {"loc": (0.0, -0.06, 0.0)}, "Spine": {"rot": (10, 0, 0)}, "Arm_L": {"rot": (-62, 0, 0)}, "Forearm_L": {"rot": (-18, 0, 0)}, "Arm_R": {"rot": (12, 0, 0)}, "Forearm_R": {"rot": (-32, 0, 0)}},
        12: {"Pelvis": {"loc": (0.0, -0.06, 0.0)}, "Spine": {"rot": (10, 0, 0)}, "Arm_L": {"rot": (-62, 0, 0)}, "Forearm_L": {"rot": (-18, 0, 0)}, "Arm_R": {"rot": (12, 0, 0)}, "Forearm_R": {"rot": (-32, 0, 0)}},
    }, 12)

    # 10. Parry (explosive shield deflection snap)
    gl.add_action_nla(arm_obj, "Parry", {
        1: {"Spine": {"rot": (14, 0, 0)}, "Arm_L": {"rot": (-55, 0, 0)}, "Forearm_L": {"rot": (-10, 0, 0)}},
        4: {"Spine": {"rot": (-10, 0, 0)}, "Arm_L": {"rot": (-115, 0, 0)}, "Forearm_L": {"rot": (-42, 0, 0)}, "Arm_R": {"rot": (24, 0, 0)}},
        11: {"Spine": {"rot": (6, 0, 0)}, "Arm_L": {"rot": (-68, 0, 0)}, "Forearm_L": {"rot": (-18, 0, 0)}},
    }, 11)

    # 11. Heal (drinking flask)
    gl.add_action_nla(arm_obj, "Heal", {
        1: {"Pelvis": {"loc": (0.0, -0.06, 0.0)}, "Head": {"rot": (-16, 0, 0)}, "Arm_L": {"rot": (-95, 0, 0)}, "Forearm_L": {"rot": (-45, 0, 0)}},
        10: {"Pelvis": {"loc": (0.0, -0.08, 0.0)}, "Head": {"rot": (-24, 0, 0)}, "Arm_L": {"rot": (-105, 0, 0)}, "Forearm_L": {"rot": (-55, 0, 0)}},
        18: {"Pelvis": {"loc": (0.0, 0.0, 0.0)}, "Head": {"rot": (0, 0, 0)}, "Arm_L": {"rot": (-20, 0, 0)}, "Forearm_L": {"rot": (0, 0, 0)}},
    }, 18)

    # 12. Hurt
    gl.add_action_nla(arm_obj, "Hurt", {
        1: {"Spine": {"rot": (-26, 0, 0)}, "Head": {"rot": (-20, 0, 0)}, "Arm_R": {"rot": (24, 0, 0)}, "Arm_L": {"rot": (-32, 0, 0)}, "Cloak": {"rot": (-14, 0, 0)}},
        10: {"Spine": {"rot": (-6, 0, 0)}, "Head": {"rot": (-4, 0, 0)}, "Arm_R": {"rot": (0, 0, 0)}, "Arm_L": {"rot": (-15, 0, 0)}},
    }, 10)

    # 13. Staggered
    gl.add_action_nla(arm_obj, "Staggered", {
        1: {"Pelvis": {"loc": (0.0, -0.14, 0.0)}, "Spine": {"rot": (-22, 0, 0)}, "Head": {"rot": (22, 0, 0)}, "Arm_R": {"rot": (18, 0, 0)}, "Forearm_R": {"rot": (45, 0, 0)}, "Arm_L": {"rot": (12, 0, 0)}},
        18: {"Pelvis": {"loc": (0.0, -0.18, 0.0)}, "Spine": {"rot": (-18, 0, 0)}, "Head": {"rot": (28, 0, 0)}, "Arm_R": {"rot": (24, 0, 0)}, "Forearm_R": {"rot": (50, 0, 0)}, "Arm_L": {"rot": (16, 0, 0)}},
    }, 18)

    # 14. Death (falling backward onto the stones)
    gl.add_action_nla(arm_obj, "Death", {
        1: {"Pelvis": {"rot": (0, 0, 0), "loc": (0.0, 0.0, 0.0)}, "Spine": {"rot": (-18, 0, 0)}},
        10: {"Pelvis": {"rot": (-48, 0, 0), "loc": (0.0, -0.38, 0.0)}, "Spine": {"rot": (-22, 0, 0)}, "Arm_R": {"rot": (-45, 0, 0)}, "Arm_L": {"rot": (-40, 0, 0)}},
        22: {"Pelvis": {"rot": (-88, 0, 0), "loc": (0.0, -0.72, 0.0)}, "Spine": {"rot": (-6, 0, 0)}, "Arm_R": {"rot": (-20, 0, 0)}, "Arm_L": {"rot": (-25, 0, 0)}},
    }, 22)

    blend_path = os.path.join(PROJECT_ROOT, "blender", "hero.blend")
    glb_path = os.path.join(PROJECT_ROOT, "assets", "models", "hero.glb")
    gl.save_and_export(blend_path, glb_path, [arm_obj, hero_mesh])


if __name__ == "__main__":
    build_hero()
