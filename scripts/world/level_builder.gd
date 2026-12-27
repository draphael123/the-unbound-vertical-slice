class_name LevelBuilder
extends Node3D
## Builds the looping dark-gothic 2.5D vertical slice geometry:
## - Sanctuary Chamber (X: -10..9.5, Y: 0)
## - Left Ascent Staircase -> Upper Ramparts (X: -1.5..24.5, Y: 4.5) + Archer Tower (Y: 6.6)
## - Drop into Inner Courtyard (X: 10..31, Y: 0) -> Lever unlocks Shortcut Gate at X: 9.5
## - Boss Fog Gate (X: 31) -> Sunken Cathedral Arena (X: 31.5..52, Y: 0)
##
## Replace any greybox walls/pillars later by placing Blender .glb props as children!

var _stone_mat: StandardMaterial3D
var _dark_stone_mat: StandardMaterial3D
var _bg_wall_mat: StandardMaterial3D
var _trim_mat: StandardMaterial3D
var _torch_lights: Array[OmniLight3D] = []
var _time: float = 0.0


func _ready() -> void:
	_init_materials()
	_build_gameplay_geometry()
	_build_gothic_backdrop()
	_build_torches()


func _process(delta: float) -> void:
	_time += delta
	for i in range(_torch_lights.size()):
		var l := _torch_lights[i]
		l.light_energy = 2.1 + sin(_time * 7.2 + float(i) * 1.7) * 0.25


func _init_materials() -> void:
	_stone_mat = StandardMaterial3D.new()
	_stone_mat.albedo_color = Color(0.20, 0.21, 0.25)
	_stone_mat.roughness = 0.92

	_dark_stone_mat = StandardMaterial3D.new()
	_dark_stone_mat.albedo_color = Color(0.12, 0.13, 0.16)
	_dark_stone_mat.roughness = 0.95

	_bg_wall_mat = StandardMaterial3D.new()
	_bg_wall_mat.albedo_color = Color(0.09, 0.10, 0.13)
	_bg_wall_mat.roughness = 0.98

	_trim_mat = StandardMaterial3D.new()
	_trim_mat.albedo_color = Color(0.30, 0.28, 0.27)
	_trim_mat.roughness = 0.85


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

	# 2. Left Boundary Wall (X = -10.5) and Boss Arena Right Boundary Wall (X = 52.5)
	_add_solid_box(Vector3(-10.5, 6.0, 0.0), Vector3(1.4, 14.0, 4.4), _dark_stone_mat)
	_add_solid_box(Vector3(52.5, 7.0, 0.0), Vector3(1.4, 16.0, 4.4), _dark_stone_mat)

	# 3. Left Ascent Stairs (walk left past Sanctuary -> climb to Upper Ramparts!)
	# Step A: X = -9.5..-6.8, top at Y = 1.5 (flush against left wall)
	_add_solid_box(Vector3(-8.15, 0.75, 0.0), Vector3(2.7, 1.5, 3.2), _stone_mat)
	# Step B: X = -6.0..-3.4, top at Y = 3.0 (thickness 0.45 -> underside 2.55m > 1.8m hero)
	_add_solid_box(Vector3(-4.7, 2.775, 0.0), Vector3(2.6, 0.45, 3.0), _trim_mat)

	# 4. Upper Rampart Walkway (X = -1.5..24.5, top at Y = 4.5, underside at Y = 4.0)
	_add_solid_box(Vector3(11.5, 4.25, 0.0), Vector3(26.0, 0.5, 3.2), _stone_mat)

	# 5. Archer Tower Stepping Stone & Elevated Parapet on Upper Ramparts
	# Step stone: X = 16.5..18.5, top at Y = 5.6
	_add_solid_box(Vector3(17.5, 5.05, 0.0), Vector3(2.0, 1.1, 2.6), _trim_mat)
	# Archer Tower ledge: X = 19.8..23.5, top at Y = 6.6
	_add_solid_box(Vector3(21.65, 5.55, 0.0), Vector3(3.7, 2.1, 2.8), _dark_stone_mat)

	# 6. Cathedral Entry Arch Wall above the Boss Fog Gate (X = 31.0, Y = 5.5..13.5)
	_add_solid_box(Vector3(31.0, 9.5, 0.0), Vector3(1.4, 8.0, 4.4), _dark_stone_mat)


func _build_gothic_backdrop() -> void:
	# Deep parallax stone cathedral back-wall (Z = -4.2)
	_add_decor_box(Vector3(21.0, 6.5, -4.2), Vector3(68.0, 18.0, 0.8), _bg_wall_mat)

	# Repeating gothic stone pillars along the background (Z = -2.4) for depth and scale
	for x_pos in range(-8, 52, 6):
		_add_decor_box(Vector3(float(x_pos), 6.0, -2.5), Vector3(1.1, 14.0, 1.2), _dark_stone_mat)
		# Pillar capital trim
		_add_decor_box(Vector3(float(x_pos), 4.0, -2.35), Vector3(1.5, 0.4, 1.4), _trim_mat)

	# Ruined stone battlements along the Upper Rampart back edge
	for x_pos in range(0, 25, 3):
		_add_decor_box(Vector3(float(x_pos), 5.05, -1.55), Vector3(1.2, 1.1, 0.35), _trim_mat)

	# Boss Cathedral tall window slits (faint cold moonlight glow in background)
	var window_mat := StandardMaterial3D.new()
	window_mat.albedo_color = Color(0.28, 0.38, 0.55)
	window_mat.emission_enabled = true
	window_mat.emission = Color(0.24, 0.36, 0.58)
	window_mat.emission_energy_multiplier = 1.4
	for wx in [36.0, 42.0, 48.0]:
		_add_decor_box(Vector3(wx, 6.2, -3.75), Vector3(1.1, 5.4, 0.15), window_mat)


func _build_torches() -> void:
	var torch_positions: Array[Vector3] = [
		Vector3(-6.0, 2.2, -1.6),
		Vector3(6.5, 2.5, -1.6),
		Vector3(6.0, 6.4, -1.6),
		Vector3(16.0, 6.4, -1.6),
		Vector3(15.0, 2.5, -1.6),
		Vector3(25.5, 2.5, -1.6),
		Vector3(36.0, 3.2, -1.8),
		Vector3(46.0, 3.2, -1.8),
	]

	var bracket_mat := StandardMaterial3D.new()
	bracket_mat.albedo_color = Color(0.15, 0.14, 0.16)
	bracket_mat.metallic = 0.7

	var flame_mat := StandardMaterial3D.new()
	flame_mat.albedo_color = Color(1.0, 0.72, 0.30)
	flame_mat.emission_enabled = true
	flame_mat.emission = Color(1.0, 0.56, 0.16)
	flame_mat.emission_energy_multiplier = 3.2

	for pos in torch_positions:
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
		f_mesh.radius = 0.12
		f_mesh.height = 0.28
		f_mesh.surface_set_material(0, flame_mat)
		flame.mesh = f_mesh
		flame.position = pos + Vector3(0.0, 0.12, 0.0)
		add_child(flame)

		var light := OmniLight3D.new()
		light.position = pos + Vector3(0.0, 0.2, 0.8)
		light.light_color = Color(1.0, 0.65, 0.30)
		light.light_energy = 2.1
		light.omni_range = 8.5
		add_child(light)
		_torch_lights.append(light)
