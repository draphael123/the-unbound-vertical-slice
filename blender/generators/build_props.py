"""Generates modular dark-gothic Blender environment props for LevelBuilder:
- gothic_pillar.blend -> assets/models/gothic_pillar.glb (carved vaulted stone column + pointed ribs)
- barricade.blend     -> assets/models/barricade.glb     (war-torn spiked timber siege barricade + tattered banner)
"""

import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import gothic_lib as gl

PROJECT_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))


def build_gothic_pillar():
    gl.clear_scene()
    stone = gl.make_mat("Mat_GothicStone", (0.17, 0.18, 0.22, 1.0), metallic=0.05, roughness=0.92)
    dark_stone = gl.make_mat("Mat_DarkStone", (0.10, 0.11, 0.14, 1.0), metallic=0.05, roughness=0.96)
    trim = gl.make_mat("Mat_StoneTrim", (0.26, 0.25, 0.26, 1.0), metallic=0.08, roughness=0.86)
    iron = gl.make_mat("Mat_DarkArmor", (0.16, 0.17, 0.20, 1.0), metallic=0.75, roughness=0.45)

    parts = [
        # Heavy stepped stone plinth
        gl.create_box("PlinthBase", (1.65, 1.55, 0.45), (0.0, 0.0, 0.225), mat=dark_stone, bevel=0.04),
        gl.create_box("PlinthStep", (1.35, 1.28, 0.40), (0.0, 0.0, 0.65), mat=stone, bevel=0.04, taper_top=0.90),
        # Fluted central shaft + corner buttress ribs
        gl.create_box("MainShaft", (0.96, 0.96, 11.4), (0.0, 0.0, 6.55), mat=dark_stone, bevel=0.05),
        gl.create_box("FrontRib", (0.36, 1.14, 11.2), (0.0, 0.0, 6.45), mat=stone, bevel=0.03),
        gl.create_box("SideRib", (1.14, 0.36, 11.2), (0.0, 0.0, 6.45), mat=stone, bevel=0.03),
        # Mid-height Gothic collar & iron strap
        gl.create_box("MidCollar", (1.42, 1.36, 0.44), (0.0, 0.0, 4.15), mat=trim, bevel=0.04),
        gl.create_box("IronBand", (1.22, 1.22, 0.14), (0.0, 0.0, 4.55), mat=iron, bevel=0.015),
        # Upper vaulted capital + Gothic arch springs fanning left & right
        gl.create_box("Capital", (1.68, 1.48, 0.56), (0.0, 0.0, 11.95), mat=trim, bevel=0.05, taper_top=1.18),
        gl.create_box("ArchSpringL", (2.4, 0.52, 0.38), (-1.45, 0.0, 12.65), rot_deg=(0, -28, 0), mat=stone, bevel=0.03),
        gl.create_box("ArchSpringR", (2.4, 0.52, 0.38), (1.45, 0.0, 12.65), rot_deg=(0, 28, 0), mat=stone, bevel=0.03),
    ]

    gl.apply_transforms(parts)
    mesh = gl.join_objects(parts, "GothicPillar")
    gl.save_and_export(
        os.path.join(PROJECT_ROOT, "blender", "gothic_pillar.blend"),
        os.path.join(PROJECT_ROOT, "assets", "models", "gothic_pillar.glb"),
        [mesh],
    )


def build_barricade():
    gl.clear_scene()
    wood = gl.make_mat("Mat_SplinterWood", (0.22, 0.15, 0.10, 1.0), metallic=0.0, roughness=0.92)
    iron = gl.make_mat("Mat_DarkArmor", (0.18, 0.19, 0.22, 1.0), metallic=0.80, roughness=0.42)
    cloth = gl.make_mat("Mat_CrimsonCloak", (0.36, 0.10, 0.12, 1.0), metallic=0.0, roughness=0.94)

    parts = [
        # Heavy timber crossbar
        gl.create_box("CrossBeam", (2.25, 0.24, 0.24), (0.0, 0.0, 0.62), mat=wood, bevel=0.02),
        # Iron bindings
        gl.create_box("IronStrapL", (0.14, 0.28, 0.28), (-0.65, 0.0, 0.62), mat=iron, bevel=0.01),
        gl.create_box("IronStrapR", (0.14, 0.28, 0.28), (0.65, 0.0, 0.62), mat=iron, bevel=0.01),
        # Sharpened cheval-de-frise defense stakes
        gl.create_cylinder("Stake1", 0.075, 0.01, 1.75, (-0.70, 0.0, 0.68), rot_deg=(38, 12, 0), segments=6, mat=wood),
        gl.create_cylinder("Stake2", 0.075, 0.01, 1.75, (-0.70, 0.0, 0.68), rot_deg=(-38, -8, 0), segments=6, mat=wood),
        gl.create_cylinder("Stake3", 0.075, 0.01, 1.75, (0.0, 0.0, 0.68), rot_deg=(42, -6, 0), segments=6, mat=wood),
        gl.create_cylinder("Stake4", 0.075, 0.01, 1.75, (0.0, 0.0, 0.68), rot_deg=(-36, 10, 0), segments=6, mat=wood),
        gl.create_cylinder("Stake5", 0.075, 0.01, 1.75, (0.70, 0.0, 0.68), rot_deg=(38, -10, 0), segments=6, mat=wood),
        gl.create_cylinder("Stake6", 0.075, 0.01, 1.75, (0.70, 0.0, 0.68), rot_deg=(-40, 8, 0), segments=6, mat=wood),
        # Broken garrison standard pole & tattered war-cloth
        gl.create_cylinder("BannerPole", 0.035, 0.025, 2.35, (-0.98, 0.14, 1.15), rot_deg=(0, -10, 0), segments=6, mat=iron),
        gl.create_box("TornStandard", (0.58, 0.03, 0.85), (-0.76, 0.15, 1.74), rot_deg=(0, -10, 0), mat=cloth, taper_top=0.88),
    ]

    gl.apply_transforms(parts)
    mesh = gl.join_objects(parts, "WarBarricade")
    gl.save_and_export(
        os.path.join(PROJECT_ROOT, "blender", "barricade.blend"),
        os.path.join(PROJECT_ROOT, "assets", "models", "barricade.glb"),
        [mesh],
    )


def build_loot_chest():
    gl.clear_scene()
    wood = gl.make_mat("Mat_ChestWood", (0.20, 0.13, 0.09, 1.0), metallic=0.05, roughness=0.88)
    iron = gl.make_mat("Mat_ChestIron", (0.19, 0.21, 0.25, 1.0), metallic=0.82, roughness=0.38)
    gold = gl.make_mat("Mat_ChestGold", (0.86, 0.68, 0.28, 1.0), metallic=0.88, roughness=0.28)

    base_parts = [
        gl.create_box("ChestBody", (0.96, 0.58, 0.46), (0.0, 0.0, 0.23), mat=wood, bevel=0.025),
        gl.create_box("BandL", (0.09, 0.62, 0.48), (-0.34, 0.0, 0.24), mat=iron, bevel=0.01),
        gl.create_box("BandR", (0.09, 0.62, 0.48), (0.34, 0.0, 0.24), mat=iron, bevel=0.01),
        gl.create_box("LockPlate", (0.18, 0.06, 0.16), (0.0, -0.30, 0.34), mat=gold, bevel=0.01),
    ]
    gl.apply_transforms(base_parts)
    base_mesh = gl.join_objects(base_parts, "ChestBase")

    lid_parts = [
        gl.create_box("LidTop", (1.00, 0.62, 0.22), (0.0, 0.0, 0.56), mat=wood, bevel=0.04, taper_top=0.84),
        gl.create_box("LidBandL", (0.09, 0.65, 0.24), (-0.34, 0.0, 0.56), mat=iron, bevel=0.01, taper_top=0.84),
        gl.create_box("LidBandR", (0.09, 0.65, 0.24), (0.34, 0.0, 0.56), mat=iron, bevel=0.01, taper_top=0.84),
        gl.create_box("LidClasp", (0.14, 0.06, 0.12), (0.0, -0.32, 0.49), mat=gold, bevel=0.01),
    ]
    gl.apply_transforms(lid_parts)
    lid_mesh = gl.join_objects(lid_parts, "ChestLid")

    gl.save_and_export(
        os.path.join(PROJECT_ROOT, "blender", "loot_chest.blend"),
        os.path.join(PROJECT_ROOT, "assets", "models", "loot_chest.glb"),
        [base_mesh, lid_mesh],
    )


if __name__ == "__main__":
    build_gothic_pillar()
    build_barricade()
    build_loot_chest()

