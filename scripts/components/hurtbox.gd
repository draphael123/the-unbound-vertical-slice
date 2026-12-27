class_name Hurtbox
extends Area3D
## Vulnerable receiver Area3D attached to characters. Routes incoming Hitbox collisions to the owner.

signal hit_received(hitbox: Hitbox)

var owner_node: Node3D = null


func _ready() -> void:
	if owner_node == null:
		owner_node = get_parent() as Node3D


func receive_hit(hitbox: Hitbox) -> void:
	hit_received.emit(hitbox)
