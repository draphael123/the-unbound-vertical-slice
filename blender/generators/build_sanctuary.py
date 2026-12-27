"""Generates the stylized dark-gothic Watch-Holdout (sanctuary.blend + assets/models/sanctuary.glb)."""

import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import gothic_lib as gl

PROJECT_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))


def build_sanctuary():
    gl.clear_scene()

    stone_mat = gl.make_mat("Mat_GothicStone", (0.21, 0.22, 0.26, 1.0), metallic=0.05, roughness=0.92)
    dark_stone = gl.make_mat("Mat_DarkStone", (0.12, 0.13, 0.16, 1.0), metallic=0.05, roughness=0.95)
    iron_mat = gl.make_mat("Mat_DarkArmor", (0.19, 0.21, 0.25, 1.0), metallic=0.78, roughness=0.40)
    bronze_mat = gl.make_mat("Mat_SiegeBronze", (0.64, 0.49, 0.24, 1.0), metallic=0.72, roughness=0.38)
    banner_mat = gl.make_mat("Mat_CrimsonCloak", (0.38, 0.10, 0.12, 1.0), metallic=0.0, roughness=0.92)
    ember_mat = gl.make_mat(
        "Mat_TorchEmber",
        (1.0, 0.72, 0.28, 1.0),
        metallic=0.0,
        roughness=0.2,
        emission=(1.0, 0.56, 0.14, 1.0),
        emission_strength=3.2,
    )

    parts = []

    # Stepped octagonal/tiered Watch-Holdout dais (feet at Z=0, slightly behind Z=0 gameplay plane at Y=+0.55)
    parts.append(gl.create_box("BaseStep1", (2.20, 1.30, 0.18), (0.0, 0.45, 0.09), mat=dark_stone, bevel=0.03))
    parts.append(gl.create_box("BaseStep2", (1.72, 1.02, 0.18), (0.0, 0.48, 0.27), mat=stone_mat, bevel=0.03))

    # Central stone plinth
    parts.append(gl.create_box("Plinth", (1.05, 0.76, 0.72), (0.0, 0.52, 0.72), mat=stone_mat, bevel=0.04, taper_top=0.88))
    parts.append(gl.create_box("PlinthCap", (1.16, 0.84, 0.12), (0.0, 0.52, 1.12), mat=dark_stone, bevel=0.02))

    # Iron & bronze war-brazier bowl
    parts.append(gl.create_cylinder("BrazierStem", 0.20, 0.14, 0.22, (0.0, 0.52, 1.28), segments=8, mat=iron_mat))
    parts.append(gl.create_cylinder("BrazierBowl", 0.24, 0.46, 0.34, (0.0, 0.52, 1.54), segments=8, mat=bronze_mat))
    parts.append(gl.create_cylinder("BrazierRim", 0.48, 0.48, 0.07, (0.0, 0.52, 1.71), segments=8, mat=iron_mat))

    # Glowing hearth coals & flame core
    parts.append(gl.create_icosphere("FlameCore", 0.23, (0.0, 0.52, 1.84), scale=(1.0, 0.9, 1.35), subdivisions=1, mat=ember_mat))
    parts.append(gl.create_icosphere("FlameTip", 0.12, (0.04, 0.50, 2.12), scale=(0.8, 0.8, 1.6), subdivisions=1, mat=ember_mat))

    # Tall Gothic War-Stele & Arch behind the brazier (creates strong Watch-Holdout silhouette!)
    parts.append(gl.create_box("LeftPillar", (0.24, 0.26, 2.25), (-0.72, 0.88, 1.22), mat=dark_stone, bevel=0.02))
    parts.append(gl.create_box("RightPillar", (0.24, 0.26, 2.25), (0.72, 0.88, 1.22), mat=dark_stone, bevel=0.02))
    parts.append(gl.create_box("ArchLeft", (0.78, 0.28, 0.22), (-0.36, 0.88, 2.48), rot_deg=(0, -32, 0), mat=stone_mat, bevel=0.02))
    parts.append(gl.create_box("ArchRight", (0.78, 0.28, 0.22), (0.36, 0.88, 2.48), rot_deg=(0, 32, 0), mat=stone_mat, bevel=0.02))
    parts.append(gl.create_box("FinialSpire", (0.14, 0.14, 0.58), (0.0, 0.88, 2.86), mat=iron_mat, taper_top=0.15))

    # Tattered garrison war-banner hanging from the arch
    parts.append(gl.create_box("BannerRod", (1.20, 0.06, 0.06), (0.0, 0.80, 2.20), mat=iron_mat))
    parts.append(gl.create_box("BannerCloth", (0.68, 0.04, 1.05), (0.0, 0.82, 1.64), mat=banner_mat, taper_top=0.92))

    # Crossed iron spears & war-shield propped beside the hearth (garrison atmosphere!)
    parts.append(gl.create_cylinder("Spear1", 0.03, 0.03, 2.15, (-0.98, 0.60, 1.08), rot_deg=(0, 12, 0), segments=6, mat=iron_mat))
    parts.append(gl.create_cylinder("Spear2", 0.03, 0.03, 2.05, (0.96, 0.62, 1.04), rot_deg=(0, -14, 0), segments=6, mat=iron_mat))
    parts.append(gl.create_box("ProppedShield", (0.42, 0.09, 0.68), (0.86, 0.36, 0.52), rot_deg=(12, -16, -24), mat=iron_mat, bevel=0.02, taper_top=1.18))

    gl.apply_transforms(parts)
    sanctuary_mesh = gl.join_objects(parts, "WatchHoldout")

    blend_path = os.path.join(PROJECT_ROOT, "blender", "sanctuary.blend")
    glb_path = os.path.join(PROJECT_ROOT, "assets", "models", "sanctuary.glb")
    gl.save_and_export(blend_path, glb_path, [sanctuary_mesh])


if __name__ == "__main__":
    build_sanctuary()
