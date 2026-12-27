class_name FogGate
extends Node2D
## 2D Boss Arena Necromantic Mist Barrier. Crossing awakens The Siege-Warden with cinematic intro!

const LIGHT_TEX := preload("res://assets/art/light_radial.png")

@export var boss_node_path: NodePath

@onready var barrier_body: StaticBody2D = $BarrierBody
@onready var mist_light: PointLight2D = $MistLight

var _boss_ref: SunkenWarden = null
var _is_dissipated: bool = false
var _time: float = 0.0


func _ready() -> void:
	z_index = 6
	if boss_node_path != NodePath():
		_boss_ref = get_node_or_null(boss_node_path) as SunkenWarden
	if mist_light != null:
		mist_light.texture = LIGHT_TEX
	GameState.boss_defeated.connect(_on_boss_defeated)
	if GameState.boss_is_dead:
		_dissipate()


func _process(delta: float) -> void:
	if _is_dissipated:
		return
	_time += delta
	if mist_light != null:
		mist_light.energy = 1.55 + sin(_time * 3.8) * 0.25
	queue_redraw()


func _draw() -> void:
	if _is_dissipated:
		return
	# Swirling layered translucent necromantic mist curtain
	for i in range(4):
		var sway := sin(_time * (1.8 + float(i) * 0.5) + float(i)) * 9.0
		var w := 46.0 - float(i) * 7.0
		var col := Color(0.54, 0.36, 0.94, 0.22 + float(i) * 0.09)
		draw_rect(Rect2(-w * 0.5 + sway, -320.0, w, 320.0), col)
	draw_line(Vector2(-24, 0), Vector2(-24, -320), Color(0.75, 0.58, 1.0, 0.45), 2.5)
	draw_line(Vector2(24, 0), Vector2(24, -320), Color(0.75, 0.58, 1.0, 0.45), 2.5)


func get_prompt_text() -> String:
	if _is_dissipated:
		return ""
	var player := get_tree().get_first_node_in_group("player") as Player
	if player != null and player.global_position.x > global_position.x:
		return ""
	return "[%s] Cross the Necromantic Mist" % SettingsManager.get_prompt_label("interact")


func interact(player: Player) -> void:
	if _is_dissipated or player.global_position.x > global_position.x:
		return
	SoundManager.play("gate_open", -2.5, 1.25, 0.02)
	VFXManager.spawn_hit_burst(global_position + Vector2(0.0, -110.0), Color(0.68, 0.48, 1.0), 18, 280.0)
	player.global_position = Vector2(global_position.x + 115.0, global_position.y)
	player.velocity = Vector2.ZERO
	if _boss_ref != null:
		_boss_ref.activate_boss()


func _on_boss_defeated(_boss_name: String) -> void:
	_dissipate()


func _dissipate() -> void:
	_is_dissipated = true
	barrier_body.set_collision_layer_value(1, false)
	if mist_light != null:
		mist_light.energy = 0.0
	queue_redraw()
