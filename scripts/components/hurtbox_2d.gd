class_name Hurtbox2D
extends Area2D
## 2D vulnerable volume listening for opposing Hitbox2D areas.

signal hit_received(hitbox: Hitbox2D)

var owner_node: Node = null


func _ready() -> void:
	area_entered.connect(_on_area_entered)


func _on_area_entered(area: Area2D) -> void:
	if area is Hitbox2D:
		var hb := area as Hitbox2D
		if hb.source_owner == owner_node:
			return
		if hb.register_hit(owner_node if owner_node != null else self):
			hit_received.emit(hb)
