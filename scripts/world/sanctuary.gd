class_name Sanctuary
extends Node3D
## Sanctuary checkpoint altar. Resting refills HP/Flasks, saves spawn point,
## respawns regular foes, and opens the Sanctuary Level-Up menu.

signal sanctuary_menu_requested(player: Player)

@export var custom_model_path: String = "res://assets/models/sanctuary.glb"

var _flame_light: OmniLight3D = null
var _base_energy: float = 2.6
var _time: float = 0.0


func _ready() -> void:
	add_to_group("sanctuaries")
	_build_visual()


func _process(delta: float) -> void:
	_time += delta
	if _flame_light != null:
		_flame_light.light_energy = _base_energy + sin(_time * 8.5) * 0.28 + cos(_time * 13.0) * 0.14


func get_prompt_text() -> String:
	return "[%s] Rest, Level Up & Skill Tree at Watch-Holdout" % SettingsManager.get_prompt_label("interact")


func interact(player: Player) -> void:
	SoundManager.play("sanctuary_rest", -2.0, 1.0, 0.02)
	GameState.rest_at_sanctuary(global_position)
	sanctuary_menu_requested.emit(player)


func _build_visual() -> void:
	# Warm sanctuary torchlight
	_flame_light = OmniLight3D.new()
	_flame_light.position = Vector3(0.0, 2.0, 0.8)
	_flame_light.light_color = Color(1.0, 0.72, 0.36)
	_flame_light.light_energy = _base_energy
	_flame_light.omni_range = 10.5
	add_child(_flame_light)

	if ResourceLoader.exists(custom_model_path):
		var packed := load(custom_model_path)
		if packed is PackedScene:
			add_child(packed.instantiate())
			return

	# Stylized greybox gothic altar
	var stone_mat := StandardMaterial3D.new()
	stone_mat.albedo_color = Color(0.24, 0.24, 0.28)
	stone_mat.roughness = 0.9

	var gold_mat := StandardMaterial3D.new()
	gold_mat.albedo_color = Color(0.86, 0.68, 0.32)
	gold_mat.metallic = 0.75
	gold_mat.roughness = 0.35

	var flame_mat := StandardMaterial3D.new()
	flame_mat.albedo_color = Color(1.0, 0.78, 0.35)
	flame_mat.emission_enabled = true
	flame_mat.emission = Color(1.0, 0.62, 0.18)
	flame_mat.emission_energy_multiplier = 2.8

	var pedestal := MeshInstance3D.new()
	var p_mesh := BoxMesh.new()
	p_mesh.size = Vector3(1.6, 0.9, 1.1)
	p_mesh.surface_set_material(0, stone_mat)
	pedestal.mesh = p_mesh
	pedestal.position = Vector3(0.0, 0.45, -0.45)
	add_child(pedestal)

	var stele := MeshInstance3D.new()
	var s_mesh := BoxMesh.new()
	s_mesh.size = Vector3(0.55, 2.4, 0.35)
	s_mesh.surface_set_material(0, stone_mat)
	stele.mesh = s_mesh
	stele.position = Vector3(0.0, 1.5, -0.75)
	add_child(stele)

	var bowl := MeshInstance3D.new()
	var b_mesh := CylinderMesh.new()
	b_mesh.top_radius = 0.42
	b_mesh.bottom_radius = 0.22
	b_mesh.height = 0.32
	b_mesh.surface_set_material(0, gold_mat)
	bowl.mesh = b_mesh
	bowl.position = Vector3(0.0, 1.06, -0.45)
	add_child(bowl)

	var ember := MeshInstance3D.new()
	var e_mesh := SphereMesh.new()
	e_mesh.radius = 0.22
	e_mesh.height = 0.48
	e_mesh.surface_set_material(0, flame_mat)
	ember.mesh = e_mesh
	ember.position = Vector3(0.0, 1.38, -0.45)
	add_child(ember)
