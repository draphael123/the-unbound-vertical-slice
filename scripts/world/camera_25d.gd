class_name Camera25D
extends Camera2D
## Silky-smooth 2D side-scrolling camera with directional lookahead, combat screen shake,
## FOV-mapped zoom, and dramatic Boss Intro cinematic pan + zoom-in.

@export var target_path: NodePath
@export var follow_speed: float = 6.8
@export var height_offset: float = -125.0
@export var lookahead_x: float = 105.0

var _target: Node2D = null
var _shake_intensity: float = 0.0
var _shake_timer: float = 0.0
var _intro_timer: float = 0.0
var _intro_focus: Vector2 = Vector2.ZERO
var _base_zoom: float = 1.0


func _ready() -> void:
	enabled = true
	if target_path != NodePath():
		_target = get_node_or_null(target_path) as Node2D
	GameState.camera_shake_requested.connect(_on_shake_requested)
	GameState.boss_intro_started.connect(_on_boss_intro_started)
	SettingsManager.settings_changed.connect(_apply_camera_settings)
	_apply_camera_settings()


func _apply_camera_settings() -> void:
	# Map 42..58 FOV setting smoothly onto 2D camera zoom (wider FOV = slightly zoomed out)
	_base_zoom = clampf(48.0 / maxf(36.0, SettingsManager.camera_fov), 0.82, 1.18)
	if _intro_timer <= 0.0:
		zoom = Vector2(_base_zoom, _base_zoom)


func _on_boss_intro_started(boss_pos: Vector2, _boss_name: String, _boss_title: String, duration: float) -> void:
	_intro_focus = Vector2(boss_pos.x - 110.0, boss_pos.y - 120.0)
	_intro_timer = duration


func _process(delta: float) -> void:
	if _target == null:
		_target = get_tree().get_first_node_in_group("player") as Node2D
		if _target == null:
			return

	var desired: Vector2
	var speed := follow_speed

	if _intro_timer > 0.0:
		_intro_timer -= delta
		desired = _intro_focus
		speed = 4.2
		var target_z := _base_zoom * 1.14
		zoom = zoom.lerp(Vector2(target_z, target_z), clampf(delta * 4.0, 0.0, 1.0))
	else:
		var facing_dir := 1.0
		if _target is Player:
			facing_dir = float((_target as Player).facing)
		desired = Vector2(
			_target.global_position.x + facing_dir * lookahead_x * SettingsManager.camera_lookahead_scale,
			_target.global_position.y + height_offset
		)
		zoom = zoom.lerp(Vector2(_base_zoom, _base_zoom), clampf(delta * 4.5, 0.0, 1.0))

	# Clamp gently within fortress horizontal bounds so camera stays framed cleanly
	desired.x = clampf(desired.x, -260.0, 3260.0)
	desired.y = clampf(desired.y, -460.0, -75.0)
	global_position = global_position.lerp(desired, clampf(delta * speed, 0.0, 1.0))

	if _shake_timer > 0.0:
		_shake_timer -= delta
		var px_shake := _shake_intensity * 32.0
		offset = Vector2(randf_range(-px_shake, px_shake), randf_range(-px_shake, px_shake))
	else:
		offset = Vector2.ZERO


func _on_shake_requested(intensity: float, duration: float) -> void:
	var scaled := intensity * SettingsManager.screen_shake_scale
	if scaled <= 0.001:
		return
	_shake_intensity = maxf(_shake_intensity, scaled)
	_shake_timer = maxf(_shake_timer, duration)
