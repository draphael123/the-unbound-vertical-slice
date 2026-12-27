class_name ModelRig
extends Node3D
## Drop-in Blender .glb model loader with an automatic dark-gothic greybox fallback rig!
##
## HOW TO SWAP IN YOUR BLENDER MODEL:
## 1. Export your rigged character from Blender as a .glb into res://assets/models/<name>.glb
##    (or assign it directly to `custom_model_scene` in Godot's Inspector).
## 2. Name your Blender Actions: Idle, Run, Jump, Roll, AttackLight1, AttackLight2,
##    AttackHeavy, Block, Parry, Heal, Hurt, Death (any missing clips fail gracefully).
## 3. Run the game — this script automatically switches from the greybox puppet to your Blender rig!

@export var model_path: String = ""
@export var custom_model_scene: PackedScene = null
@export_enum("hero", "soldier", "archer", "boss") var fallback_archetype: String = "hero"
@export var model_scale: Vector3 = Vector3.ONE
@export var facing_yaw_offset_deg: float = 0.0

var anim_player: AnimationPlayer = null
var _using_blender_model: bool = false
var _visual_root: Node3D = null
var _current_anim: String = "Idle"

# Fallback greybox rig parts for clean procedural poses before Blender models are added
var _body_pivot: Node3D = null
var _weapon_pivot: Node3D = null
var _shield_pivot: Node3D = null
var _mesh_instances: Array[MeshInstance3D] = []
var _flash_timer: float = 0.0
var _anim_time: float = 0.0
var _idle_variants: Array[String] = []
var _idle_variant_timer: float = 5.0
var _playing_idle_variant: bool = false
var _last_idle_base: String = "Idle"


func _ready() -> void:
	_load_or_build_visual()
	if fallback_archetype == "hero":
		apply_character_profile(GameState.character_profile)
		apply_equipment_visuals()
		GameState.equipment_changed.connect(apply_equipment_visuals)


func _process(delta: float) -> void:
	_anim_time += delta
	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0:
			_set_hit_flash(false)

	if _using_blender_model and anim_player != null:
		_update_idle_variants(delta)
	elif not _using_blender_model:
		_update_fallback_pose(delta)


func _update_idle_variants(delta: float) -> void:
	if _idle_variants.is_empty() or not SettingsManager.idle_variants_enabled:
		return
	var is_idle_state := (_current_anim == "Idle" or _current_anim == "Idle_TwoHand")
	if not is_idle_state:
		_playing_idle_variant = false
		_idle_variant_timer = randf_range(3.8, 6.8)
		return

	_last_idle_base = _current_anim
	if _playing_idle_variant:
		if not anim_player.is_playing():
			_playing_idle_variant = false
			_idle_variant_timer = randf_range(4.2, 7.6)
			var base_resolved := _resolve_animation_name(_last_idle_base)
			if base_resolved != "":
				anim_player.play(base_resolved, 0.22, 1.0)
	else:
		_idle_variant_timer -= delta
		if _idle_variant_timer <= 0.0:
			var pick := _idle_variants[randi() % _idle_variants.size()]
			_playing_idle_variant = true
			anim_player.play(pick, 0.22, 1.0)


func apply_character_profile(profile: Dictionary) -> void:
	## Applies Character Creator choices to either the Hero greybox puppet or matching
	## Blender .glb material slots (Mat_DarkArmor, Mat_CrimsonCloak, Mat_Skin, Mat_Hair).
	if fallback_archetype != "hero":
		return

	if _using_blender_model:
		_tint_blender_hero_materials(profile)
		apply_equipment_visuals()
		return

	# Rebuild the greybox hero puppet cleanly so hair/headgear & colors update live
	if _body_pivot != null:
		_body_pivot.queue_free()
		_body_pivot = null
	_weapon_pivot = null
	_shield_pivot = null
	_mesh_instances.clear()

	_body_pivot = Node3D.new()
	add_child(_body_pivot)
	_build_hero_puppet(profile)


func apply_equipment_visuals(override_weapon_id: String = "", override_shield: int = -1, override_two_hand: int = -1) -> void:
	## Shows the active Blender 3D weapon mesh (Weapon_0..3) and Offhand shield (Offhand_0).
	if fallback_archetype != "hero":
		return
	var wid := override_weapon_id if override_weapon_id != "" else GameState.equipped_weapon_id
	var wdata := GameState.get_weapon_data(wid)
	var wanted_weapon_prefix := "weapon_%d_" % int(wdata.get("mesh_idx", 0))
	var show_shield: bool = (override_shield == 1) if override_shield >= 0 else GameState.shield_equipped
	var is_two_hand: bool = (override_two_hand == 1) if override_two_hand >= 0 else GameState.two_handing
	if is_two_hand:
		show_shield = false

	for mesh_inst in _mesh_instances:
		if not is_instance_valid(mesh_inst):
			continue
		var node_lower := mesh_inst.name.to_lower()
		if node_lower.begins_with("weapon_"):
			mesh_inst.visible = node_lower.begins_with(wanted_weapon_prefix)
		elif node_lower.begins_with("offhand_"):
			mesh_inst.visible = show_shield


func _tint_blender_hero_materials(profile: Dictionary) -> void:
	var armor_col := _pick_color(GameState.ARMOR_FINISHES, int(profile.get("armor_idx", 0)))
	var cloak_col := _pick_color(GameState.CLOAK_COLORS, int(profile.get("cloak_idx", 0)))
	var skin_col := _pick_color(GameState.SKIN_COLORS, int(profile.get("skin_idx", 1)))
	var hair_col := _pick_color(GameState.HAIR_COLORS, int(profile.get("hair_color_idx", 0)))
	var eye_col := _pick_color(GameState.EYE_COLORS, int(profile.get("eye_idx", 0)))
	var wanted_head_prefix := "headstyle_%d" % clampi(int(profile.get("hair_style_idx", 0)), 0, GameState.HAIR_STYLES.size() - 1)

	for mesh_inst in _mesh_instances:
		if not is_instance_valid(mesh_inst):
			continue
		var node_lower := mesh_inst.name.to_lower()
		if node_lower.begins_with("headstyle_"):
			mesh_inst.visible = node_lower.begins_with(wanted_head_prefix)

		if mesh_inst.mesh == null:
			continue
		for surf_i in range(mesh_inst.mesh.get_surface_count()):
			var base_mat := mesh_inst.mesh.surface_get_material(surf_i)
			if not (base_mat is StandardMaterial3D):
				base_mat = mesh_inst.get_active_material(surf_i)
			if not (base_mat is StandardMaterial3D):
				continue
			var mat := (base_mat as StandardMaterial3D).duplicate() as StandardMaterial3D
			var mat_name := mat.resource_name.to_lower()
			if "armor" in mat_name:
				mat.albedo_color = armor_col
			elif "cloak" in mat_name or "cape" in mat_name:
				mat.albedo_color = cloak_col
			elif "skin" in mat_name:
				mat.albedo_color = skin_col
			elif "hair" in mat_name or "plume" in mat_name:
				mat.albedo_color = hair_col
			elif "eye" in mat_name or "visor" in mat_name:
				mat.albedo_color = eye_col
				mat.emission_enabled = true
				mat.emission = eye_col
			else:
				continue
			mesh_inst.set_surface_override_material(surf_i, mat)


func _pick_color(palette: Array[Dictionary], idx: int) -> Color:
	if palette.is_empty():
		return Color.WHITE
	return palette[clampi(idx, 0, palette.size() - 1)]["color"]


func _load_or_build_visual() -> void:
	var scene_to_spawn: PackedScene = custom_model_scene
	if scene_to_spawn == null and model_path != "" and ResourceLoader.exists(model_path):
		var loaded := load(model_path)
		if loaded is PackedScene:
			scene_to_spawn = loaded

	if scene_to_spawn != null:
		var inst := scene_to_spawn.instantiate()
		if inst is Node3D:
			_visual_root = inst
			_visual_root.scale = model_scale
			_visual_root.rotation_degrees.y = facing_yaw_offset_deg
			add_child(_visual_root)
			anim_player = _find_animation_player(_visual_root)
			_configure_looping_animations()
			_collect_meshes(_visual_root)
			_using_blender_model = true
			_idle_variant_timer = randf_range(3.2, 6.2)
			play_anim("Idle", 1.0, true)
			return

	# No Blender .glb found yet — build a readable dark-gothic greybox puppet!
	_build_fallback_rig()


func _configure_looping_animations() -> void:
	if anim_player == null:
		return
	_idle_variants.clear()
	for anim_name in anim_player.get_animation_list():
		var lower := anim_name.to_lower()
		var anim := anim_player.get_animation(anim_name)
		if anim == null:
			continue
		if lower == "idle" or lower == "idle_twohand" or lower == "run" or lower.ends_with("/idle") or lower.ends_with("/run"):
			anim.loop_mode = Animation.LOOP_LINEAR
		elif lower.begins_with("idle_") and lower != "idle_twohand":
			anim.loop_mode = Animation.LOOP_NONE
			_idle_variants.append(anim_name)


func play_anim(anim_name: String, speed: float = 1.0, force_restart: bool = false) -> void:
	if _current_anim == anim_name and not force_restart:
		return
	_current_anim = anim_name
	_anim_time = 0.0
	_playing_idle_variant = false

	if _using_blender_model and anim_player != null:
		var resolved := _resolve_animation_name(anim_name)
		if resolved != "":
			if force_restart:
				anim_player.stop()
			anim_player.play(resolved, 0.1, speed)


func flash_hit(color: Color = Color(1.0, 0.35, 0.25), duration: float = 0.12) -> void:
	_flash_timer = duration
	_set_hit_flash(true, color)


func _set_hit_flash(enabled: bool, color: Color = Color.WHITE) -> void:
	for mesh in _mesh_instances:
		if not is_instance_valid(mesh):
			continue
		if enabled:
			var mat := StandardMaterial3D.new()
			mat.albedo_color = color
			mat.emission_enabled = true
			mat.emission = color
			mat.emission_energy_multiplier = 1.6
			mesh.material_override = mat
		else:
			mesh.material_override = null


func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node
	for child in node.get_children():
		var found := _find_animation_player(child)
		if found != null:
			return found
	return null


func _collect_meshes(node: Node) -> void:
	if node is MeshInstance3D:
		_mesh_instances.append(node)
	for child in node.get_children():
		_collect_meshes(child)


func _resolve_animation_name(wanted: String) -> String:
	if anim_player == null:
		return ""
	if anim_player.has_animation(wanted):
		return wanted
	# Case-insensitive fallback so minor Blender Action naming differences still work
	var lower_wanted := wanted.to_lower()
	for anim_name in anim_player.get_animation_list():
		if anim_name.to_lower() == lower_wanted or anim_name.to_lower().ends_with(lower_wanted):
			return anim_name
	return ""


func _make_material(albedo: Color, metallic: float = 0.1, roughness: float = 0.85, emission: Color = Color.BLACK) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = albedo
	mat.metallic = metallic
	mat.roughness = roughness
	if emission != Color.BLACK:
		mat.emission_enabled = true
		mat.emission = emission
		mat.emission_energy_multiplier = 1.8
	return mat


func _add_part(parent: Node3D, mesh: Mesh, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = null
	mesh.surface_set_material(0, mat)
	parent.add_child(mi)
	_mesh_instances.append(mi)
	return mi


func _build_fallback_rig() -> void:
	_body_pivot = Node3D.new()
	add_child(_body_pivot)

	match fallback_archetype:
		"hero":
			_build_hero_puppet(GameState.character_profile)
		"soldier":
			_build_soldier_puppet()
		"archer":
			_build_archer_puppet()
		"boss":
			_build_boss_puppet()


func _build_hero_puppet(profile: Dictionary = {}) -> void:
	var armor_col := _pick_color(GameState.ARMOR_FINISHES, int(profile.get("armor_idx", 0)))
	var cloak_col := _pick_color(GameState.CLOAK_COLORS, int(profile.get("cloak_idx", 0)))
	var skin_col := _pick_color(GameState.SKIN_COLORS, int(profile.get("skin_idx", 1)))
	var hair_col := _pick_color(GameState.HAIR_COLORS, int(profile.get("hair_color_idx", 0)))
	var eye_col := _pick_color(GameState.EYE_COLORS, int(profile.get("eye_idx", 0)))
	var hair_style_idx := clampi(int(profile.get("hair_style_idx", 0)), 0, GameState.HAIR_STYLES.size() - 1)

	var armor_mat := _make_material(armor_col, 0.58, 0.42)
	var cloak_mat := _make_material(cloak_col, 0.0, 0.92)
	var skin_mat := _make_material(skin_col, 0.0, 0.78)
	var hair_mat := _make_material(hair_col, 0.05, 0.85)
	var steel_mat := _make_material(Color(0.75, 0.78, 0.84), 0.85, 0.25)
	var eye_mat := _make_material(eye_col, 0.0, 0.2, eye_col)

	# Torso & cloak (1.8m total hero height)
	var torso := CapsuleMesh.new()
	torso.radius = 0.28
	torso.height = 1.15
	_add_part(_body_pivot, torso, Vector3(0.0, 0.75, 0.0), armor_mat)

	var cloak := BoxMesh.new()
	cloak.size = Vector3(0.24, 0.98, 0.46)
	_add_part(_body_pivot, cloak, Vector3(-0.22, 0.78, 0.0), cloak_mat, Vector3(0, 0, 8))

	# Head & Hair / Helm Style (5 distinct Salt-inspired silhouettes!)
	match hair_style_idx:
		0:
			# Knight Helm
			var helm := BoxMesh.new()
			helm.size = Vector3(0.36, 0.38, 0.34)
			_add_part(_body_pivot, helm, Vector3(0.04, 1.54, 0.0), armor_mat)
			var visor := BoxMesh.new()
			visor.size = Vector3(0.12, 0.06, 0.26)
			_add_part(_body_pivot, visor, Vector3(0.19, 1.55, 0.0), eye_mat)
		1:
			# Crested Plume Helm
			var helm := BoxMesh.new()
			helm.size = Vector3(0.36, 0.38, 0.34)
			_add_part(_body_pivot, helm, Vector3(0.04, 1.54, 0.0), armor_mat)
			var visor := BoxMesh.new()
			visor.size = Vector3(0.12, 0.06, 0.26)
			_add_part(_body_pivot, visor, Vector3(0.19, 1.55, 0.0), eye_mat)
			var plume := BoxMesh.new()
			plume.size = Vector3(0.46, 0.22, 0.09)
			_add_part(_body_pivot, plume, Vector3(-0.06, 1.80, 0.0), hair_mat, Vector3(0, 0, -14))
		2:
			# Hooded Cowl (Saltborn wanderer look)
			var head := SphereMesh.new()
			head.radius = 0.19
			head.height = 0.38
			_add_part(_body_pivot, head, Vector3(0.04, 1.53, 0.0), skin_mat)
			var hood := BoxMesh.new()
			hood.size = Vector3(0.42, 0.44, 0.40)
			_add_part(_body_pivot, hood, Vector3(-0.03, 1.56, 0.0), cloak_mat, Vector3(0, 0, 8))
			var eyes := BoxMesh.new()
			eyes.size = Vector3(0.08, 0.05, 0.18)
			_add_part(_body_pivot, eyes, Vector3(0.19, 1.55, 0.0), eye_mat)
		3:
			# Bare Head + Long Flowing Hair
			var head := SphereMesh.new()
			head.radius = 0.20
			head.height = 0.40
			_add_part(_body_pivot, head, Vector3(0.04, 1.54, 0.0), skin_mat)
			var eyes := BoxMesh.new()
			eyes.size = Vector3(0.08, 0.05, 0.18)
			_add_part(_body_pivot, eyes, Vector3(0.20, 1.56, 0.0), eye_mat)
			var crown := BoxMesh.new()
			crown.size = Vector3(0.34, 0.14, 0.36)
			_add_part(_body_pivot, crown, Vector3(0.01, 1.72, 0.0), hair_mat)
			var long_hair := BoxMesh.new()
			long_hair.size = Vector3(0.22, 0.56, 0.34)
			_add_part(_body_pivot, long_hair, Vector3(-0.14, 1.44, 0.0), hair_mat, Vector3(0, 0, 12))
		4:
			# Bare Head + Short Crop
			var head := SphereMesh.new()
			head.radius = 0.20
			head.height = 0.40
			_add_part(_body_pivot, head, Vector3(0.04, 1.54, 0.0), skin_mat)
			var eyes := BoxMesh.new()
			eyes.size = Vector3(0.08, 0.05, 0.18)
			_add_part(_body_pivot, eyes, Vector3(0.20, 1.56, 0.0), eye_mat)
			var crop := BoxMesh.new()
			crop.size = Vector3(0.36, 0.15, 0.36)
			_add_part(_body_pivot, crop, Vector3(0.01, 1.71, 0.0), hair_mat)

	# Sword pivot (right hand, facing +X)
	_weapon_pivot = Node3D.new()
	_weapon_pivot.position = Vector3(0.18, 1.0, 0.26)
	_body_pivot.add_child(_weapon_pivot)

	var blade := BoxMesh.new()
	blade.size = Vector3(1.15, 0.08, 0.05)
	_add_part(_weapon_pivot, blade, Vector3(0.58, 0.0, 0.0), steel_mat)

	var guard := BoxMesh.new()
	guard.size = Vector3(0.08, 0.28, 0.08)
	_add_part(_weapon_pivot, guard, Vector3(0.06, 0.0, 0.0), armor_mat)

	# Kite shield pivot (left hand, facing +X)
	_shield_pivot = Node3D.new()
	_shield_pivot.position = Vector3(0.26, 0.95, -0.26)
	_body_pivot.add_child(_shield_pivot)

	var shield := BoxMesh.new()
	shield.size = Vector3(0.10, 0.72, 0.46)
	_add_part(_shield_pivot, shield, Vector3(0.08, 0.0, 0.0), armor_mat)


func _build_soldier_puppet() -> void:
	var rags_mat := _make_material(Color(0.22, 0.25, 0.20), 0.1, 0.92)
	var bone_mat := _make_material(Color(0.62, 0.58, 0.48), 0.0, 0.8)
	var rust_mat := _make_material(Color(0.45, 0.24, 0.16), 0.6, 0.65)
	var eye_mat := _make_material(Color(0.95, 0.32, 0.20), 0.0, 0.2, Color(0.95, 0.25, 0.15))

	var torso := CapsuleMesh.new()
	torso.radius = 0.28
	torso.height = 1.15
	_add_part(_body_pivot, torso, Vector3(0.0, 0.74, 0.0), rags_mat)

	var head := SphereMesh.new()
	head.radius = 0.20
	head.height = 0.42
	_add_part(_body_pivot, head, Vector3(0.08, 1.50, 0.0), bone_mat)

	var eyes := BoxMesh.new()
	eyes.size = Vector3(0.08, 0.05, 0.18)
	_add_part(_body_pivot, eyes, Vector3(0.24, 1.52, 0.0), eye_mat)

	_weapon_pivot = Node3D.new()
	_weapon_pivot.position = Vector3(0.15, 0.98, 0.24)
	_body_pivot.add_child(_weapon_pivot)

	var cleaver := BoxMesh.new()
	cleaver.size = Vector3(1.05, 0.14, 0.05)
	_add_part(_weapon_pivot, cleaver, Vector3(0.52, 0.0, 0.0), rust_mat)


func _build_archer_puppet() -> void:
	var robe_mat := _make_material(Color(0.19, 0.16, 0.28), 0.05, 0.9)
	var trim_mat := _make_material(Color(0.65, 0.55, 0.32), 0.4, 0.5)
	var eye_mat := _make_material(Color(0.62, 0.88, 0.98), 0.0, 0.2, Color(0.4, 0.8, 1.0))

	var robe := CylinderMesh.new()
	robe.top_radius = 0.20
	robe.bottom_radius = 0.34
	robe.height = 1.35
	_add_part(_body_pivot, robe, Vector3(0.0, 0.68, 0.0), robe_mat)

	# Pointed cultist hood
	var hood := CylinderMesh.new()
	hood.top_radius = 0.04
	hood.bottom_radius = 0.24
	hood.height = 0.55
	_add_part(_body_pivot, hood, Vector3(0.0, 1.62, 0.0), robe_mat)

	var eyes := BoxMesh.new()
	eyes.size = Vector3(0.08, 0.05, 0.16)
	_add_part(_body_pivot, eyes, Vector3(0.16, 1.48, 0.0), eye_mat)

	_weapon_pivot = Node3D.new()
	_weapon_pivot.position = Vector3(0.22, 1.05, 0.20)
	_body_pivot.add_child(_weapon_pivot)

	var crossbow := BoxMesh.new()
	crossbow.size = Vector3(0.75, 0.10, 0.55)
	_add_part(_weapon_pivot, crossbow, Vector3(0.32, 0.0, 0.0), trim_mat)


func _build_boss_puppet() -> void:
	# The Sunken Warden: towering 3.2m armored knight-colossus
	var plate_mat := _make_material(Color(0.16, 0.19, 0.23), 0.72, 0.42)
	var tarnish_mat := _make_material(Color(0.36, 0.44, 0.38), 0.55, 0.55)
	var blade_mat := _make_material(Color(0.68, 0.72, 0.76), 0.85, 0.30)
	var eye_mat := _make_material(Color(1.0, 0.45, 0.18), 0.0, 0.2, Color(1.0, 0.38, 0.12))

	var torso := BoxMesh.new()
	torso.size = Vector3(0.95, 1.45, 1.15)
	_add_part(_body_pivot, torso, Vector3(0.0, 1.65, 0.0), plate_mat)

	var legs := CylinderMesh.new()
	legs.top_radius = 0.42
	legs.bottom_radius = 0.52
	legs.height = 1.1
	_add_part(_body_pivot, legs, Vector3(0.0, 0.55, 0.0), tarnish_mat)

	var pauldrons := BoxMesh.new()
	pauldrons.size = Vector3(1.15, 0.42, 1.55)
	_add_part(_body_pivot, pauldrons, Vector3(0.0, 2.28, 0.0), tarnish_mat)

	var crown_helm := CylinderMesh.new()
	crown_helm.top_radius = 0.28
	crown_helm.bottom_radius = 0.34
	crown_helm.height = 0.65
	_add_part(_body_pivot, crown_helm, Vector3(0.08, 2.78, 0.0), plate_mat)

	var visor := BoxMesh.new()
	visor.size = Vector3(0.16, 0.10, 0.38)
	_add_part(_body_pivot, visor, Vector3(0.34, 2.74, 0.0), eye_mat)

	_weapon_pivot = Node3D.new()
	_weapon_pivot.position = Vector3(0.35, 1.85, 0.55)
	_body_pivot.add_child(_weapon_pivot)

	var halberd := BoxMesh.new()
	halberd.size = Vector3(2.85, 0.24, 0.12)
	_add_part(_weapon_pivot, halberd, Vector3(1.35, 0.0, 0.0), blade_mat)


func _update_fallback_pose(delta: float) -> void:
	if _body_pivot == null:
		return

	# Smoothly blend fallback greybox poses so telegraphs, attacks, blocks, and rolls read clearly
	var target_body_rot := Vector3.ZERO
	var target_body_y := 0.0
	var target_weapon_rot := Vector3(0.0, 0.0, -25.0)
	var target_shield_pos := Vector3(0.26, 0.95, -0.26)

	match _current_anim:
		"Idle":
			target_body_y = sin(_anim_time * 2.6) * 0.03
			target_weapon_rot = Vector3(0.0, 0.0, -22.0 + sin(_anim_time * 2.6) * 4.0)
		"Run":
			target_body_y = abs(sin(_anim_time * 10.0)) * 0.09
			target_body_rot = Vector3(0.0, 0.0, -8.0)
			target_weapon_rot = Vector3(0.0, 0.0, -35.0 + sin(_anim_time * 10.0) * 14.0)
		"Jump":
			target_body_rot = Vector3(0.0, 0.0, -10.0)
			target_weapon_rot = Vector3(0.0, 0.0, 25.0)
		"Roll":
			target_body_y = -0.35
			target_body_rot = Vector3(0.0, 0.0, -_anim_time * 900.0)
		"Windup":
			# Clear raised weapon telegraph so player can time Dodge or Parry!
			target_body_rot = Vector3(0.0, 0.0, 14.0)
			target_weapon_rot = Vector3(0.0, 0.0, 108.0)
		"AttackLight1":
			target_body_rot = Vector3(0.0, 0.0, -14.0)
			target_weapon_rot = Vector3(0.0, 0.0, -52.0)
		"AttackLight2":
			target_body_rot = Vector3(0.0, 0.0, -10.0)
			target_weapon_rot = Vector3(0.0, 0.0, 38.0)
		"AttackHeavy":
			target_body_rot = Vector3(0.0, 0.0, -22.0)
			target_weapon_rot = Vector3(0.0, 0.0, -78.0)
		"Block":
			target_body_rot = Vector3(0.0, 0.0, 5.0)
			target_shield_pos = Vector3(0.45, 1.0, 0.0)
			target_weapon_rot = Vector3(0.0, 0.0, 40.0)
		"Parry":
			target_body_rot = Vector3(0.0, 0.0, -12.0)
			target_shield_pos = Vector3(0.62, 1.15, 0.08)
			target_weapon_rot = Vector3(0.0, 0.0, 65.0)
		"Heal":
			target_body_y = -0.10
			target_weapon_rot = Vector3(0.0, 0.0, -60.0)
		"Hurt", "Staggered":
			target_body_rot = Vector3(0.0, 0.0, 24.0)
			target_weapon_rot = Vector3(0.0, 0.0, -85.0)
		"Death":
			target_body_y = -0.55
			target_body_rot = Vector3(0.0, 0.0, 88.0)

	var blend := clampf(delta * 16.0, 0.0, 1.0)
	_body_pivot.position.y = lerpf(_body_pivot.position.y, target_body_y, blend)
	if _current_anim == "Roll":
		_body_pivot.rotation_degrees = target_body_rot
	else:
		_body_pivot.rotation_degrees = _body_pivot.rotation_degrees.lerp(target_body_rot, blend)

	if _weapon_pivot != null:
		_weapon_pivot.rotation_degrees = _weapon_pivot.rotation_degrees.lerp(target_weapon_rot, blend)
	if _shield_pivot != null:
		_shield_pivot.position = _shield_pivot.position.lerp(target_shield_pos, blend)
