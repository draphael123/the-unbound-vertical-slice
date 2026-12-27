class_name Hitbox
extends Area3D
## Represents an active attack volume (sword swing, boss slam, enemy bolt).
## Activate it only during attack impact frames via set_active(true/false).

signal hit_landed(target: Node)

@export var damage: float = 20.0
@export var poise_damage: float = 15.0
@export var knockback_force: float = 5.0
@export var parryable: bool = true

var source_owner: Node3D = null
var _already_hit: Array[Node] = []


func _ready() -> void:
	monitoring = false
	monitorable = false
	area_entered.connect(_on_area_entered)


func set_active(active: bool) -> void:
	if active:
		_already_hit.clear()
	set_deferred("monitoring", active)
	set_deferred("monitorable", active)


func configure(new_damage: float, new_poise: float, new_knockback: float = 5.0, can_parry: bool = true) -> void:
	damage = new_damage
	poise_damage = new_poise
	knockback_force = new_knockback
	parryable = can_parry


func _on_area_entered(area: Area3D) -> void:
	if not (area is Hurtbox):
		return
	var hurtbox := area as Hurtbox
	if hurtbox.owner_node == source_owner:
		return
	if hurtbox.owner_node in _already_hit:
		return

	_already_hit.append(hurtbox.owner_node)
	hurtbox.receive_hit(self)
	hit_landed.emit(hurtbox.owner_node)
