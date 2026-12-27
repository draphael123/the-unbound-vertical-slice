# Drop-In Blender `.glb` Models Folder

Export your Blender models here using `blender/export_glb.py` (or `File -> Export -> glTF 2.0 (.glb)`).
The game automatically detects these filenames on launch and replaces the greybox placeholders:

- `hero.glb` — Player knight (1.80m tall, facing +X)
- `hollow_soldier.glb` — Melee enemy (1.75m tall, facing +X)
- `cultist_archer.glb` — Ranged enemy (1.75m tall, facing +X)
- `sunken_warden.glb` — Boss (3.15m tall, facing +X)
- `sanctuary.glb` — Sanctuary altar prop (~2.40m tall)

See `blender/BLENDER_TO_GODOT_GUIDE.md` for full scale, orientation, and animation naming details.
