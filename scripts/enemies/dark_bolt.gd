class_name DarkBolt
extends Area2D
## 2D Necromancer Acolyte glowing arcane bolt projectile.

@export var speed: float = 540.0
@export var lifetime: float = 3.2

@onready var hitbox: Hitbox2D = $Hitbox

var direction: int = -1
var _timer: float = 0.0


func _ready() -> void:
	z_index = 18
	hitbox.configure(16.0, 12.0, 260.0, false)
	hitbox.set_active(true)
	body_entered.connect(func(_b): _impact())
	hitbox.area_entered.connect(func(_a): _impact())


func setup(dir: int, owner_ref: Node) -> void:
	direction = 1 if dir >= 0 else -1
	scale.x = float(direction)
	if hitbox != null:
		hitbox.source_owner = owner_ref


func _physics_process(delta: float) -> void:
	global_position.x += float(direction) * speed * delta
	_timer += delta
	if _timer >= lifetime:
		queue_free()


func _draw() -> void:
	draw_line(Vector2(-24, 0), Vector2(18, 0), Color(0.42, 0.84, 1.0, 0.45), 9.0, true)
	draw_line(Vector2(-18, 0), Vector2(20, 0), Color(0.86, 0.96, 1.0, 0.95), 4.0, true)
	draw_colored_polygon(PackedVector2Array([Vector2(14, -7), Vector2(26, 0), Vector2(14, 7)]), Color(0.55, 0.90, 1.0, 1.0))


func _impact() -> void:
	VFXManager.spawn_hit_burst(global_position, Color(0.45, 0.86, 1.0), 8, 220.0)
	queue_free()
