"""Generates all 3 rigged, animated enemy & boss models:
- hollow_soldier.blend  -> assets/models/hollow_soldier.glb  (1.75m Risen Garrison Soldier)
- cultist_archer.blend  -> assets/models/cultist_archer.glb  (1.75m Necromancer Acolyte Archer)
- sunken_warden.blend   -> assets/models/sunken_warden.glb   (3.15m The Siege-Warden Boss)
"""

import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import gothic_lib as gl

PROJECT_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))


def build_hollow_soldier():
    gl.clear_scene()

    rust_armor = gl.make_mat("Mat_RustedPlate", (0.28, 0.20, 0.17, 1.0), metallic=0.62, roughness=0.62)
    rags_mat = gl.make_mat("Mat_GarrisonRags", (0.18, 0.21, 0.19, 1.0), metallic=0.0, roughness=0.95)
    bone_mat = gl.make_mat("Mat_PaleBone", (0.64, 0.60, 0.52, 1.0), metallic=0.0, roughness=0.80)
    cleaver_mat = gl.make_mat("Mat_NotchedIron", (0.50, 0.44, 0.42, 1.0), metallic=0.80, roughness=0.45)
    wood_mat = gl.make_mat("Mat_SplinterWood", (0.24, 0.16, 0.11, 1.0), metallic=0.0, roughness=0.90)
    eye_mat = gl.make_mat(
        "Mat_NecroEyes", (0.95, 0.30, 0.22, 1.0), roughness=0.2, emission=(0.95, 0.26, 0.18, 1.0), emission_strength=2.8
    )

    bone_defs = [
        ("Root", None, (0.0, 0.0, 0.0), (0.0, 0.0, 0.24)),
        ("Pelvis", "Root", (0.0, 0.0, 0.84), (0.0, 0.0, 1.00)),
        ("Spine", "Pelvis", (0.0, 0.0, 1.00), (0.08, 0.0, 1.38)),
        ("Head", "Spine", (0.08, 0.0, 1.38), (0.14, 0.0, 1.72)),
        ("Arm_R", "Spine", (0.06, -0.28, 1.32), (0.10, -0.30, 0.96)),
        ("Forearm_R", "Arm_R", (0.10, -0.30, 0.96), (0.36, -0.30, 0.92)),
        ("Arm_L", "Spine", (0.06, 0.28, 1.32), (0.12, 0.30, 0.98)),
        ("Thigh_R", "Pelvis", (0.0, -0.14, 0.84), (0.0, -0.14, 0.44)),
        ("Shin_R", "Thigh_R", (0.0, -0.14, 0.44), (0.0, -0.14, 0.04)),
        ("Thigh_L", "Pelvis", (0.0, 0.14, 0.84), (0.0, 0.14, 0.44)),
        ("Shin_L", "Thigh_L", (0.0, 0.14, 0.44), (0.0, 0.14, 0.04)),
    ]
    arm_obj = gl.create_armature("SoldierArmature", bone_defs)

    parts = []
    def add(bone, obj):
        gl.apply_transforms([obj])
        gl.assign_vertex_group(obj, bone)
        parts.append(obj)

    add("Pelvis", gl.create_box("RaggedWaist", (0.30, 0.38, 0.24), (0.0, 0.0, 0.88), mat=rags_mat, bevel=0.02))
    add("Pelvis", gl.create_box("TornSkirt", (0.28, 0.42, 0.34), (-0.04, 0.0, 0.68), mat=rags_mat, taper_top=0.86))

    add("Spine", gl.create_box("DentedCuirass", (0.34, 0.44, 0.44), (0.04, 0.0, 1.20), rot_deg=(0, 12, 0), mat=rust_armor, bevel=0.03))
    add("Spine", gl.create_box("TornCape", (0.10, 0.40, 0.56), (-0.18, 0.0, 1.06), rot_deg=(0, 18, 0), mat=rags_mat))

    # Cracked helm + exposed pale skull jaw + glowing red-orange necromantic eyes
    add("Head", gl.create_icosphere("SkullHead", 0.18, (0.12, 0.0, 1.54), scale=(1.05, 0.90, 1.12), subdivisions=2, mat=bone_mat))
    add("Head", gl.create_box("BrokenHelmCap", (0.30, 0.28, 0.18), (0.10, 0.0, 1.65), rot_deg=(0, -8, 0), mat=rust_armor, bevel=0.03))
    add("Head", gl.create_box("EyeGlow", (0.08, 0.18, 0.055), (0.27, 0.0, 1.56), mat=eye_mat))

    # Right arm + heavy jagged war-cleaver
    add("Arm_R", gl.create_box("PauldronR", (0.24, 0.20, 0.20), (0.06, -0.30, 1.32), mat=rust_armor, bevel=0.02))
    add("Arm_R", gl.create_cylinder("UpperArmR", 0.08, 0.09, 0.36, (0.08, -0.29, 1.13), segments=7, mat=rags_mat))
    add("Forearm_R", gl.create_box("BracerR", (0.28, 0.13, 0.13), (0.22, -0.30, 0.94), mat=rust_armor, bevel=0.015))
    add("Forearm_R", gl.create_cylinder("CleaverHilt", 0.035, 0.035, 0.26, (0.34, -0.30, 0.93), rot_deg=(0, 90, 0), segments=6, mat=wood_mat))
    add("Forearm_R", gl.create_box("CleaverBlade", (0.94, 0.045, 0.20), (0.90, -0.30, 0.96), mat=cleaver_mat, bevel=0.01, taper_top=0.82))

    # Left arm + cracked wooden buckler
    add("Arm_L", gl.create_cylinder("ArmMeshL", 0.08, 0.09, 0.44, (0.09, 0.29, 1.14), segments=7, mat=rags_mat))
    add("Arm_L", gl.create_cylinder("BrokenBuckler", 0.28, 0.28, 0.07, (0.20, 0.34, 1.02), rot_deg=(90, 0, 15), segments=8, mat=wood_mat))

    # Legs
    for side, sy in [("R", -0.14), ("L", 0.14)]:
        add(f"Thigh_{side}", gl.create_cylinder(f"Thigh{side}", 0.09, 0.10, 0.40, (0.0, sy, 0.64), segments=7, mat=rags_mat))
        add(f"Shin_{side}", gl.create_box(f"Shin{side}", (0.16, 0.15, 0.38), (0.0, sy, 0.25), mat=rust_armor, bevel=0.015))
        add(f"Shin_{side}", gl.create_box(f"Boot{side}", (0.26, 0.15, 0.10), (0.05, sy, 0.05), mat=rust_armor, bevel=0.015))

    mesh = gl.join_objects(parts, "HollowSoldier")
    gl.bind_mesh_to_armature(mesh, arm_obj)

    # Animations
    gl.add_action_nla(arm_obj, "Idle", {
        1: {"Spine": {"rot": (10, 0, 0)}, "Arm_R": {"rot": (8, 0, 0)}, "Forearm_R": {"rot": (26, 0, 0)}},
        20: {"Pelvis": {"loc": (0, -0.03, 0)}, "Spine": {"rot": (16, 0, 0)}, "Arm_R": {"rot": (14, 0, 0)}, "Forearm_R": {"rot": (32, 0, 0)}},
        40: {"Spine": {"rot": (10, 0, 0)}, "Arm_R": {"rot": (8, 0, 0)}, "Forearm_R": {"rot": (26, 0, 0)}},
    }, 40)

    gl.add_action_nla(arm_obj, "Idle_Shiver", {
        1: {"Spine": {"rot": (12, 0, 0)}, "Head": {"rot": (0, 0, 0)}, "Arm_R": {"rot": (10, 0, 0)}},
        8: {"Spine": {"rot": (16, 6, 0)}, "Head": {"rot": (-10, 18, 12)}, "Arm_R": {"rot": (18, 0, 0)}},
        14: {"Spine": {"rot": (10, -6, 0)}, "Head": {"rot": (8, -20, -10)}, "Arm_R": {"rot": (4, 0, 0)}},
        22: {"Spine": {"rot": (14, 4, 0)}, "Head": {"rot": (-4, 10, 6)}, "Arm_R": {"rot": (12, 0, 0)}},
        36: {"Spine": {"rot": (12, 0, 0)}, "Head": {"rot": (0, 0, 0)}, "Arm_R": {"rot": (10, 0, 0)}},
    }, 36)

    gl.add_action_nla(arm_obj, "Idle_GuardShift", {
        1: {"Spine": {"rot": (10, 0, 0)}, "Arm_R": {"rot": (8, 0, 0)}, "Forearm_R": {"rot": (26, 0, 0)}, "Arm_L": {"rot": (0, 0, 0)}},
        18: {"Spine": {"rot": (6, -10, 0)}, "Head": {"rot": (-4, 14, 0)}, "Arm_R": {"rot": (-28, 0, 0)}, "Forearm_R": {"rot": (-8, 0, 0)}, "Arm_L": {"rot": (-22, 0, 0)}},
        34: {"Spine": {"rot": (12, 6, 0)}, "Head": {"rot": (4, -10, 0)}, "Arm_R": {"rot": (14, 0, 0)}, "Forearm_R": {"rot": (30, 0, 0)}, "Arm_L": {"rot": (-10, 0, 0)}},
        48: {"Spine": {"rot": (10, 0, 0)}, "Head": {"rot": (0, 0, 0)}, "Arm_R": {"rot": (8, 0, 0)}, "Forearm_R": {"rot": (26, 0, 0)}, "Arm_L": {"rot": (0, 0, 0)}},
    }, 48)

    gl.add_action_nla(arm_obj, "Run", {
        1: {"Spine": {"rot": (18, 0, 0)}, "Thigh_R": {"rot": (-36, 0, 0)}, "Shin_R": {"rot": (20, 0, 0)}, "Thigh_L": {"rot": (32, 0, 0)}, "Shin_L": {"rot": (35, 0, 0)}, "Arm_R": {"rot": (22, 0, 0)}},
        12: {"Spine": {"rot": (22, 0, 0)}, "Thigh_R": {"rot": (32, 0, 0)}, "Shin_R": {"rot": (35, 0, 0)}, "Thigh_L": {"rot": (-36, 0, 0)}, "Shin_L": {"rot": (20, 0, 0)}, "Arm_R": {"rot": (-14, 0, 0)}},
        24: {"Spine": {"rot": (18, 0, 0)}, "Thigh_R": {"rot": (-36, 0, 0)}, "Shin_R": {"rot": (20, 0, 0)}, "Thigh_L": {"rot": (32, 0, 0)}, "Shin_L": {"rot": (35, 0, 0)}, "Arm_R": {"rot": (22, 0, 0)}},
    }, 24)

    gl.add_action_nla(arm_obj, "Windup", {
        1: {"Spine": {"rot": (-12, 0, 0)}, "Arm_R": {"rot": (-135, 0, 0)}, "Forearm_R": {"rot": (-40, 0, 0)}},
        14: {"Spine": {"rot": (-22, 0, 0)}, "Arm_R": {"rot": (-165, 0, 0)}, "Forearm_R": {"rot": (-52, 0, 0)}},
    }, 14)

    gl.add_action_nla(arm_obj, "AttackLight1", {
        1: {"Spine": {"rot": (-16, 0, 0)}, "Arm_R": {"rot": (-150, 0, 0)}, "Forearm_R": {"rot": (-40, 0, 0)}},
        5: {"Spine": {"rot": (28, 0, 0)}, "Arm_R": {"rot": (-14, 0, 0)}, "Forearm_R": {"rot": (58, 0, 0)}, "Thigh_R": {"rot": (-26, 0, 0)}},
        14: {"Spine": {"rot": (20, 0, 0)}, "Arm_R": {"rot": (-4, 0, 0)}, "Forearm_R": {"rot": (52, 0, 0)}},
    }, 14)

    gl.add_action_nla(arm_obj, "Staggered", {
        1: {"Pelvis": {"loc": (0, -0.14, 0)}, "Spine": {"rot": (-26, 0, 0)}, "Head": {"rot": (24, 0, 0)}, "Arm_R": {"rot": (30, 0, 0)}, "Forearm_R": {"rot": (45, 0, 0)}},
        18: {"Pelvis": {"loc": (0, -0.18, 0)}, "Spine": {"rot": (-20, 0, 0)}, "Head": {"rot": (30, 0, 0)}, "Arm_R": {"rot": (36, 0, 0)}, "Forearm_R": {"rot": (52, 0, 0)}},
    }, 18)

    gl.add_action_nla(arm_obj, "Death", {
        1: {"Pelvis": {"rot": (0, 0, 0), "loc": (0, 0, 0)}},
        10: {"Pelvis": {"rot": (-50, 0, 0), "loc": (0, -0.40, 0)}, "Spine": {"rot": (-20, 0, 0)}},
        22: {"Pelvis": {"rot": (-88, 0, 0), "loc": (0, -0.70, 0)}, "Spine": {"rot": (-5, 0, 0)}},
    }, 22)

    gl.save_and_export(
        os.path.join(PROJECT_ROOT, "blender", "hollow_soldier.blend"),
        os.path.join(PROJECT_ROOT, "assets", "models", "hollow_soldier.glb"),
        [arm_obj, mesh],
    )


def build_cultist_archer():
    gl.clear_scene()

    robe_mat = gl.make_mat("Mat_CultistRobe", (0.16, 0.14, 0.26, 1.0), metallic=0.05, roughness=0.92)
    trim_mat = gl.make_mat("Mat_GoldTrim", (0.68, 0.56, 0.28, 1.0), metallic=0.65, roughness=0.40)
    bone_mat = gl.make_mat("Mat_BoneMantle", (0.66, 0.62, 0.54, 1.0), metallic=0.0, roughness=0.82)
    iron_mat = gl.make_mat("Mat_ArbalestIron", (0.22, 0.24, 0.28, 1.0), metallic=0.82, roughness=0.35)
    bolt_glow = gl.make_mat(
        "Mat_BoltGlow", (0.50, 0.86, 1.0, 1.0), roughness=0.15, emission=(0.40, 0.80, 1.0, 1.0), emission_strength=3.0
    )

    bone_defs = [
        ("Root", None, (0.0, 0.0, 0.0), (0.0, 0.0, 0.25)),
        ("Pelvis", "Root", (0.0, 0.0, 0.80), (0.0, 0.0, 0.98)),
        ("Spine", "Pelvis", (0.0, 0.0, 0.98), (0.0, 0.0, 1.40)),
        ("Head", "Spine", (0.0, 0.0, 1.40), (0.0, 0.0, 1.78)),
        ("Arm_R", "Spine", (0.05, -0.26, 1.32), (0.34, -0.22, 1.18)),
        ("Arm_L", "Spine", (0.05, 0.26, 1.32), (0.34, 0.16, 1.18)),
    ]
    arm_obj = gl.create_armature("ArcherArmature", bone_defs)

    parts = []
    def add(bone, obj):
        gl.apply_transforms([obj])
        gl.assign_vertex_group(obj, bone)
        parts.append(obj)

    # Flowing gothic cultist robe skirt (feet cleanly at Z=0)
    add("Pelvis", gl.create_cylinder("RobeSkirt", 0.36, 0.22, 0.92, (0.0, 0.0, 0.46), segments=8, mat=robe_mat))
    add("Pelvis", gl.create_box("SashTrim", (0.36, 0.36, 0.10), (0.0, 0.0, 0.92), mat=trim_mat, bevel=0.015))

    # Upper vestment & bone pauldrons
    add("Spine", gl.create_box("RobeTorso", (0.30, 0.40, 0.44), (0.0, 0.0, 1.18), mat=robe_mat, bevel=0.03, taper_top=1.08))
    add("Spine", gl.create_box("BoneMantle", (0.36, 0.56, 0.14), (0.0, 0.0, 1.38), mat=bone_mat, bevel=0.02))

    # Tall pointed cultist hood & glowing cyan-violet eyes
    add("Head", gl.create_cylinder("PointedHood", 0.24, 0.04, 0.58, (-0.02, 0.0, 1.66), rot_deg=(0, -14, 0), segments=7, mat=robe_mat))
    add("Head", gl.create_box("HoodMask", (0.16, 0.22, 0.24), (0.10, 0.0, 1.50), mat=iron_mat, bevel=0.02))
    add("Head", gl.create_box("AcolyteEyes", (0.06, 0.16, 0.05), (0.19, 0.0, 1.53), mat=bolt_glow))

    # Arms + Heavy Gothic Arbalest (Crossbow) aimed toward +X
    add("Arm_R", gl.create_box("SleeveR", (0.34, 0.15, 0.15), (0.20, -0.22, 1.20), mat=robe_mat, bevel=0.02))
    add("Arm_R", gl.create_box("CrossbowStock", (0.86, 0.10, 0.12), (0.58, -0.06, 1.18), mat=iron_mat, bevel=0.015))
    add("Arm_R", gl.create_box("CrossbowProd", (0.10, 0.82, 0.07), (0.88, -0.06, 1.20), mat=trim_mat, bevel=0.01))
    add("Arm_R", gl.create_box("GlowingBolt", (0.58, 0.05, 0.05), (0.76, -0.06, 1.25), mat=bolt_glow))
    add("Arm_L", gl.create_box("SleeveL", (0.34, 0.15, 0.15), (0.20, 0.18, 1.20), mat=robe_mat, bevel=0.02))

    mesh = gl.join_objects(parts, "CultistArcher")
    gl.bind_mesh_to_armature(mesh, arm_obj)

    gl.add_action_nla(arm_obj, "Idle", {
        1: {"Spine": {"rot": (4, 0, 0)}, "Arm_R": {"rot": (6, 0, 0)}},
        20: {"Pelvis": {"loc": (0, -0.02, 0)}, "Spine": {"rot": (8, 0, 0)}, "Arm_R": {"rot": (10, 0, 0)}},
        40: {"Spine": {"rot": (4, 0, 0)}, "Arm_R": {"rot": (6, 0, 0)}},
    }, 40)

    gl.add_action_nla(arm_obj, "Idle_Chant", {
        1: {"Spine": {"rot": (4, 0, 0)}, "Head": {"rot": (0, 0, 0)}, "Arm_L": {"rot": (0, 0, 0)}},
        16: {"Spine": {"rot": (14, 0, 0)}, "Head": {"rot": (18, 0, 0)}, "Arm_L": {"rot": (-28, 0, 0)}},
        32: {"Spine": {"rot": (-4, 0, 0)}, "Head": {"rot": (-14, 0, 0)}, "Arm_L": {"rot": (-42, 0, 0)}},
        48: {"Spine": {"rot": (4, 0, 0)}, "Head": {"rot": (0, 0, 0)}, "Arm_L": {"rot": (0, 0, 0)}},
    }, 48)

    gl.add_action_nla(arm_obj, "Idle_CheckBolt", {
        1: {"Spine": {"rot": (4, 0, 0)}, "Arm_R": {"rot": (6, 0, 0)}, "Head": {"rot": (0, 0, 0)}},
        18: {"Spine": {"rot": (6, 10, 0)}, "Arm_R": {"rot": (-20, 0, 10)}, "Head": {"rot": (8, 12, 0)}},
        36: {"Spine": {"rot": (4, 0, 0)}, "Arm_R": {"rot": (6, 0, 0)}, "Head": {"rot": (0, 0, 0)}},
    }, 36)

    gl.add_action_nla(arm_obj, "Windup", {
        1: {"Spine": {"rot": (4, 0, 0)}, "Arm_R": {"rot": (-8, 0, 0)}, "Arm_L": {"rot": (-8, 0, 0)}},
        14: {"Spine": {"rot": (-6, 0, 0)}, "Arm_R": {"rot": (-18, 0, 0)}, "Arm_L": {"rot": (-18, 0, 0)}},
    }, 14)

    gl.add_action_nla(arm_obj, "AttackLight1", {
        1: {"Spine": {"rot": (-12, 0, 0)}, "Arm_R": {"rot": (-28, 0, 0)}},
        6: {"Spine": {"rot": (6, 0, 0)}, "Arm_R": {"rot": (4, 0, 0)}},
        12: {"Spine": {"rot": (4, 0, 0)}, "Arm_R": {"rot": (6, 0, 0)}},
    }, 12)

    gl.add_action_nla(arm_obj, "Staggered", {
        1: {"Spine": {"rot": (-24, 0, 0)}, "Head": {"rot": (18, 0, 0)}, "Arm_R": {"rot": (30, 0, 0)}},
        18: {"Spine": {"rot": (-18, 0, 0)}, "Head": {"rot": (24, 0, 0)}, "Arm_R": {"rot": (35, 0, 0)}},
    }, 18)

    gl.add_action_nla(arm_obj, "Death", {
        1: {"Pelvis": {"rot": (0, 0, 0), "loc": (0, 0, 0)}},
        12: {"Pelvis": {"rot": (-55, 0, 0), "loc": (0, -0.45, 0)}},
        22: {"Pelvis": {"rot": (-88, 0, 0), "loc": (0, -0.68, 0)}},
    }, 22)

    gl.save_and_export(
        os.path.join(PROJECT_ROOT, "blender", "cultist_archer.blend"),
        os.path.join(PROJECT_ROOT, "assets", "models", "cultist_archer.glb"),
        [arm_obj, mesh],
    )


def build_siege_warden():
    gl.clear_scene()

    plate_mat = gl.make_mat("Mat_SiegePlate", (0.14, 0.16, 0.20, 1.0), metallic=0.78, roughness=0.38)
    bronze_mat = gl.make_mat("Mat_TarnishedBronze", (0.34, 0.40, 0.34, 1.0), metallic=0.62, roughness=0.48)
    cloak_mat = gl.make_mat("Mat_CommanderCape", (0.32, 0.08, 0.11, 1.0), metallic=0.0, roughness=0.94)
    steel_mat = gl.make_mat("Mat_HalberdSteel", (0.70, 0.74, 0.78, 1.0), metallic=0.90, roughness=0.26)
    ember_mat = gl.make_mat(
        "Mat_BossVisor", (1.0, 0.42, 0.16, 1.0), roughness=0.15, emission=(1.0, 0.36, 0.12, 1.0), emission_strength=3.5
    )

    # Towering 3.15m War-Commander colossus rig
    bone_defs = [
        ("Root", None, (0.0, 0.0, 0.0), (0.0, 0.0, 0.40)),
        ("Pelvis", "Root", (0.0, 0.0, 1.42), (0.0, 0.0, 1.68)),
        ("Spine", "Pelvis", (0.0, 0.0, 1.68), (0.0, 0.0, 2.42)),
        ("Head", "Spine", (0.0, 0.0, 2.42), (0.0, 0.0, 3.12)),
        ("Cloak", "Spine", (-0.42, 0.0, 2.34), (-0.62, 0.0, 0.55)),
        ("Arm_R", "Spine", (0.0, -0.66, 2.30), (0.08, -0.70, 1.62)),
        ("Forearm_R", "Arm_R", (0.08, -0.70, 1.62), (0.62, -0.68, 1.56)),
        ("Arm_L", "Spine", (0.0, 0.66, 2.30), (0.14, 0.68, 1.66)),
        ("Forearm_L", "Arm_L", (0.14, 0.68, 1.66), (0.56, 0.58, 1.62)),
        ("Thigh_R", "Pelvis", (0.0, -0.28, 1.42), (0.0, -0.28, 0.74)),
        ("Shin_R", "Thigh_R", (0.0, -0.28, 0.74), (0.0, -0.28, 0.06)),
        ("Thigh_L", "Pelvis", (0.0, 0.28, 1.42), (0.0, 0.28, 0.74)),
        ("Shin_L", "Thigh_L", (0.0, 0.28, 0.74), (0.0, 0.28, 0.06)),
    ]
    arm_obj = gl.create_armature("BossArmature", bone_defs)

    parts = []
    def add(bone, obj):
        gl.apply_transforms([obj])
        gl.assign_vertex_group(obj, bone)
        parts.append(obj)

    # Massive waist & armored faulds
    add("Pelvis", gl.create_box("BossWaist", (0.72, 0.92, 0.42), (0.0, 0.0, 1.50), mat=plate_mat, bevel=0.05))
    add("Pelvis", gl.create_box("BossTabard", (0.12, 0.46, 0.85), (0.38, 0.0, 1.12), mat=cloak_mat))
    add("Pelvis", gl.create_box("FauldR", (0.52, 0.16, 0.58), (0.0, -0.48, 1.24), rot_deg=(10, 0, 0), mat=bronze_mat, bevel=0.03))
    add("Pelvis", gl.create_box("FauldL", (0.52, 0.16, 0.58), (0.0, 0.48, 1.24), rot_deg=(-10, 0, 0), mat=bronze_mat, bevel=0.03))

    # Hulking breastplate & gorget
    add("Spine", gl.create_box("BossCuirass", (0.86, 1.08, 0.92), (0.04, 0.0, 2.04), mat=plate_mat, bevel=0.07, taper_top=1.14))
    add("Spine", gl.create_box("BossChestRib", (0.24, 0.78, 0.28), (0.42, 0.0, 2.18), mat=bronze_mat, bevel=0.03))
    add("Spine", gl.create_box("BackSpikes", (0.22, 0.72, 0.52), (-0.42, 0.0, 2.38), rot_deg=(0, -24, 0), mat=bronze_mat, taper_top=0.3))

    # Tattered war-commander cape
    add("Cloak", gl.create_box("BossCapeTop", (0.22, 1.12, 0.96), (-0.48, 0.0, 1.94), rot_deg=(0, 10, 0), mat=cloak_mat))
    add("Cloak", gl.create_box("BossCapeBot", (0.16, 1.26, 1.12), (-0.64, 0.0, 1.02), rot_deg=(0, 15, 0), mat=cloak_mat, taper_top=0.85))

    # Crowned Iron Siege Greathelm with spikes & blazing orange visor
    add("Head", gl.create_cylinder("BossHelm", 0.34, 0.29, 0.64, (0.06, 0.0, 2.76), segments=8, mat=plate_mat))
    add("Head", gl.create_box("BossVisor", (0.14, 0.38, 0.10), (0.36, 0.0, 2.74), mat=ember_mat))
    for ang_y in [-0.22, 0.0, 0.22]:
        add("Head", gl.create_cylinder(f"CrownSpike_{ang_y}", 0.07, 0.01, 0.34, (0.08, ang_y, 3.16), segments=5, mat=bronze_mat))

    # Massive Pauldrons + Right Arm wielding colossal 3.1m Siege Halberd
    add("Arm_R", gl.create_box("BossPauldronR", (0.76, 0.56, 0.54), (0.0, -0.74, 2.34), rot_deg=(-16, 0, 0), mat=bronze_mat, bevel=0.06))
    add("Arm_R", gl.create_cylinder("BossUpperR", 0.18, 0.20, 0.68, (0.04, -0.68, 1.94), segments=8, mat=plate_mat))
    add("Forearm_R", gl.create_box("BossGauntletR", (0.62, 0.28, 0.28), (0.36, -0.68, 1.58), mat=plate_mat, bevel=0.04))

    # Colossal Siege Halberd extending along +X from right hand
    add("Forearm_R", gl.create_cylinder("HalberdShaft", 0.055, 0.055, 2.95, (1.42, -0.68, 1.56), rot_deg=(0, 90, 0), segments=8, mat=bronze_mat))
    add("Forearm_R", gl.create_box("HalberdAxeBlade", (0.78, 0.08, 0.64), (2.46, -0.68, 1.40), mat=steel_mat, bevel=0.02, taper_top=0.72))
    add("Forearm_R", gl.create_cylinder("HalberdSpearTip", 0.11, 0.01, 0.52, (3.08, -0.68, 1.56), rot_deg=(0, 90, 0), segments=4, mat=steel_mat))
    add("Forearm_R", gl.create_box("HalberdBackSpike", (0.28, 0.07, 0.28), (2.36, -0.68, 1.82), rot_deg=(0, -25, 0), mat=bronze_mat, taper_top=0.25))

    # Left Pauldron + Armored Fist
    add("Arm_L", gl.create_box("BossPauldronL", (0.76, 0.56, 0.54), (0.0, 0.74, 2.34), rot_deg=(16, 0, 0), mat=bronze_mat, bevel=0.06))
    add("Arm_L", gl.create_cylinder("BossUpperL", 0.18, 0.20, 0.68, (0.06, 0.68, 1.94), segments=8, mat=plate_mat))
    add("Forearm_L", gl.create_box("BossGauntletL", (0.58, 0.28, 0.28), (0.36, 0.62, 1.62), mat=plate_mat, bevel=0.04))

    # Heavy Pillars for Legs (feet at Z=0)
    for side, sy in [("R", -0.28), ("L", 0.28)]:
        add(f"Thigh_{side}", gl.create_cylinder(f"BossThigh{side}", 0.20, 0.24, 0.68, (0.0, sy, 1.08), segments=8, mat=plate_mat))
        add(f"Shin_{side}", gl.create_box(f"BossGreave{side}", (0.36, 0.34, 0.66), (0.0, sy, 0.42), mat=bronze_mat, bevel=0.04, taper_top=1.12))
        add(f"Shin_{side}", gl.create_box(f"BossBoot{side}", (0.56, 0.36, 0.18), (0.10, sy, 0.09), mat=plate_mat, bevel=0.03))

    mesh = gl.join_objects(parts, "SiegeWarden")
    gl.bind_mesh_to_armature(mesh, arm_obj)

    # Boss Animations
    gl.add_action_nla(arm_obj, "Idle", {
        1: {"Spine": {"rot": (6, 0, 0)}, "Arm_R": {"rot": (-10, 0, 0)}, "Forearm_R": {"rot": (16, 0, 0)}, "Cloak": {"rot": (8, 0, 0)}},
        24: {"Pelvis": {"loc": (0, -0.04, 0)}, "Spine": {"rot": (10, 0, 0)}, "Arm_R": {"rot": (-4, 0, 0)}, "Forearm_R": {"rot": (22, 0, 0)}, "Cloak": {"rot": (14, 0, 0)}},
        48: {"Spine": {"rot": (6, 0, 0)}, "Arm_R": {"rot": (-10, 0, 0)}, "Forearm_R": {"rot": (16, 0, 0)}, "Cloak": {"rot": (8, 0, 0)}},
    }, 48)

    gl.add_action_nla(arm_obj, "Idle_Roar", {
        1: {"Spine": {"rot": (6, 0, 0)}, "Head": {"rot": (0, 0, 0)}, "Arm_R": {"rot": (-10, 0, 0)}, "Arm_L": {"rot": (0, 0, 0)}, "Cloak": {"rot": (8, 0, 0)}},
        18: {"Spine": {"rot": (-18, 0, 0)}, "Head": {"rot": (-28, 0, 0)}, "Arm_R": {"rot": (-72, 0, 0)}, "Arm_L": {"rot": (-62, 0, 0)}, "Cloak": {"rot": (34, 0, 0)}},
        34: {"Spine": {"rot": (-14, 0, 0)}, "Head": {"rot": (-22, 0, 0)}, "Arm_R": {"rot": (-64, 0, 0)}, "Arm_L": {"rot": (-54, 0, 0)}, "Cloak": {"rot": (28, 0, 0)}},
        52: {"Spine": {"rot": (6, 0, 0)}, "Head": {"rot": (0, 0, 0)}, "Arm_R": {"rot": (-10, 0, 0)}, "Arm_L": {"rot": (0, 0, 0)}, "Cloak": {"rot": (8, 0, 0)}},
    }, 52)

    gl.add_action_nla(arm_obj, "Idle_HeftHalberd", {
        1: {"Spine": {"rot": (6, 0, 0)}, "Arm_R": {"rot": (-10, 0, 0)}, "Forearm_R": {"rot": (16, 0, 0)}},
        20: {"Spine": {"rot": (2, -12, 0)}, "Head": {"rot": (4, 14, 0)}, "Arm_R": {"rot": (-44, 0, 0)}, "Forearm_R": {"rot": (-12, 0, 0)}, "Cloak": {"rot": (16, 0, 0)}},
        40: {"Spine": {"rot": (10, 8, 0)}, "Head": {"rot": (2, -10, 0)}, "Arm_R": {"rot": (-4, 0, 0)}, "Forearm_R": {"rot": (24, 0, 0)}, "Cloak": {"rot": (12, 0, 0)}},
        56: {"Spine": {"rot": (6, 0, 0)}, "Head": {"rot": (0, 0, 0)}, "Arm_R": {"rot": (-10, 0, 0)}, "Forearm_R": {"rot": (16, 0, 0)}, "Cloak": {"rot": (8, 0, 0)}},
    }, 56)

    gl.add_action_nla(arm_obj, "Run", {
        1: {"Spine": {"rot": (14, 0, 0)}, "Thigh_R": {"rot": (-32, 0, 0)}, "Shin_R": {"rot": (18, 0, 0)}, "Thigh_L": {"rot": (28, 0, 0)}, "Shin_L": {"rot": (30, 0, 0)}, "Arm_R": {"rot": (16, 0, 0)}, "Cloak": {"rot": (32, 0, 0)}},
        14: {"Spine": {"rot": (16, 0, 0)}, "Thigh_R": {"rot": (28, 0, 0)}, "Shin_R": {"rot": (30, 0, 0)}, "Thigh_L": {"rot": (-32, 0, 0)}, "Shin_L": {"rot": (18, 0, 0)}, "Arm_R": {"rot": (-18, 0, 0)}, "Cloak": {"rot": (38, 0, 0)}},
        28: {"Spine": {"rot": (14, 0, 0)}, "Thigh_R": {"rot": (-32, 0, 0)}, "Shin_R": {"rot": (18, 0, 0)}, "Thigh_L": {"rot": (28, 0, 0)}, "Shin_L": {"rot": (30, 0, 0)}, "Arm_R": {"rot": (16, 0, 0)}, "Cloak": {"rot": (32, 0, 0)}},
    }, 28)

    gl.add_action_nla(arm_obj, "Jump", {
        1: {"Spine": {"rot": (-14, 0, 0)}, "Arm_R": {"rot": (-165, 0, 0)}, "Forearm_R": {"rot": (-42, 0, 0)}, "Thigh_R": {"rot": (-38, 0, 0)}, "Shin_R": {"rot": (55, 0, 0)}, "Cloak": {"rot": (55, 0, 0)}},
        16: {"Spine": {"rot": (10, 0, 0)}, "Arm_R": {"rot": (-150, 0, 0)}, "Forearm_R": {"rot": (-35, 0, 0)}, "Thigh_R": {"rot": (-25, 0, 0)}, "Shin_R": {"rot": (40, 0, 0)}, "Cloak": {"rot": (65, 0, 0)}},
    }, 16)

    gl.add_action_nla(arm_obj, "Windup", {
        1: {"Spine": {"rot": (-14, 0, 0)}, "Arm_R": {"rot": (-135, 0, 0)}, "Forearm_R": {"rot": (-36, 0, 0)}, "Arm_L": {"rot": (-42, 0, 0)}},
        16: {"Spine": {"rot": (-24, 0, 0)}, "Arm_R": {"rot": (-172, 0, 0)}, "Forearm_R": {"rot": (-52, 0, 0)}, "Arm_L": {"rot": (-62, 0, 0)}},
    }, 16)

    gl.add_action_nla(arm_obj, "AttackLight1", {
        1: {"Spine": {"rot": (-18, 0, 0)}, "Arm_R": {"rot": (-145, 0, 0)}, "Forearm_R": {"rot": (-30, 0, 0)}},
        6: {"Spine": {"rot": (26, 0, 0)}, "Arm_R": {"rot": (-18, 0, 0)}, "Forearm_R": {"rot": (48, 0, 0)}, "Thigh_R": {"rot": (-24, 0, 0)}, "Cloak": {"rot": (42, 0, 0)}},
        16: {"Spine": {"rot": (18, 0, 0)}, "Arm_R": {"rot": (-8, 0, 0)}, "Forearm_R": {"rot": (44, 0, 0)}},
    }, 16)

    gl.add_action_nla(arm_obj, "AttackHeavy", {
        1: {"Spine": {"rot": (-24, 0, 0)}, "Arm_R": {"rot": (-175, 0, 0)}, "Forearm_R": {"rot": (-50, 0, 0)}},
        6: {"Pelvis": {"loc": (0, -0.22, 0)}, "Spine": {"rot": (38, 0, 0)}, "Arm_R": {"rot": (-8, 0, 0)}, "Forearm_R": {"rot": (68, 0, 0)}, "Thigh_R": {"rot": (-36, 0, 0)}, "Shin_R": {"rot": (36, 0, 0)}, "Cloak": {"rot": (52, 0, 0)}},
        18: {"Pelvis": {"loc": (0, -0.18, 0)}, "Spine": {"rot": (30, 0, 0)}, "Arm_R": {"rot": (-4, 0, 0)}, "Forearm_R": {"rot": (64, 0, 0)}},
    }, 18)

    gl.add_action_nla(arm_obj, "Staggered", {
        1: {"Pelvis": {"loc": (0, -0.24, 0)}, "Spine": {"rot": (-24, 0, 0)}, "Head": {"rot": (26, 0, 0)}, "Arm_R": {"rot": (24, 0, 0)}, "Forearm_R": {"rot": (52, 0, 0)}},
        20: {"Pelvis": {"loc": (0, -0.28, 0)}, "Spine": {"rot": (-18, 0, 0)}, "Head": {"rot": (32, 0, 0)}, "Arm_R": {"rot": (28, 0, 0)}, "Forearm_R": {"rot": (58, 0, 0)}},
    }, 20)

    gl.add_action_nla(arm_obj, "Death", {
        1: {"Pelvis": {"rot": (0, 0, 0), "loc": (0, 0, 0)}},
        14: {"Pelvis": {"rot": (-45, 0, 0), "loc": (0, -0.65, 0)}, "Spine": {"rot": (-22, 0, 0)}},
        28: {"Pelvis": {"rot": (-88, 0, 0), "loc": (0, -1.18, 0)}, "Spine": {"rot": (-8, 0, 0)}},
    }, 28)

    gl.save_and_export(
        os.path.join(PROJECT_ROOT, "blender", "sunken_warden.blend"),
        os.path.join(PROJECT_ROOT, "assets", "models", "sunken_warden.glb"),
        [arm_obj, mesh],
    )


if __name__ == "__main__":
    build_hollow_soldier()
    build_cultist_archer()
    build_siege_warden()
