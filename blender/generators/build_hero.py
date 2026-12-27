"""Generates the polished, rigged, animated Unbound Garrison Knight (hero.blend + assets/models/hero.glb).
Features:
- 5 swappable headgear/hair child meshes (HeadStyle_0..HeadStyle_4) bound to the Head bone
- 4 swappable 3D weapon child meshes (Weapon_0_Broadsword .. Weapon_3_Warhammer) bound to Forearm_R
- 1 swappable offhand shield child mesh (Offhand_0_KiteShield) bound to Forearm_L
- 20 isolated 30 FPS NLA/Action animations including 5 distinct Idle variants, Plunge, and Riposte!
"""

import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import gothic_lib as gl

PROJECT_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))


def build_hero():
    gl.clear_scene()

    armor_mat = gl.make_mat("Mat_DarkArmor", (0.24, 0.27, 0.34, 1.0), metallic=0.68, roughness=0.36)
    cloak_mat = gl.make_mat("Mat_CrimsonCloak", (0.38, 0.11, 0.13, 1.0), metallic=0.0, roughness=0.92)
    skin_mat = gl.make_mat("Mat_Skin", (0.64, 0.66, 0.69, 1.0), metallic=0.0, roughness=0.78)
    hair_mat = gl.make_mat("Mat_Hair", (0.12, 0.12, 0.14, 1.0), metallic=0.05, roughness=0.84)
    steel_mat = gl.make_mat("Mat_TarnishedSteel", (0.78, 0.81, 0.87, 1.0), metallic=0.90, roughness=0.22)
    bronze_mat = gl.make_mat("Mat_WeaponBronze", (0.48, 0.38, 0.24, 1.0), metallic=0.74, roughness=0.38)
    leather_mat = gl.make_mat("Mat_WeatheredLeather", (0.20, 0.14, 0.10, 1.0), metallic=0.0, roughness=0.86)
    visor_mat = gl.make_mat(
        "Mat_EyeVisor",
        (0.95, 0.78, 0.40, 1.0),
        metallic=0.0,
        roughness=0.18,
        emission=(0.95, 0.78, 0.40, 1.0),
        emission_strength=2.8,
    )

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

    body_parts = []
    def add_body(bone_name: str, obj):
        gl.apply_transforms([obj])
        gl.assign_vertex_group(obj, bone_name)
        body_parts.append(obj)

    # Pelvis, war-belt, buckle, split tabard, and layered tassets
    add_body("Pelvis", gl.create_box("WaistArmor", (0.32, 0.42, 0.22), (0.0, 0.0, 0.92), mat=leather_mat, bevel=0.025))
    add_body("Pelvis", gl.create_box("BeltBuckle", (0.06, 0.14, 0.12), (0.17, 0.0, 0.93), mat=steel_mat, bevel=0.01))
    add_body("Pelvis", gl.create_box("FrontTabard", (0.05, 0.24, 0.46), (0.18, 0.0, 0.70), rot_deg=(0, -6, 0), mat=cloak_mat, taper_top=0.88))
    add_body("Pelvis", gl.create_box("TassetR", (0.26, 0.08, 0.30), (0.0, -0.23, 0.78), rot_deg=(12, 0, 0), mat=armor_mat, bevel=0.02))
    add_body("Pelvis", gl.create_box("TassetL", (0.26, 0.08, 0.30), (0.0, 0.23, 0.78), rot_deg=(-12, 0, 0), mat=armor_mat, bevel=0.02))

    # Layered Gothic Cuirass, gorget collar, and chest strap
    add_body("Spine", gl.create_box("Cuirass", (0.37, 0.48, 0.46), (0.01, 0.0, 1.24), mat=armor_mat, bevel=0.04, taper_top=1.14))
    add_body("Spine", gl.create_box("ChestRib", (0.12, 0.38, 0.16), (0.17, 0.0, 1.32), mat=steel_mat, bevel=0.02))
    add_body("Spine", gl.create_cylinder("Gorget", 0.18, 0.15, 0.11, (0.01, 0.0, 1.45), segments=8, mat=armor_mat))
    add_body("Spine", gl.create_cylinder("Neck", 0.10, 0.09, 0.14, (0.01, 0.0, 1.49), segments=8, mat=skin_mat))

    # Split battle-tattered garrison cloak
    add_body("Cloak", gl.create_box("CloakMantle", (0.16, 0.54, 0.34), (-0.19, 0.0, 1.30), rot_deg=(0, 8, 0), mat=cloak_mat, bevel=0.02))
    add_body("Cloak", gl.create_box("CloakTailL", (0.09, 0.26, 0.66), (-0.28, 0.13, 0.80), rot_deg=(0, 14, -4), mat=cloak_mat, taper_top=0.84))
    add_body("Cloak", gl.create_box("CloakTailR", (0.09, 0.26, 0.62), (-0.28, -0.13, 0.82), rot_deg=(0, 12, 4), mat=cloak_mat, taper_top=0.84))

    # Right Arm (weapon meshes are separate swappable child meshes bound to Forearm_R!)
    add_body("Arm_R", gl.create_box("PauldronR", (0.30, 0.25, 0.25), (0.0, -0.34, 1.39), rot_deg=(-14, 0, 0), mat=armor_mat, bevel=0.035, taper_top=0.86))
    add_body("Arm_R", gl.create_box("PauldronTrimR", (0.32, 0.06, 0.06), (0.0, -0.45, 1.31), mat=steel_mat, bevel=0.01))
    add_body("Arm_R", gl.create_cylinder("UpperArmR", 0.09, 0.10, 0.36, (0.02, -0.31, 1.18), segments=8, mat=leather_mat))
    add_body("Arm_R", gl.create_icosphere("ElbowCouterR", 0.085, (0.02, -0.33, 1.02), subdivisions=1, mat=steel_mat))
    add_body("Forearm_R", gl.create_box("GauntletR", (0.33, 0.15, 0.15), (0.20, -0.32, 1.01), mat=armor_mat, bevel=0.025))

    # Left Arm (shield mesh is a separate swappable child mesh bound to Forearm_L!)
    add_body("Arm_L", gl.create_box("PauldronL", (0.30, 0.25, 0.25), (0.0, 0.34, 1.39), rot_deg=(14, 0, 0), mat=armor_mat, bevel=0.035, taper_top=0.86))
    add_body("Arm_L", gl.create_cylinder("UpperArmL", 0.09, 0.10, 0.36, (0.04, 0.31, 1.18), segments=8, mat=leather_mat))
    add_body("Forearm_L", gl.create_box("GauntletL", (0.30, 0.15, 0.15), (0.21, 0.30, 1.05), mat=armor_mat, bevel=0.025))

    # Legs with armored knee cops & sabatons
    for side, sy in [("R", -0.14), ("L", 0.14)]:
        add_body(f"Thigh_{side}", gl.create_cylinder(f"ThighMesh{side}", 0.10, 0.12, 0.42, (0.0, sy, 0.66), segments=8, mat=leather_mat))
        add_body(f"Shin_{side}", gl.create_icosphere(f"KneeCop{side}", 0.105, (0.06, sy, 0.46), scale=(1.1, 0.9, 1.0), subdivisions=1, mat=steel_mat))
        add_body(f"Shin_{side}", gl.create_box(f"Greave{side}", (0.18, 0.17, 0.40), (0.0, sy, 0.26), mat=armor_mat, bevel=0.025, taper_top=1.12))
        add_body(f"Shin_{side}", gl.create_box(f"Boot{side}", (0.31, 0.17, 0.11), (0.065, sy, 0.055), mat=armor_mat, bevel=0.022))

    body_mesh = gl.join_objects(body_parts, "HeroKnightBody")
    gl.bind_mesh_to_armature(body_mesh, arm_obj)

    def build_bone_mesh(bone_name: str, mesh_name: str, part_list):
        for o in part_list:
            gl.apply_transforms([o])
            gl.assign_vertex_group(o, bone_name)
        m = gl.join_objects(part_list, mesh_name)
        gl.bind_mesh_to_armature(m, arm_obj)
        return m

    extra_meshes = []

    # --- 5 Swappable Headgear / Hair Meshes (bound cleanly to Head bone!) ---
    extra_meshes.append(build_bone_mesh("Head", "HeadStyle_0_KnightHelm", [
        gl.create_box("H0_Base", (0.34, 0.30, 0.34), (0.02, 0.0, 1.61), mat=armor_mat, bevel=0.045, taper_top=0.86),
        gl.create_box("H0_Brow", (0.15, 0.32, 0.09), (0.16, 0.0, 1.67), rot_deg=(0, 14, 0), mat=steel_mat, bevel=0.015),
        gl.create_box("H0_Ridge", (0.30, 0.06, 0.08), (0.01, 0.0, 1.79), mat=steel_mat, bevel=0.01),
        gl.create_box("H0_Visor", (0.08, 0.22, 0.055), (0.18, 0.0, 1.61), mat=visor_mat),
    ]))

    extra_meshes.append(build_bone_mesh("Head", "HeadStyle_1_CrestedPlume", [
        gl.create_box("H1_Base", (0.34, 0.30, 0.34), (0.02, 0.0, 1.61), mat=armor_mat, bevel=0.045, taper_top=0.86),
        gl.create_box("H1_Brow", (0.15, 0.32, 0.09), (0.16, 0.0, 1.67), rot_deg=(0, 14, 0), mat=steel_mat, bevel=0.015),
        gl.create_box("H1_Visor", (0.08, 0.22, 0.055), (0.18, 0.0, 1.61), mat=visor_mat),
        gl.create_box("H1_PlumeTop", (0.36, 0.08, 0.16), (0.0, 0.0, 1.84), rot_deg=(0, -12, 0), mat=hair_mat, bevel=0.02, taper_top=0.65),
        gl.create_box("H1_PlumeTail", (0.26, 0.08, 0.34), (-0.22, 0.0, 1.72), rot_deg=(0, 26, 0), mat=hair_mat, bevel=0.02, taper_top=0.6),
    ]))

    extra_meshes.append(build_bone_mesh("Head", "HeadStyle_2_HoodedCowl", [
        gl.create_icosphere("H2_Face", 0.17, (0.05, 0.0, 1.60), scale=(1.0, 0.92, 1.08), subdivisions=2, mat=skin_mat),
        gl.create_box("H2_Cowl", (0.40, 0.38, 0.42), (-0.01, 0.0, 1.63), rot_deg=(0, 8, 0), mat=cloak_mat, bevel=0.05, taper_top=0.82),
        gl.create_box("H2_CowlTip", (0.24, 0.22, 0.22), (-0.24, 0.0, 1.72), rot_deg=(0, 32, 0), mat=cloak_mat, taper_top=0.3),
        gl.create_box("H2_Eyes", (0.07, 0.18, 0.048), (0.20, 0.0, 1.62), mat=visor_mat),
    ]))

    extra_meshes.append(build_bone_mesh("Head", "HeadStyle_3_LongFlowing", [
        gl.create_icosphere("H3_Head", 0.185, (0.04, 0.0, 1.61), scale=(1.02, 0.90, 1.12), subdivisions=2, mat=skin_mat),
        gl.create_box("H3_Eyes", (0.07, 0.18, 0.048), (0.21, 0.0, 1.63), mat=visor_mat),
        gl.create_box("H3_Crown", (0.34, 0.34, 0.16), (0.01, 0.0, 1.77), mat=hair_mat, bevel=0.03),
        gl.create_box("H3_BackHair", (0.22, 0.34, 0.56), (-0.15, 0.0, 1.48), rot_deg=(0, 14, 0), mat=hair_mat, bevel=0.025, taper_top=0.85),
    ]))

    extra_meshes.append(build_bone_mesh("Head", "HeadStyle_4_ShortCrop", [
        gl.create_icosphere("H4_Head", 0.185, (0.04, 0.0, 1.61), scale=(1.02, 0.90, 1.12), subdivisions=2, mat=skin_mat),
        gl.create_box("H4_Eyes", (0.07, 0.18, 0.048), (0.21, 0.0, 1.63), mat=visor_mat),
        gl.create_box("H4_Crop", (0.35, 0.34, 0.16), (0.01, 0.0, 1.76), mat=hair_mat, bevel=0.03),
        gl.create_box("H4_Sides", (0.22, 0.36, 0.14), (-0.06, 0.0, 1.66), mat=hair_mat, bevel=0.02),
    ]))

    # --- 4 Swappable 3D Weapons (bound cleanly to Forearm_R!) ---
    # Weapon 0: Garrison Broadsword (balanced)
    extra_meshes.append(build_bone_mesh("Forearm_R", "Weapon_0_Broadsword", [
        gl.create_cylinder("W0_Grip", 0.035, 0.035, 0.24, (0.32, -0.32, 0.99), rot_deg=(0, 90, 0), segments=6, mat=leather_mat),
        gl.create_icosphere("W0_Pommel", 0.058, (0.18, -0.32, 0.99), subdivisions=1, mat=steel_mat),
        gl.create_box("W0_Guard", (0.08, 0.10, 0.38), (0.44, -0.32, 0.99), mat=armor_mat, bevel=0.015),
        gl.create_box("W0_Blade", (1.02, 0.045, 0.115), (0.97, -0.32, 0.99), mat=steel_mat, bevel=0.012),
        gl.create_box("W0_Fuller", (0.76, 0.055, 0.035), (0.86, -0.32, 0.99), mat=armor_mat),
        gl.create_cylinder("W0_Tip", 0.06, 0.005, 0.24, (1.57, -0.32, 0.99), rot_deg=(0, 90, 0), segments=4, mat=steel_mat),
    ]))

    # Weapon 1: Siege-Cleaver Greatsword (massive heavy iron claymore)
    extra_meshes.append(build_bone_mesh("Forearm_R", "Weapon_1_Greatsword", [
        gl.create_cylinder("W1_Grip", 0.040, 0.040, 0.38, (0.26, -0.32, 0.99), rot_deg=(0, 90, 0), segments=6, mat=leather_mat),
        gl.create_icosphere("W1_Pommel", 0.075, (0.06, -0.32, 0.99), subdivisions=1, mat=bronze_mat),
        gl.create_box("W1_Guard", (0.10, 0.13, 0.56), (0.46, -0.32, 0.99), mat=bronze_mat, bevel=0.02),
        gl.create_box("W1_Blade", (1.52, 0.062, 0.22), (1.25, -0.32, 0.99), mat=steel_mat, bevel=0.016),
        gl.create_box("W1_Ridge", (1.22, 0.074, 0.055), (1.14, -0.32, 0.99), mat=armor_mat),
        gl.create_box("W1_Lugs", (0.14, 0.07, 0.34), (0.74, -0.32, 0.99), mat=steel_mat, bevel=0.01),
        gl.create_cylinder("W1_Tip", 0.115, 0.006, 0.36, (2.15, -0.32, 0.99), rot_deg=(0, 90, 0), segments=4, mat=steel_mat),
    ]))

    # Weapon 2: Rampart Halberd (long-reach gothic poleaxe)
    extra_meshes.append(build_bone_mesh("Forearm_R", "Weapon_2_Halberd", [
        gl.create_cylinder("W2_Shaft", 0.034, 0.034, 2.25, (1.02, -0.32, 0.99), rot_deg=(0, 90, 0), segments=8, mat=leather_mat),
        gl.create_cylinder("W2_ButtCap", 0.044, 0.020, 0.18, (-0.12, -0.32, 0.99), rot_deg=(0, 90, 0), segments=6, mat=bronze_mat),
        gl.create_box("W2_Collar", (0.22, 0.09, 0.10), (1.82, -0.32, 0.99), mat=bronze_mat, bevel=0.015),
        gl.create_box("W2_AxeBlade", (0.44, 0.048, 0.42), (1.92, -0.32, 0.80), mat=steel_mat, bevel=0.014, taper_top=0.74),
        gl.create_box("W2_BackSpike", (0.18, 0.045, 0.24), (1.86, -0.32, 1.15), rot_deg=(0, -24, 0), mat=bronze_mat, taper_top=0.22),
        gl.create_cylinder("W2_SpearTip", 0.068, 0.005, 0.48, (2.34, -0.32, 0.99), rot_deg=(0, 90, 0), segments=4, mat=steel_mat),
    ]))

    # Weapon 3: Ash-Breaker Warhammer (crushing poise-breaker cathedral mace)
    extra_meshes.append(build_bone_mesh("Forearm_R", "Weapon_3_Warhammer", [
        gl.create_cylinder("W3_Shaft", 0.038, 0.038, 1.38, (0.72, -0.32, 0.99), rot_deg=(0, 90, 0), segments=8, mat=leather_mat),
        gl.create_icosphere("W3_Pommel", 0.065, (0.04, -0.32, 0.99), subdivisions=1, mat=bronze_mat),
        gl.create_box("W3_HeadCore", (0.34, 0.24, 0.44), (1.36, -0.32, 0.99), mat=armor_mat, bevel=0.03),
        gl.create_box("W3_HammerFace", (0.38, 0.28, 0.14), (1.36, -0.32, 0.76), mat=steel_mat, bevel=0.02),
        gl.create_box("W3_BackPick", (0.20, 0.12, 0.26), (1.36, -0.32, 1.28), mat=steel_mat, bevel=0.015, taper_top=0.20),
        gl.create_box("W3_CrownBand", (0.36, 0.27, 0.08), (1.36, -0.32, 0.99), mat=bronze_mat, bevel=0.01),
        gl.create_cylinder("W3_TopSpike", 0.055, 0.005, 0.28, (1.64, -0.32, 0.99), rot_deg=(0, 90, 0), segments=4, mat=steel_mat),
    ]))

    # --- Swappable Offhand Kite Shield (bound cleanly to Forearm_L!) ---
    extra_meshes.append(build_bone_mesh("Forearm_L", "Offhand_0_KiteShield", [
        gl.create_box("KiteShieldRim", (0.11, 0.48, 0.78), (0.39, 0.26, 1.02), mat=steel_mat, bevel=0.03, taper_top=1.18),
        gl.create_box("KiteShieldFace", (0.12, 0.40, 0.68), (0.40, 0.26, 1.02), mat=armor_mat, bevel=0.02, taper_top=1.16),
        gl.create_box("ShieldCrossV", (0.04, 0.09, 0.50), (0.46, 0.26, 1.03), mat=cloak_mat),
        gl.create_box("ShieldCrossH", (0.04, 0.30, 0.09), (0.46, 0.26, 1.10), mat=cloak_mat),
        gl.create_icosphere("ShieldBoss", 0.075, (0.47, 0.26, 1.10), scale=(0.6, 1.0, 1.0), subdivisions=1, mat=steel_mat),
    ]))

    # --- 20 Isolated 30 FPS Animations (5 Idle Variants + Core + Plunge + Riposte) ---
    gl.add_action_nla(arm_obj, "Idle", {
        1: {"Pelvis": {"loc": (0, 0, 0)}, "Spine": {"rot": (4, 0, 0)}, "Arm_R": {"rot": (-12, 0, 0)}, "Forearm_R": {"rot": (18, 0, 0)}, "Arm_L": {"rot": (-18, 0, 0)}, "Cloak": {"rot": (6, 0, 0)}},
        20: {"Pelvis": {"loc": (0, -0.025, 0)}, "Spine": {"rot": (7, 0, 0)}, "Arm_R": {"rot": (-8, 0, 0)}, "Forearm_R": {"rot": (22, 0, 0)}, "Arm_L": {"rot": (-22, 0, 0)}, "Cloak": {"rot": (12, 0, 0)}},
        40: {"Pelvis": {"loc": (0, 0, 0)}, "Spine": {"rot": (4, 0, 0)}, "Arm_R": {"rot": (-12, 0, 0)}, "Forearm_R": {"rot": (18, 0, 0)}, "Arm_L": {"rot": (-18, 0, 0)}, "Cloak": {"rot": (6, 0, 0)}},
    }, 40)

    gl.add_action_nla(arm_obj, "Idle_LookAround", {
        1: {"Spine": {"rot": (4, 0, 0)}, "Head": {"rot": (0, 0, 0)}, "Arm_R": {"rot": (-12, 0, 0)}, "Forearm_R": {"rot": (18, 0, 0)}, "Cloak": {"rot": (6, 0, 0)}},
        14: {"Spine": {"rot": (3, 12, 0)}, "Head": {"rot": (-4, 28, 0)}, "Arm_R": {"rot": (-16, 0, 0)}, "Forearm_R": {"rot": (14, 0, 0)}, "Cloak": {"rot": (10, 0, 0)}},
        28: {"Spine": {"rot": (5, 0, 0)}, "Head": {"rot": (2, 0, 0)}, "Arm_R": {"rot": (-10, 0, 0)}, "Forearm_R": {"rot": (20, 0, 0)}, "Cloak": {"rot": (7, 0, 0)}},
        42: {"Spine": {"rot": (3, -14, 0)}, "Head": {"rot": (-4, -30, 0)}, "Arm_L": {"rot": (-26, 0, 0)}, "Cloak": {"rot": (11, 0, 0)}},
        56: {"Spine": {"rot": (4, 0, 0)}, "Head": {"rot": (0, 0, 0)}, "Arm_R": {"rot": (-12, 0, 0)}, "Forearm_R": {"rot": (18, 0, 0)}, "Cloak": {"rot": (6, 0, 0)}},
    }, 56)

    gl.add_action_nla(arm_obj, "Idle_WeaponFlourish", {
        1: {"Spine": {"rot": (4, 0, 0)}, "Arm_R": {"rot": (-12, 0, 0)}, "Forearm_R": {"rot": (18, 0, 0)}, "Cloak": {"rot": (6, 0, 0)}},
        14: {"Spine": {"rot": (-4, -6, 0)}, "Head": {"rot": (-8, -8, 0)}, "Arm_R": {"rot": (-56, 0, 0)}, "Forearm_R": {"rot": (-24, 0, 0)}, "Cloak": {"rot": (14, 0, 0)}},
        26: {"Spine": {"rot": (-2, 4, 0)}, "Head": {"rot": (-4, 6, 0)}, "Arm_R": {"rot": (-44, 0, 14)}, "Forearm_R": {"rot": (-14, 0, -22)}, "Cloak": {"rot": (10, 0, 0)}},
        38: {"Spine": {"rot": (6, 0, 0)}, "Head": {"rot": (2, 0, 0)}, "Arm_R": {"rot": (-18, 0, 0)}, "Forearm_R": {"rot": (24, 0, 0)}, "Cloak": {"rot": (8, 0, 0)}},
        52: {"Spine": {"rot": (4, 0, 0)}, "Head": {"rot": (0, 0, 0)}, "Arm_R": {"rot": (-12, 0, 0)}, "Forearm_R": {"rot": (18, 0, 0)}, "Cloak": {"rot": (6, 0, 0)}},
    }, 52)

    gl.add_action_nla(arm_obj, "Idle_BreatheHeavy", {
        1: {"Pelvis": {"loc": (0, 0, 0)}, "Spine": {"rot": (6, 0, 0)}, "Head": {"rot": (6, 0, 0)}, "Arm_R": {"rot": (-6, 0, 0)}, "Arm_L": {"rot": (-14, 0, 0)}, "Cloak": {"rot": (5, 0, 0)}},
        18: {"Pelvis": {"loc": (0, -0.05, 0)}, "Spine": {"rot": (14, 0, 0)}, "Head": {"rot": (14, 0, 0)}, "Arm_R": {"rot": (4, 0, 0)}, "Forearm_R": {"rot": (28, 0, 0)}, "Arm_L": {"rot": (-8, 0, 0)}, "Cloak": {"rot": (15, 0, 0)}},
        34: {"Pelvis": {"loc": (0, 0.015, 0)}, "Spine": {"rot": (1, 0, 0)}, "Head": {"rot": (-4, 0, 0)}, "Arm_R": {"rot": (-16, 0, 0)}, "Forearm_R": {"rot": (14, 0, 0)}, "Arm_L": {"rot": (-22, 0, 0)}, "Cloak": {"rot": (8, 0, 0)}},
        48: {"Pelvis": {"loc": (0, 0, 0)}, "Spine": {"rot": (6, 0, 0)}, "Head": {"rot": (6, 0, 0)}, "Arm_R": {"rot": (-6, 0, 0)}, "Arm_L": {"rot": (-14, 0, 0)}, "Cloak": {"rot": (5, 0, 0)}},
    }, 48)

    gl.add_action_nla(arm_obj, "Idle_TwoHand", {
        1: {"Pelvis": {"loc": (0, -0.02, 0)}, "Spine": {"rot": (8, -10, 0)}, "Arm_R": {"rot": (-32, 0, 14)}, "Forearm_R": {"rot": (-10, 0, 0)}, "Arm_L": {"rot": (-38, 0, -28)}, "Forearm_L": {"rot": (-16, 0, -20)}, "Cloak": {"rot": (8, 0, 0)}},
        22: {"Pelvis": {"loc": (0, -0.045, 0)}, "Spine": {"rot": (12, -10, 0)}, "Arm_R": {"rot": (-26, 0, 14)}, "Forearm_R": {"rot": (-4, 0, 0)}, "Arm_L": {"rot": (-32, 0, -28)}, "Forearm_L": {"rot": (-12, 0, -20)}, "Cloak": {"rot": (14, 0, 0)}},
        44: {"Pelvis": {"loc": (0, -0.02, 0)}, "Spine": {"rot": (8, -10, 0)}, "Arm_R": {"rot": (-32, 0, 14)}, "Forearm_R": {"rot": (-10, 0, 0)}, "Arm_L": {"rot": (-38, 0, -28)}, "Forearm_L": {"rot": (-16, 0, -20)}, "Cloak": {"rot": (8, 0, 0)}},
    }, 44)

    gl.add_action_nla(arm_obj, "Run", {
        1: {"Pelvis": {"loc": (0, 0.04, 0)}, "Spine": {"rot": (14, 0, 0)}, "Thigh_R": {"rot": (-42, 0, 0)}, "Shin_R": {"rot": (22, 0, 0)}, "Thigh_L": {"rot": (36, 0, 0)}, "Shin_L": {"rot": (40, 0, 0)}, "Arm_R": {"rot": (28, 0, 0)}, "Forearm_R": {"rot": (20, 0, 0)}, "Arm_L": {"rot": (-32, 0, 0)}, "Cloak": {"rot": (34, 0, 0)}},
        7: {"Pelvis": {"loc": (0, -0.03, 0)}, "Spine": {"rot": (11, 0, 0)}, "Thigh_R": {"rot": (0, 0, 0)}, "Shin_R": {"rot": (10, 0, 0)}, "Thigh_L": {"rot": (0, 0, 0)}, "Shin_L": {"rot": (55, 0, 0)}, "Arm_R": {"rot": (5, 0, 0)}, "Forearm_R": {"rot": (24, 0, 0)}, "Arm_L": {"rot": (-14, 0, 0)}, "Cloak": {"rot": (24, 0, 0)}},
        13: {"Pelvis": {"loc": (0, 0.04, 0)}, "Spine": {"rot": (14, 0, 0)}, "Thigh_R": {"rot": (36, 0, 0)}, "Shin_R": {"rot": (40, 0, 0)}, "Thigh_L": {"rot": (-42, 0, 0)}, "Shin_L": {"rot": (22, 0, 0)}, "Arm_R": {"rot": (-22, 0, 0)}, "Forearm_R": {"rot": (16, 0, 0)}, "Arm_L": {"rot": (14, 0, 0)}, "Cloak": {"rot": (38, 0, 0)}},
        19: {"Pelvis": {"loc": (0, -0.03, 0)}, "Spine": {"rot": (11, 0, 0)}, "Thigh_R": {"rot": (0, 0, 0)}, "Shin_R": {"rot": (55, 0, 0)}, "Thigh_L": {"rot": (0, 0, 0)}, "Shin_L": {"rot": (10, 0, 0)}, "Arm_R": {"rot": (8, 0, 0)}, "Forearm_R": {"rot": (22, 0, 0)}, "Arm_L": {"rot": (-12, 0, 0)}, "Cloak": {"rot": (26, 0, 0)}},
        24: {"Pelvis": {"loc": (0, 0.04, 0)}, "Spine": {"rot": (14, 0, 0)}, "Thigh_R": {"rot": (-42, 0, 0)}, "Shin_R": {"rot": (22, 0, 0)}, "Thigh_L": {"rot": (36, 0, 0)}, "Shin_L": {"rot": (40, 0, 0)}, "Arm_R": {"rot": (28, 0, 0)}, "Forearm_R": {"rot": (20, 0, 0)}, "Arm_L": {"rot": (-32, 0, 0)}, "Cloak": {"rot": (34, 0, 0)}},
    }, 24)

    gl.add_action_nla(arm_obj, "Jump", {
        1: {"Spine": {"rot": (10, 0, 0)}, "Thigh_R": {"rot": (-48, 0, 0)}, "Shin_R": {"rot": (65, 0, 0)}, "Thigh_L": {"rot": (-24, 0, 0)}, "Shin_L": {"rot": (45, 0, 0)}, "Arm_R": {"rot": (-35, 0, 0)}, "Forearm_R": {"rot": (-22, 0, 0)}, "Arm_L": {"rot": (-40, 0, 0)}, "Cloak": {"rot": (48, 0, 0)}},
        14: {"Spine": {"rot": (14, 0, 0)}, "Thigh_R": {"rot": (-36, 0, 0)}, "Shin_R": {"rot": (52, 0, 0)}, "Thigh_L": {"rot": (-18, 0, 0)}, "Shin_L": {"rot": (36, 0, 0)}, "Arm_R": {"rot": (-25, 0, 0)}, "Forearm_R": {"rot": (-12, 0, 0)}, "Arm_L": {"rot": (-32, 0, 0)}, "Cloak": {"rot": (56, 0, 0)}},
    }, 14)

    gl.add_action_nla(arm_obj, "Roll", {
        1: {"Pelvis": {"rot": (0, 0, 0), "loc": (0, -0.25, 0)}, "Spine": {"rot": (42, 0, 0)}, "Thigh_R": {"rot": (-70, 0, 0)}, "Shin_R": {"rot": (95, 0, 0)}, "Thigh_L": {"rot": (-70, 0, 0)}, "Shin_L": {"rot": (95, 0, 0)}},
        5: {"Pelvis": {"rot": (120, 0, 0), "loc": (0, -0.40, 0)}, "Spine": {"rot": (48, 0, 0)}, "Thigh_R": {"rot": (-80, 0, 0)}, "Shin_R": {"rot": (105, 0, 0)}, "Thigh_L": {"rot": (-80, 0, 0)}, "Shin_L": {"rot": (105, 0, 0)}},
        9: {"Pelvis": {"rot": (240, 0, 0), "loc": (0, -0.35, 0)}, "Spine": {"rot": (45, 0, 0)}, "Thigh_R": {"rot": (-75, 0, 0)}, "Shin_R": {"rot": (95, 0, 0)}, "Thigh_L": {"rot": (-75, 0, 0)}, "Shin_L": {"rot": (95, 0, 0)}},
        13: {"Pelvis": {"rot": (360, 0, 0), "loc": (0, 0, 0)}, "Spine": {"rot": (8, 0, 0)}, "Thigh_R": {"rot": (0, 0, 0)}, "Shin_R": {"rot": (0, 0, 0)}, "Thigh_L": {"rot": (0, 0, 0)}, "Shin_L": {"rot": (0, 0, 0)}},
    }, 13)

    gl.add_action_nla(arm_obj, "Windup", {
        1: {"Spine": {"rot": (-12, 0, 0)}, "Arm_R": {"rot": (-135, 0, 0)}, "Forearm_R": {"rot": (-35, 0, 0)}, "Arm_L": {"rot": (-18, 0, 0)}, "Cloak": {"rot": (15, 0, 0)}},
        10: {"Spine": {"rot": (-18, 0, 0)}, "Arm_R": {"rot": (-155, 0, 0)}, "Forearm_R": {"rot": (-45, 0, 0)}, "Arm_L": {"rot": (-12, 0, 0)}, "Cloak": {"rot": (22, 0, 0)}},
    }, 10)

    gl.add_action_nla(arm_obj, "AttackLight1", {
        1: {"Spine": {"rot": (-14, 0, 0)}, "Arm_R": {"rot": (-140, 0, 0)}, "Forearm_R": {"rot": (-35, 0, 0)}, "Cloak": {"rot": (20, 0, 0)}},
        5: {"Spine": {"rot": (22, 0, 0)}, "Arm_R": {"rot": (-25, 0, 0)}, "Forearm_R": {"rot": (45, 0, 0)}, "Thigh_R": {"rot": (-24, 0, 0)}, "Cloak": {"rot": (36, 0, 0)}},
        12: {"Spine": {"rot": (14, 0, 0)}, "Arm_R": {"rot": (-10, 0, 0)}, "Forearm_R": {"rot": (52, 0, 0)}, "Thigh_R": {"rot": (-16, 0, 0)}, "Cloak": {"rot": (22, 0, 0)}},
    }, 12)

    gl.add_action_nla(arm_obj, "AttackLight2", {
        1: {"Spine": {"rot": (18, 0, 0)}, "Arm_R": {"rot": (10, 0, 0)}, "Forearm_R": {"rot": (55, 0, 0)}, "Cloak": {"rot": (24, 0, 0)}},
        5: {"Spine": {"rot": (-8, 0, 0)}, "Arm_R": {"rot": (-118, 0, 0)}, "Forearm_R": {"rot": (-45, 0, 0)}, "Thigh_L": {"rot": (-22, 0, 0)}, "Cloak": {"rot": (34, 0, 0)}},
        12: {"Spine": {"rot": (4, 0, 0)}, "Arm_R": {"rot": (-95, 0, 0)}, "Forearm_R": {"rot": (-25, 0, 0)}, "Cloak": {"rot": (16, 0, 0)}},
    }, 12)

    gl.add_action_nla(arm_obj, "AttackHeavy", {
        1: {"Spine": {"rot": (-22, 0, 0)}, "Arm_R": {"rot": (-168, 0, 0)}, "Forearm_R": {"rot": (-48, 0, 0)}, "Arm_L": {"rot": (-45, 0, 0)}, "Cloak": {"rot": (28, 0, 0)}},
        6: {"Pelvis": {"loc": (0, -0.08, 0)}, "Spine": {"rot": (34, 0, 0)}, "Arm_R": {"rot": (-12, 0, 0)}, "Forearm_R": {"rot": (65, 0, 0)}, "Thigh_R": {"rot": (-34, 0, 0)}, "Shin_R": {"rot": (32, 0, 0)}, "Cloak": {"rot": (48, 0, 0)}},
        16: {"Pelvis": {"loc": (0, -0.06, 0)}, "Spine": {"rot": (26, 0, 0)}, "Arm_R": {"rot": (-5, 0, 0)}, "Forearm_R": {"rot": (60, 0, 0)}, "Thigh_R": {"rot": (-24, 0, 0)}, "Cloak": {"rot": (26, 0, 0)}},
    }, 16)

    gl.add_action_nla(arm_obj, "AttackPlunge", {
        1: {"Spine": {"rot": (18, 0, 0)}, "Arm_R": {"rot": (-160, 0, 0)}, "Forearm_R": {"rot": (-30, 0, 0)}, "Arm_L": {"rot": (-95, 0, 0)}, "Thigh_R": {"rot": (-35, 0, 0)}, "Cloak": {"rot": (65, 0, 0)}},
        8: {"Pelvis": {"loc": (0, -0.14, 0)}, "Spine": {"rot": (38, 0, 0)}, "Arm_R": {"rot": (18, 0, 0)}, "Forearm_R": {"rot": (72, 0, 0)}, "Arm_L": {"rot": (14, 0, 0)}, "Cloak": {"rot": (58, 0, 0)}},
        16: {"Pelvis": {"loc": (0, -0.16, 0)}, "Spine": {"rot": (32, 0, 0)}, "Arm_R": {"rot": (14, 0, 0)}, "Forearm_R": {"rot": (68, 0, 0)}, "Cloak": {"rot": (34, 0, 0)}},
    }, 16)

    gl.add_action_nla(arm_obj, "AttackRiposte", {
        1: {"Pelvis": {"loc": (0, -0.06, 0)}, "Spine": {"rot": (-16, -24, 0)}, "Arm_R": {"rot": (28, 0, 0)}, "Forearm_R": {"rot": (-40, 0, 0)}, "Arm_L": {"rot": (-32, 0, 0)}, "Cloak": {"rot": (18, 0, 0)}},
        6: {"Pelvis": {"loc": (0, -0.10, 0)}, "Spine": {"rot": (28, 22, 0)}, "Arm_R": {"rot": (-78, 0, 0)}, "Forearm_R": {"rot": (12, 0, 0)}, "Thigh_R": {"rot": (-42, 0, 0)}, "Shin_R": {"rot": (42, 0, 0)}, "Cloak": {"rot": (52, 0, 0)}},
        12: {"Pelvis": {"loc": (0, -0.06, 0)}, "Spine": {"rot": (18, 12, 0)}, "Arm_R": {"rot": (-110, 0, 0)}, "Forearm_R": {"rot": (-18, 0, 0)}, "Cloak": {"rot": (40, 0, 0)}},
        18: {"Pelvis": {"loc": (0, 0, 0)}, "Spine": {"rot": (6, 0, 0)}, "Arm_R": {"rot": (-12, 0, 0)}, "Forearm_R": {"rot": (18, 0, 0)}, "Cloak": {"rot": (12, 0, 0)}},
    }, 18)

    gl.add_action_nla(arm_obj, "Block", {
        1: {"Pelvis": {"loc": (0, -0.06, 0)}, "Spine": {"rot": (10, 0, 0)}, "Arm_L": {"rot": (-62, 0, 0)}, "Forearm_L": {"rot": (-18, 0, 0)}, "Arm_R": {"rot": (12, 0, 0)}, "Forearm_R": {"rot": (-32, 0, 0)}},
        12: {"Pelvis": {"loc": (0, -0.06, 0)}, "Spine": {"rot": (10, 0, 0)}, "Arm_L": {"rot": (-62, 0, 0)}, "Forearm_L": {"rot": (-18, 0, 0)}, "Arm_R": {"rot": (12, 0, 0)}, "Forearm_R": {"rot": (-32, 0, 0)}},
    }, 12)

    gl.add_action_nla(arm_obj, "Parry", {
        1: {"Spine": {"rot": (14, 0, 0)}, "Arm_L": {"rot": (-55, 0, 0)}, "Forearm_L": {"rot": (-10, 0, 0)}},
        4: {"Spine": {"rot": (-10, 0, 0)}, "Arm_L": {"rot": (-115, 0, 0)}, "Forearm_L": {"rot": (-42, 0, 0)}, "Arm_R": {"rot": (24, 0, 0)}},
        11: {"Spine": {"rot": (6, 0, 0)}, "Arm_L": {"rot": (-68, 0, 0)}, "Forearm_L": {"rot": (-18, 0, 0)}},
    }, 11)

    gl.add_action_nla(arm_obj, "Heal", {
        1: {"Pelvis": {"loc": (0, -0.06, 0)}, "Head": {"rot": (-16, 0, 0)}, "Arm_L": {"rot": (-95, 0, 0)}, "Forearm_L": {"rot": (-45, 0, 0)}},
        10: {"Pelvis": {"loc": (0, -0.08, 0)}, "Head": {"rot": (-24, 0, 0)}, "Arm_L": {"rot": (-105, 0, 0)}, "Forearm_L": {"rot": (-55, 0, 0)}},
        18: {"Pelvis": {"loc": (0, 0, 0)}, "Head": {"rot": (0, 0, 0)}, "Arm_L": {"rot": (-20, 0, 0)}, "Forearm_L": {"rot": (0, 0, 0)}},
    }, 18)

    gl.add_action_nla(arm_obj, "Hurt", {
        1: {"Spine": {"rot": (-26, 0, 0)}, "Head": {"rot": (-20, 0, 0)}, "Arm_R": {"rot": (24, 0, 0)}, "Arm_L": {"rot": (-32, 0, 0)}, "Cloak": {"rot": (-14, 0, 0)}},
        10: {"Spine": {"rot": (-6, 0, 0)}, "Head": {"rot": (-4, 0, 0)}, "Arm_R": {"rot": (0, 0, 0)}, "Arm_L": {"rot": (-15, 0, 0)}},
    }, 10)

    gl.add_action_nla(arm_obj, "Staggered", {
        1: {"Pelvis": {"loc": (0, -0.14, 0)}, "Spine": {"rot": (-22, 0, 0)}, "Head": {"rot": (22, 0, 0)}, "Arm_R": {"rot": (18, 0, 0)}, "Forearm_R": {"rot": (45, 0, 0)}, "Arm_L": {"rot": (12, 0, 0)}},
        18: {"Pelvis": {"loc": (0, -0.18, 0)}, "Spine": {"rot": (-18, 0, 0)}, "Head": {"rot": (28, 0, 0)}, "Arm_R": {"rot": (24, 0, 0)}, "Forearm_R": {"rot": (50, 0, 0)}, "Arm_L": {"rot": (16, 0, 0)}},
    }, 18)

    gl.add_action_nla(arm_obj, "Death", {
        1: {"Pelvis": {"rot": (0, 0, 0), "loc": (0, 0, 0)}, "Spine": {"rot": (-18, 0, 0)}},
        10: {"Pelvis": {"rot": (-48, 0, 0), "loc": (0, -0.38, 0)}, "Spine": {"rot": (-22, 0, 0)}, "Arm_R": {"rot": (-45, 0, 0)}, "Arm_L": {"rot": (-40, 0, 0)}},
        22: {"Pelvis": {"rot": (-88, 0, 0), "loc": (0, -0.72, 0)}, "Spine": {"rot": (-6, 0, 0)}, "Arm_R": {"rot": (-20, 0, 0)}, "Arm_L": {"rot": (-25, 0, 0)}},
    }, 22)

    blend_path = os.path.join(PROJECT_ROOT, "blender", "hero.blend")
    glb_path = os.path.join(PROJECT_ROOT, "assets", "models", "hero.glb")
    gl.save_and_export(blend_path, glb_path, [arm_obj, body_mesh] + extra_meshes)


if __name__ == "__main__":
    build_hero()
