class_name SaltEcho
extends Node2D
## 2D Dropped Soul-Ash remnant orb spawned where the Hero last fell.

const LIGHT_TEX := preload("res://assets/art/light_radial.png")

@export var stored_salt: int = 0

@onready var glow_light: PointLight2D = $GlowLight

var _time: float = 0.0
var _base_y: float = 0.0


func _ready() -> void:
	z_index = 15
	_base_y = position.y
	if glow_light != null:
		glow_light.texture = LIGHT_TEX


func _process(delta: float) -> void:
	_time += delta
	position.y = _base_y + sin(_time * 3.4) * 8.0
	queue_redraw()


func _draw() -> void:
	var pulse := 1.0 + sin(_time * 4.5) * 0.14
	draw_circle(Vector2.ZERO, 24.0 * pulse, Color(0.95, 0.82, 0.44, 0.25))
	draw_circle(Vector2.ZERO, 13.0 * pulse, Color(1.0, 0.92, 0.62, 0.92))
	draw_circle(Vector2.ZERO, 7.0, Color(1.0, 0.98, 0.90, 1.0))


func get_prompt_text() -> String:
	return "[%s] Reclaim %d Soul-Ash" % [SettingsManager.get_prompt_label("interact"), stored_salt]


func interact(_player: Node) -> void:
	GameState.add_salt(stored_salt, false)
	SoundManager.play("level_up", -2.5, 1.15, 0.03)
	VFXManager.spawn_heal_swirl(global_position)
	GameState.banner_requested.emit("SOUL-ASH RECLAIMED", "+%d Soul-Ash recovered" % stored_salt, Color(0.96, 0.88, 0.56))
	if GameState.active_salt_echo == self:
		GameState.active_salt_echo = null
	queue_free()
