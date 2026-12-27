# Blender -> Godot 4 Workflow Guide (2.5D Dark Gothic)

This guide is written for beginners to both Blender and Godot. Follow these conventions once, and every `.glb` you export will drop straight into the vertical slice with zero rotation, scale, or animation headaches.

---

## 1. The Golden Rule of 2.5D Orientation

When you export **glTF 2.0 (`.glb`)** with **+Y Up** enabled (the default):

| Blender Axis | Godot Axis | Meaning in Our Game |
| :--- | :--- | :--- |
| **`+X` (Right)** | **`+X` (Right)** | Character facing direction (default) |
| **`+Z` (Up)** | **`+Y` (Up)** | Height (feet stand on `Z = 0`) |
| **`-Y` (Front)** | **`+Z` (Camera)** | Side facing the 2.5D camera |

**Beginner cheat code:** Press **`Numpad 1`** (Front View) in Blender. What you see on screen—your character standing on the floor facing **right**—is **literally the exact 2.5D side-scrolling view in Godot**.

---

## 2. Quick Setup Inside Blender

1. Save a new `.blend` file inside this `blender/` folder (for example `blender/hero.blend`).
2. Switch to the **Scripting** tab at the top of Blender.
3. Click **Open**, choose `setup_character_scene.py`, set `CHARACTER_PRESET = "hero"` (or `"soldier"`, `"archer"`, `"boss"`, `"sanctuary"`), and click **Run Script (Play icon)**.
4. Model inside the **`EXPORT_ASSET`** collection so the reference cage, arrow, and preview lights (`REFERENCE_GUIDES`) never get exported.

---

## 3. Asset Checklist & Scale Contract

Drop exported `.glb` files into `assets/models/`. `ModelRig` checks for these exact filenames automatically and replaces the greybox placeholder as soon as they exist:

| Filename in `assets/models/` | Target Height | Triangle Budget | Priority |
| :--- | :---: | :---: | :--- |
| `hero.glb` | **1.80 m** | 2,000 – 6,000 tris | 1st (biggest visual payoff!) |
| `hollow_soldier.glb` | **1.75 m** | 1,500 – 4,000 tris | 2nd |
| `sunken_warden.glb` | **3.15 m** | 4,000 – 10,000 tris | 3rd (boss!) |
| `cultist_archer.glb` | **1.75 m** | 1,500 – 4,000 tris | 4th |
| `sanctuary.glb` | **2.40 m** | 1,000 – 4,000 tris | 5th (static prop, no rig needed) |

> **Tip:** Start with **static (unrigged) meshes first** just to test the pipeline! Even an unrigged `hero.glb` or `sanctuary.glb` works immediately in Godot so you can verify proportions and torchlight before learning rigging.

---

## 4. Stylized Dark-Gothic Low-Poly Tips (Fast & Forgiving)

* **Block out silhouettes first:** Use simple extruded cubes, cylinders, and bevels. In a 2.5D side-scroller with dark fog and warm torchlight, **silhouette** (pointed hood, tattered cloak, kite shield, massive halberd) matters 10× more than tiny facial details.
* **Use flat/painterly color blocks before UV texturing:** The setup script creates 6 starter materials (`Mat_DarkArmor`, `Mat_CrimsonCloak`, `Mat_TarnishedSteel`, `Mat_WeatheredLeather`, `Mat_GothicStone`, `Mat_TorchEmber`). Assign different materials to different faces in Edit Mode for an instant cohesive gothic look.
* **Apply Transforms before rigging/exporting:** Select your mesh in Object Mode and press `Ctrl + A` -> **Rotation & Scale** so scale reads `(1.0, 1.0, 1.0)` and feet sit cleanly on `Z = 0`.
* **Easy Rigging Shortcut:** Once you have a humanoid mesh, you can either build a simple 12–16 bone Armature in Blender (`Shift + A` -> Armature) or upload a T-pose `.fbx`/`.obj` to **Mixamo** for free auto-rigging, then import it back into Blender.

---

## 5. Animation Action Names (`ModelRig` Contract)

In Blender's **Action Editor** (Dope Sheet -> Action Editor), name your Actions to match these names (case-insensitive). **Push each finished Action down as an NLA strip** ("Push Down" button) so glTF exports all of them in a single `.glb`:

### Essential Starter Set (Make These First!)
* `Idle` — breathing stance
* `Run` — brisk forward run cycle
* `AttackLight1` — sword slash

### Full Combat Set (Add Incrementally)
* `Jump` — airborne pose
* `Roll` — forward tuck/dodge roll
* `Windup` — raised weapon telegraph (very helpful for enemies & boss!)
* `AttackLight2` — follow-up backhand slash
* `AttackHeavy` — overhead heavy cleave
* `Block` — shield raised in front
* `Parry` — quick shield flick outward
* `Heal` — drinking healing flask
* `Hurt` — recoil flinch
* `Staggered` — slumped/off-balance (open for riposte!)
* `Death` — collapsing to the ground

Any animation you haven't created yet is skipped cleanly without crashing.

---

## 6. Exporting to Godot 4

### Option A — One-Click Script (Recommended)
1. Save your `.blend` file inside `blender/`.
2. Open `blender/export_glb.py` in Blender's Scripting tab.
3. Set `EXPORT_NAME = "hero"` (or whichever asset you're exporting).
4. Click **Run Script**. It checks your scale/origin and writes directly to `assets/models/<name>.glb`.

### Option B — Manual Export (`File -> Export -> glTF 2.0`)
* **Format:** `glTF Binary (.glb)`
* **Include:** Check **Selected Objects** (select your Armature + Mesh only, *not* `REFERENCE_GUIDES`)
* **Transform:** Check **+Y Up**
* **Data -> Mesh:** Check **Apply Modifiers**
* **Animation:** Check **Animation** and **NLA Strips**
* Save to: `salt-vertical-slice/assets/models/<name>.glb`

Switch back to Godot 4, press **F5** to play, and your Blender model is live!
