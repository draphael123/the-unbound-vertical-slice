class_name Hitbox2D
extends Area2D
## 2D melee/projectile attack volume. Tracks hit targets per swing to prevent double-hits.

@export var damage: float = 20.0
@export var poise_damage: float = 15.0
@export var knockback_force: float = 280.0
@export var parryable: bool = true

var source_owner: Node = null
var _already_hit: Array[Node] = []


func _ready() -> void:
	set_active(false)


func configure(dmg: float, poise: float, knockback: float, can_parry: bool) -> void:
	damage = dmg
	poise_damage = poise
	knockback_force = knockback
	parryable = can_parry


func set_active(active: bool) -> void:
	monitoring = active
	monitorable = active
	if active:
		_already_hit.clear()


func register_hit(target: Node) -> bool:
	if target in _already_hit:
		return false
	_already_hit.append(target)
	return true
