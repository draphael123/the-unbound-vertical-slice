class_name LevelBuilder
extends Node3D
## Builds the looping dark-gothic 2.5D vertical slice geometry with:
## - Procedural weathered stone-masonry NoiseTexture2D materials (triplanar mapped)
## - Blender gothic_pillar.glb vaulted columns and barricade.glb war barricades
## - Flickering wall torches + drifting ambient ash/ember motes (scaled by SettingsManager.vfx_quality)

const PILLAR_PATH := "res://assets/models/gothic_pillar.glb"
const BARRICADE_PATH := "res://assets/models/barricade.glb"

var _stone_mat: StandardMaterial3D
var _dark_stone_mat: StandardMaterial3D
var _bg_wall_mat: StandardMaterial3D
var _trim_mat: StandardMaterial3D
var _torch_lights: Array[OmniLight3D] = []
var _ash_emitters: Array[CPUParticles3D] = []
var _time: float = 0.0


func _ready() -> void:
	_init_materials()
	_build_gameplay_geometry()
	_build_gothic_backdrop()
	_build_foreground_silhouettes()
	_build_torches()
	_build_ambient_ash()
	SettingsManager.settings_changed.connect(_apply_vfx_settings)
	_apply_vfx_settings()


func _process(delta: float) -> void:
	_time += delta
	for i in range(_torch_lights.size()):
		var l := _torch_lights[i]
		l.light_energy = 2.2 + sin(_time * 7.2 + float(i) * 1.7) * 0.28 + cos(_time * 11.4 + float(i)) * 0.10


func _make_stone_material(base_color: Color, roughness: float, noise_freq: float, bump_scale: float) -> StandardMaterial3D:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_CELLULAR
	noise.frequency = noise_freq
	noise.fractal_octaves = 3

	var grad := Gradient.new()
	grad.set_color(0, base_color.darkened(0.32))
	grad.set_color(1, base_color.lightened(0.18))

	var tex := NoiseTexture2D.new()
	tex.width = 256
	tex.height = 256
	tex.seamless = true
	tex.noise = noise
	tex.color_ramp = grad

	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.roughness = roughness
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3(0.45, 0.45, 0.45)

	if bump_scale > 0.0:
		var bump_tex := NoiseTexture2D.new()
		bump_tex.width = 256
		bump_tex.height = 256
		bump_tex.seamless = true
		bump_tex.as_normal_map = true
		bump_tex.bump_strength = bump_scale
		bump_tex.noise = noise
		mat.normal_enabled = true
		mat.normal_texture = bump_tex

	return mat


func _init_materials() -> void:
	_stone_mat = _make_stone_material(Color(0.24, 0.25, 0.30), 0.90, 0.055, 2.2)
	_dark_stone_mat = _make_stone_material(Color(0.14, 0.15, 0.19), 0.94, 0.045, 1.8)
	_bg_wall_mat = _make_stone_material(Color(0.10, 0.11, 0.15), 0.97, 0.035, 1.2)
	_trim_mat = _make_stone_material(Color(0.33, 0.31, 0.30), 0.84, 0.075, 2.5)


func _add_solid_box(center: Vector3, size: Vector3, mat: Material) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = center

	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = size
	shape.shape = box_shape
	body.add_child(shape)

	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.surface_set_material(0, mat)
	mi.mesh = mesh
	body.add_child(mi)

	add_child(body)


func _add_decor_box(center: Vector3, size: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.surface_set_material(0, mat)
	mi.mesh = mesh
	mi.position = center
	add_child(mi)


func _build_gameplay_geometry() -> void:
	# 1. Continuous Ground Floor (top surface at Y = 0.0, X from -11 to 53)
	_add_solid_box(Vector3(21.0, -0.75, 0.0), Vector3(64.0, 1.5, 4.4), _stone_mat)
	# Subtle beveled stone floor curb trim
	_add_decor_box(Vector3(21.0, -0.04, 2.15), Vector3(64.0, 0.14, 0.22), _trim_mat)

	# 2. Left Boundary Wall (X = -10.5) and Boss Arena Right Boundary Wall (X = 52.5)
	_add_solid_box(Vector3(-10.5, 6.0, 0.0), Vector3(1.4, 14.0, 4.4), _dark_stone_mat)
	_add_solid_box(Vector3(52.5, 7.0, 0.0), Vector3(1.4, 16.0, 4.4), _dark_stone_mat)

	# 3. Left Ascent Stairs (walk left past Watch-Holdout -> climb to Upper Ramparts!)
	_add_solid_box(Vector3(-8.15, 0.75, 0.0), Vector3(2.7, 1.5, 3.2), _stone_mat)
	_add_solid_box(Vector3(-4.7, 2.775, 0.0), Vector3(2.6, 0.45, 3.0), _trim_mat)

	# 4. Upper Rampart Walkway (X = -1.5..24.5, top at Y = 4.5, underside at Y = 4.0)
	_add_solid_box(Vector3(11.5, 4.25, 0.0), Vector3(26.0, 0.5, 3.2), _stone_mat)

	# 5. Archer Tower Stepping Stone & Elevated Parapet on Upper Ramparts
	_add_solid_box(Vector3(17.5, 5.05, 0.0), Vector3(2.0, 1.1, 2.6), _trim_mat)
	_add_solid_box(Vector3(21.65, 5.55, 0.0), Vector3(3.7, 2.1, 2.8), _dark_stone_mat)

	# 6. Siege Entry Arch Wall above the Necromantic Mist (X = 31.0, Y = 5.5..13.5)
	_add_solid_box(Vector3(31.0, 9.5, 0.0), Vector3(1.4, 8.0, 4.4), _dark_stone_mat)


func _build_gothic_backdrop() -> void:
	# Deep parallax stone fortress back-wall (Z = -4.2)
	_add_decor_box(Vector3(21.0, 6.5, -4.2), Vector3(68.0, 18.0, 0.8), _bg_wall_mat)

	# Place Blender gothic_pillar.glb vaulted columns along the background (with fallback if missing)
	var pillar_scene: PackedScene = load(PILLAR_PATH) if ResourceLoader.exists(PILLAR_PATH) else null
	for x_pos in range(-8, 52, 6):
		if pillar_scene != null:
			var p := pillar_scene.instantiate() as Node3D
			p.position = Vector3(float(x_pos), 0.0, -2.55)
			add_child(p)
		else:
			_add_decor_box(Vector3(float(x_pos), 6.0, -2.5), Vector3(1.1, 14.0, 1.2), _dark_stone_mat)
			_add_decor_box(Vector3(float(x_pos), 4.0, -2.35), Vector3(1.5, 0.4, 1.4), _trim_mat)

	# Place Blender war-torn siege barricades along background edges to sell the war-torn world!
	var barricade_scene: PackedScene = load(BARRICADE_PATH) if ResourceLoader.exists(BARRICADE_PATH) else null
	if barricade_scene != null:
		var barricade_spots: Array[Dictionary] = [
			{"pos": Vector3(-3.2, 0.0, -1.55), "rot_y": 8.0},
			{"pos": Vector3(5.2, 0.0, -1.55), "rot_y": -10.0},
			{"pos": Vector3(4.5, 4.5, -1.35), "rot_y": 6.0},
			{"pos": Vector3(14.5, 0.0, -1.55), "rot_y": -8.0},
			{"pos": Vector3(27.0, 0.0, -1.55), "rot_y": 12.0},
		]
		for spot in barricade_spots:
			var b := barricade_scene.instantiate() as Node3D
			b.position = spot["pos"]
			b.rotation_degrees.y = float(spot["rot_y"])
			add_child(b)

	# Ruined stone battlements along the Upper Rampart back edge
	for x_pos in range(0, 25, 3):
		_add_decor_box(Vector3(float(x_pos), 5.05, -1.55), Vector3(1.2, 1.1, 0.35), _trim_mat)

	# Boss Arena tall gothic lancet windows (cold moonlit glow)
	var window_mat := StandardMaterial3D.new()
	window_mat.albedo_color = Color(0.28, 0.38, 0.58)
	window_mat.emission_enabled = true
	window_mat.emission = Color(0.24, 0.38, 0.62)
	window_mat.emission_energy_multiplier = 1.6
	for wx in [36.0, 42.0, 48.0]:
		_add_decor_box(Vector3(wx, 6.2, -3.75), Vector3(1.15, 5.6, 0.15), window_mat)


func _build_foreground_silhouettes() -> void:
	# Subtle dark foreground stone pillars & hanging chains (Z = +4.1) for rich 2.5D Salt & Sanctuary depth
	var fg_mat := StandardMaterial3D.new()
	fg_mat.albedo_color = Color(0.035, 0.04, 0.055)
	fg_mat.roughness = 0.98

	for x_pos in [-7.5, 8.5, 24.5, 33.0, 49.5]:
		_add_decor_box(Vector3(x_pos, 4.8, 4.3), Vector3(0.65, 11.0, 0.45), fg_mat)
		_add_decor_box(Vector3(x_pos, 9.6, 4.2), Vector3(2.8, 0.55, 0.50), fg_mat)

	# Hanging forged iron chains along upper ramparts & cathedral ceiling
	var chain_mat := StandardMaterial3D.new()
	chain_mat.albedo_color = Color(0.11, 0.12, 0.14)
	chain_mat.metallic = 0.82
	chain_mat.roughness = 0.45
	for cx in [-2.0, 5.5, 13.0, 21.0, 35.5, 43.0, 47.5]:
		var ch := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.04
		cyl.bottom_radius = 0.04
		cyl.height = 5.4
		cyl.radial_segments = 6
		cyl.surface_set_material(0, chain_mat)
		ch.mesh = cyl
		ch.position = Vector3(cx, 10.2, -1.9)
		add_child(ch)


func _build_torches() -> void:
	var torch_positions: Array[Vector3] = [
		Vector3(-6.0, 2.2, -1.6),
		Vector3(6.5, 2.5, -1.6),
		Vector3(6.0, 6.4, -1.6),
		Vector3(16.0, 6.4, -1.6),
		Vector3(15.0, 2.5, -1.6),
		Vector3(25.5, 2.5, -1.6),
		Vector3(36.0, 3.2, -1.8),
		Vector3(42.0, 3.4, -1.8),
		Vector3(47.5, 3.2, -1.8),
	]

	var bracket_mat := StandardMaterial3D.new()
	bracket_mat.albedo_color = Color(0.15, 0.14, 0.16)
	bracket_mat.metallic = 0.7

	var warm_flame_mat := StandardMaterial3D.new()
	warm_flame_mat.albedo_color = Color(1.0, 0.72, 0.30)
	warm_flame_mat.emission_enabled = true
	warm_flame_mat.emission = Color(1.0, 0.56, 0.16)
	warm_flame_mat.emission_energy_multiplier = 3.2

	var necro_flame_mat := StandardMaterial3D.new()
	necro_flame_mat.albedo_color = Color(0.72, 0.52, 1.0)
	necro_flame_mat.emission_enabled = true
	necro_flame_mat.emission = Color(0.58, 0.34, 0.98)
	necro_flame_mat.emission_energy_multiplier = 3.4

	for pos in torch_positions:
		var is_boss_zone := pos.x >= 32.0
		var stick := MeshInstance3D.new()
		var s_mesh := CylinderMesh.new()
		s_mesh.top_radius = 0.06
		s_mesh.bottom_radius = 0.04
		s_mesh.height = 0.65
		s_mesh.surface_set_material(0, bracket_mat)
		stick.mesh = s_mesh
		stick.position = pos + Vector3(0.0, -0.25, 0.0)
		add_child(stick)

		var flame := MeshInstance3D.new()
		var f_mesh := SphereMesh.new()
		f_mesh.radius = 0.13
		f_mesh.height = 0.30
		f_mesh.surface_set_material(0, necro_flame_mat if is_boss_zone else warm_flame_mat)
		flame.mesh = f_mesh
		flame.position = pos + Vector3(0.0, 0.12, 0.0)
		add_child(flame)

		var light := OmniLight3D.new()
		light.position = pos + Vector3(0.0, 0.2, 0.8)
		light.light_color = Color(0.64, 0.44, 1.0) if is_boss_zone else Color(1.0, 0.65, 0.30)
		light.light_energy = 2.4 if is_boss_zone else 2.2
		light.omni_range = 10.5 if is_boss_zone else 9.0
		add_child(light)
		_torch_lights.append(light)

		# Subtle rising torch embers
		var sparks := CPUParticles3D.new()
		sparks.amount = 6
		sparks.lifetime = 1.4
		sparks.direction = Vector3(0.0, 1.0, 0.0)
		sparks.spread = 24.0
		sparks.initial_velocity_min = 0.45
		sparks.initial_velocity_max = 1.05
		sparks.gravity = Vector3(0.0, 0.15, 0.0)
		var spark_mesh := BoxMesh.new()
		spark_mesh.size = Vector3(0.045, 0.045, 0.045)
		spark_mesh.surface_set_material(0, necro_flame_mat if is_boss_zone else warm_flame_mat)
		sparks.mesh = spark_mesh
		sparks.position = pos + Vector3(0.0, 0.22, 0.0)
		add_child(sparks)
		_ash_emitters.append(sparks)


func _build_ambient_ash() -> void:
	# Drifting war-ash & warm ember motes across the Holdout, Ramparts, and Boss Arena
	var zones := [Vector3(4.0, 3.5, 0.0), Vector3(20.0, 5.5, 0.0), Vector3(41.0, 4.0, 0.0)]
	for z_pos in zones:
		var p := CPUParticles3D.new()
		p.amount = 28
		p.lifetime = 5.5
		p.preprocess = 3.0
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = Vector3(11.0, 4.5, 2.2)
		p.direction = Vector3(-0.35, 0.45, 0.0)
		p.spread = 35.0
		p.initial_velocity_min = 0.35
		p.initial_velocity_max = 0.85
		p.gravity = Vector3(0.0, 0.08, 0.0)

		var box := BoxMesh.new()
		box.size = Vector3(0.055, 0.055, 0.055)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(0.95, 0.72, 0.42)
		mat.emission_enabled = true
		mat.emission = Color(0.95, 0.64, 0.28)
		mat.emission_energy_multiplier = 2.0
		box.surface_set_material(0, mat)
		p.mesh = box
		p.position = z_pos
		add_child(p)
		_ash_emitters.append(p)


func _apply_vfx_settings() -> void:
	var scale := SettingsManager.get_vfx_scale()
	for p in _ash_emitters:
		if is_instance_valid(p):
			p.emitting = (scale > 0.0)
			p.amount = maxi(6, int(round(28.0 * scale)))
