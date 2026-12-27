class_name Sanctuary
extends Node2D
## 2D Watch-Holdout Hearth Shrine using our hand-inked sanctuary_brazier.png + flickering PointLight2D.

signal sanctuary_menu_requested(player: Player)

const BRAZIER_TEX := preload("res://assets/art/sanctuary_brazier.png")
const LIGHT_TEX := preload("res://assets/art/light_radial.png")

@onready var hearth_light: PointLight2D = $HearthLight

var _time: float = 0.0


func _ready() -> void:
	add_to_group("sanctuaries")
	var sp := Sprite2D.new()
	sp.texture = BRAZIER_TEX
	sp.centered = true
	var th := maxf(1.0, float(BRAZIER_TEX.get_height()))
	var s := 152.0 / th
	sp.scale = Vector2(s, s)
	sp.offset = Vector2(0.0, -th * 0.5)
	sp.z_index = 2
	add_child(sp)

	if hearth_light != null:
		hearth_light.texture = LIGHT_TEX


func _process(delta: float) -> void:
	_time += delta
	if hearth_light != null:
		hearth_light.energy = 1.65 + sin(_time * 8.0) * 0.20 + cos(_time * 13.5) * 0.08


func get_prompt_text() -> String:
	return "[%s] Rest, Level Up & Skill Tree at Watch-Holdout" % SettingsManager.get_prompt_label("interact")


func interact(player: Player) -> void:
	SoundManager.play("sanctuary_rest", -1.5, 1.0, 0.02)
	VFXManager.spawn_heal_swirl(global_position + Vector2(0.0, -40.0))
	GameState.rest_at_sanctuary(global_position)
	sanctuary_menu_requested.emit(player)
