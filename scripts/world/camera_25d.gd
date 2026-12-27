class_name Camera25D
extends Camera3D
## Smooth 2.5D side-scrolling camera with directional lookahead and combat screen shake.

@export var target_path: NodePath
@export var follow_speed: float = 6.5
@export var camera_distance_z: float = 11.8
@export var height_offset: float = 2.1
@export var lookahead_x: float = 1.4

var _target: Node3D = null
var _shake_intensity: float = 0.0
var _shake_timer: float = 0.0


func _ready() -> void:
	if target_path != NodePath():
		_target = get_node_or_null(target_path) as Node3D
	GameState.camera_shake_requested.connect(_on_shake_requested)
	SettingsManager.settings_changed.connect(_apply_camera_settings)
	_apply_camera_settings()


func _apply_camera_settings() -> void:
	fov = SettingsManager.camera_fov


func _process(delta: float) -> void:
	if _target == null:
		_target = get_tree().get_first_node_in_group("player") as Node3D
		if _target == null:
			return

	var facing_dir := 1.0
	if _target is Player:
		facing_dir = float((_target as Player).facing)

	var desired := Vector3(
		_target.global_position.x + facing_dir * lookahead_x * SettingsManager.camera_lookahead_scale,
		_target.global_position.y + height_offset,
		camera_distance_z
	)

	var base_pos := global_position.lerp(desired, clampf(delta * follow_speed, 0.0, 1.0))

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
