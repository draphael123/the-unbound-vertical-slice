class_name Camera25D
extends Camera3D
## Smooth 2.5D side-scrolling camera with directional lookahead, combat screen shake,
## and dramatic Boss Intro cinematic pan + FOV zoom.

@export var target_path: NodePath
@export var follow_speed: float = 6.5
@export var camera_distance_z: float = 11.8
@export var height_offset: float = 2.1
@export var lookahead_x: float = 1.4

var _target: Node3D = null
var _shake_intensity: float = 0.0
var _shake_timer: float = 0.0
var _intro_timer: float = 0.0
var _intro_focus: Vector3 = Vector3.ZERO
var _base_fov: float = 48.0


func _ready() -> void:
	if target_path != NodePath():
		_target = get_node_or_null(target_path) as Node3D
	GameState.camera_shake_requested.connect(_on_shake_requested)
	GameState.boss_intro_started.connect(_on_boss_intro_started)
	SettingsManager.settings_changed.connect(_apply_camera_settings)
	_apply_camera_settings()


func _apply_camera_settings() -> void:
	_base_fov = SettingsManager.camera_fov
	if _intro_timer <= 0.0:
		fov = _base_fov


func _on_boss_intro_started(boss_pos: Vector3, _boss_name: String, _boss_title: String, duration: float) -> void:
	_intro_focus = Vector3(boss_pos.x - 1.4, boss_pos.y + 0.6, camera_distance_z - 1.8)
	_intro_timer = duration


func _process(delta: float) -> void:
	if _target == null:
		_target = get_tree().get_first_node_in_group("player") as Node3D
		if _target == null:
			return

	var desired: Vector3
	var speed := follow_speed

	if _intro_timer > 0.0:
		_intro_timer -= delta
		desired = _intro_focus
		speed = 3.8
		fov = lerpf(fov, max(36.0, _base_fov - 6.0), clampf(delta * 4.0, 0.0, 1.0))
	else:
		var facing_dir := 1.0
		if _target is Player:
			facing_dir = float((_target as Player).facing)
		desired = Vector3(
			_target.global_position.x + facing_dir * lookahead_x * SettingsManager.camera_lookahead_scale,
			_target.global_position.y + height_offset,
			camera_distance_z
		)
		fov = lerpf(fov, _base_fov, clampf(delta * 4.5, 0.0, 1.0))

	var base_pos := global_position.lerp(desired, clampf(delta * speed, 0.0, 1.0))

	if _shake_timer > 0.0:
		_shake_timer -= delta
		var offset := Vector3(
			randf_range(-_shake_intensity, _shake_intensity),
			randf_range(-_shake_intensity, _shake_intensity),
			0.0
		)
		global_position = base_pos + offset
	else:
		global_position = base_pos


func _on_shake_requested(intensity: float, duration: float) -> void:
	var scaled := intensity * SettingsManager.screen_shake_scale
	if scaled <= 0.001:
		return
	_shake_intensity = max(_shake_intensity, scaled)
	_shake_timer = max(_shake_timer, duration)
