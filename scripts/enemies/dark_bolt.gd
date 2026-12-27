class_name DarkBolt
extends Area3D
## Ranged dark-energy bolt fired by the Cultist Archer. Blockable and dodgeable.

@export var speed: float = 11.5
@export var lifetime: float = 3.2
@export var damage: float = 15.0

var direction: Vector3 = Vector3.LEFT
var source_owner: Node3D = null

@onready var hitbox: Hitbox = $Hitbox


func _ready() -> void:
	hitbox.source_owner = source_owner
	hitbox.configure(damage, 12.0, 3.5, false)
	hitbox.set_active(true)
	hitbox.hit_landed.connect(_on_hit)
	body_entered.connect(_on_wall_hit)
	_build_visual()


func _physics_process(delta: float) -> void:
	global_position += direction.normalized() * speed * delta
	global_position.z = 0.0
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()


func _on_hit(_target: Node) -> void:
	queue_free()


func _on_wall_hit(_body: Node3D) -> void:
	queue_free()


func _build_visual() -> void:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.70, 0.10, 0.10)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.55, 0.88, 1.0)
	mat.emission_enabled = true
	mat.emission = Color(0.35, 0.78, 1.0)
	mat.emission_energy_multiplier = 2.4
	mesh.surface_set_material(0, mat)
	mi.mesh = mesh
	add_child(mi)

	var angle := atan2(direction.y, direction.x)
	rotation.z = angle
