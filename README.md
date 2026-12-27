# The Unbound — Vertical Slice (Godot 4 + Blender 2.5D)

A playable 2.5D dark-gothic Soulslike vertical slice built in **Godot 4.3+** with drop-in **Blender `.glb`** model slots.

**Premise:** A decade of exhausting war has pushed a once-proud kingdom to its final breath. Seeing an opportunity for raw conquest, a necromancer moved into the ruins to raise the fresh war dead into an unstoppable army. You are **The Unbound**—a fallen garrison soldier raised among his thralls whose will refused to break.

---

## Quick Start

1. Download **Godot 4.3+** (Standard edition, GDScript — no C#/.NET required).
2. Open Godot -> **Import** -> select `salt-vertical-slice/project.godot`.
3. Press **F5** (Play) to jump right into the vertical slice!

---

## Controls (Keyboard / Mouse / Gamepad)

| Action | Keyboard / Mouse | Gamepad |
| :--- | :--- | :--- |
| Move | `A` / `D` or `Left` / `Right` | Left Stick / D-Pad |
| Jump | `Space` or `W` | `A` (Bottom) |
| Dodge Roll (i-frames) | `Shift` or `S` | `B` (Right) |
| Light Attack (2-hit combo) | `J` or `Left Click` | `X` (Left) |
| Heavy Attack (high poise break) | `K` or `F` | `Y` (Top) |
| Block / Timed Parry* | `L` or `Right Click` | `LB` |
| Healing Flask | `R` or `Q` | `RB` |
| Interact (Watch-Holdout / Lever / Mist / Soul-Ash) | `E` | `L3` / Interact |
| Pause / Settings | `Esc` | Start / Options |

*\*Timed Parry tip:* Tap **Block (`L` / `Right Click`)** right as an enemy melee weapon swings down to deflect it, take zero damage, and **Stagger** them for `1.75x` Riposte damage!

---

## Vertical Slice Loop Walkthrough

1. **Title, Character Creator & Intro:** Customize your risen soldier's name, war regiment, starting relic, appearance, and voice pitch with a live 3D preview, then watch the 3-slide lore intro (or use **Quick Play** to jump straight in).
2. **Watch-Holdout (`X = 0`):** Start at the garrison's warded hearth. Walk right to spot the locked **Iron Portcullis** (`X = 9.5`) and the necromantic mist beyond it.
3. **Ascend Left Stairs:** Walk left past the Watch-Holdout, climb the ruined stone ledges up onto the **Upper Ramparts**.
4. **Combat Gauntlet:** Fight the risen **Garrison Soldier** (practice blocking, rolling, and parrying his telegraphed slash) and the necromancer's **Acolyte Archer** perched on the stone tower.
5. **Unlock the Shortcut:** Drop down the right end of the ramparts into the **Inner Courtyard**, clear the second risen soldier, walk left to pull the **Lever (`E`)**, and raise the Iron Portcullis back to the Watch-Holdout!
6. **Rest & Level Up:** Return to the Watch-Holdout (`E`) to refill Flasks and spend **Soul-Ash** on **Vitality**, **Endurance**, or **Strength**.
7. **Boss Fight:** Walk straight through the opened shortcut to the **Necromantic Mist (`E`)** and challenge **The Siege-Warden** (2 phases—Phase 2 unlocks an unparryable Leaping Slam you must dodge-roll!).

---

## Project Structure

- `scripts/autoload/` — `game_state.gd` (Salt, stats, flasks, checkpoints, hitstop) and `settings_manager.gd` (persistent `user://settings.cfg`)
- `scripts/components/` — Reusable `ModelRig` (drop-in `.glb` loader + greybox fallback), `HealthComponent` (HP + poise), `Hitbox`, `Hurtbox`
- `scripts/player/player.gd` — 2.5D Sword & Shield hero controller
- `scripts/enemies/` — `EnemyBase`, `HollowSoldier`, `CultistArcher`, `DarkBolt`, `SunkenWarden`
- `scripts/world/` — `LevelBuilder`, `Sanctuary`, `ShortcutGate`, `FogGate`, `SaltEcho`, `Camera25D`
- `scripts/ui/` — `intro_screen.gd` (Title + Lore Intro), `settings_menu.gd` (reusable Settings panel), `hud.gd` (HUD + Pause + Sanctuary Level-Up)
- `blender/` — `BLENDER_TO_GODOT_GUIDE.md`, `setup_character_scene.py`, and `export_glb.py`

---

## Recommended Beginner Milestone Order

1. **Play & tune the greybox first:** Adjust `move_speed`, `roll_iframes`, or damage numbers in `player.gd` and `sunken_warden.gd` until combat feels snappy.
2. **Model 1 static prop first:** Model `sanctuary.glb` in Blender and export it using `blender/export_glb.py` to test the pipeline stress-free.
3. **Model & rig the Hero:** Build a low-poly knight (`hero.glb`, 1.8m tall facing `+X`) with `Idle`, `Run`, and `AttackLight1`, then add `Roll`, `Block`, `Parry`, and `AttackHeavy`.
4. **Swap in Enemies & Boss:** Replace `hollow_soldier.glb`, `cultist_archer.glb`, and finally `sunken_warden.glb`.
5. **Polish:** Add sound effects in `assets/audio/` (sword swoosh, parry clang, torch crackle) and Blender stone pillar/arch props to the background!
