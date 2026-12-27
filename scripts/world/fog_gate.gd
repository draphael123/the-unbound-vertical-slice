class_name FogGate
extends Node3D
## Boss Arena Mist Barrier. Walk up and press [E] to step through and awaken The Sunken Warden.
## Locks the arena until either you fall or the boss is vanquished.

@export var boss_node_path: NodePath

@onready var barrier_body: StaticBody3D = $BarrierBody
@onready var mist_mesh: MeshInstance3D = $MistMesh

var is_sealed_for_fight: bool = false
var _time: float = 0.0
var _mist_mat: StandardMaterial3D = null


func _ready() -> void:
	_build_visual()
	GameState.boss_defeated.connect(_on_boss_defeated)
	GameState.sanctuary_rested.connect(_on_sanctuary_rested)
	if GameState.boss_is_dead:
		_on_boss_defeated("")


func _process(delta: float) -> void:
	_time += delta
	if _mist_mat != null and mist_mesh.visible:
		_mist_mat.emission_energy_multiplier = 1.4 + sin(_time * 3.2) * 0.35


func get_prompt_text() -> String:
	if GameState.boss_is_dead or is_sealed_for_fight:
		return ""
	var player := get_tree().get_first_node_in_group("player") as Player
	if player != null and player.global_position.x > global_position.x:
		return ""
	return "[%s] Cross the Necromantic Mist" % SettingsManager.get_prompt_label("interact")


func interact(player: Player) -> void:
	if GameState.boss_is_dead or is_sealed_for_fight:
		return
	if player.global_position.x > global_position.x:
		return

	# Step through the fog wall into the boss arena
	SoundManager.play("sanctuary_rest", -5.5, 0.65, 0.02)
	player.global_position = Vector3(global_position.x + 1.8, player.global_position.y, 0.0)
	is_sealed_for_fight = true

	var boss := get_node_or_null(boss_node_path) as SunkenWarden
	if boss != null:
		boss.activate_boss()


func _on_boss_defeated(_boss_name: String) -> void:
	is_sealed_for_fight = false
	barrier_body.set_collision_layer_value(1, false)
	mist_mesh.visible = false


func _on_sanctuary_rested() -> void:
	if GameState.boss_is_dead:
		return
	is_sealed_for_fight = false
	barrier_body.set_collision_layer_value(1, true)
	mist_mesh.visible = true


func _build_visual() -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.45, 5.5, 2.4)
	_mist_mat = StandardMaterial3D.new()
	_mist_mat.albedo_color = Color(0.68, 0.76, 0.86, 0.52)
	_mist_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mist_mat.emission_enabled = true
	_mist_mat.emission = Color(0.45, 0.62, 0.78)
	_mist_mat.emission_energy_multiplier = 1.4
	mesh.surface_set_material(0, _mist_mat)
	mist_mesh.mesh = mesh

	var light := OmniLight3D.new()
	light.position = Vector3(0.0, 2.4, 0.6)
	light.light_color = Color(0.55, 0.75, 0.95)
	light.light_energy = 1.8
	light.omni_range = 7.5
	add_child(light)
