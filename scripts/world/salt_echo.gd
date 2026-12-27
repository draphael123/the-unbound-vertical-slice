class_name SaltEcho
extends Node3D
## Dropped Salt orb left at the hero's death site. Interact to reclaim your lost Salt!

var stored_salt: int = 0
var _time: float = 0.0
var _orb: MeshInstance3D = null


func _ready() -> void:
	_build_visual()


func _process(delta: float) -> void:
	_time += delta
	if _orb != null:
		_orb.position.y = 0.7 + sin(_time * 3.8) * 0.14
		_orb.rotation.y += delta * 1.8


func get_prompt_text() -> String:
	return "[%s] Reclaim %d Soul-Ash" % [SettingsManager.get_prompt_label("interact"), stored_salt]


func interact(_player: Player) -> void:
	SoundManager.play("level_up", -3.0, 1.12, 0.02)
	GameState.add_salt(stored_salt, false)
	GameState.banner_requested.emit("SOUL-ASH RECLAIMED", "+%d Soul-Ash recovered" % stored_salt, Color(0.88, 0.94, 1.0))
	if GameState.active_salt_echo == self:
		GameState.active_salt_echo = null
	queue_free()


func _build_visual() -> void:
	_orb = MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.24
	mesh.height = 0.48
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.88, 0.95, 1.0)
	mat.emission_enabled = true
	mat.emission = Color(0.75, 0.88, 1.0)
	mat.emission_energy_multiplier = 3.0
	mesh.surface_set_material(0, mat)
	_orb.mesh = mesh
	_orb.position = Vector3(0.0, 0.7, 0.0)
	add_child(_orb)

	var light := OmniLight3D.new()
	light.position = Vector3(0.0, 0.8, 0.3)
	light.light_color = Color(0.78, 0.90, 1.0)
	light.light_energy = 1.6
	light.omni_range = 4.5
	add_child(light)
