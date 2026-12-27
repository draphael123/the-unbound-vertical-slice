class_name CultistArcher
extends EnemyBase
## 2D Necromancer Acolyte Archer perched on the parapet, firing glowing DarkBolts.

const BOLT_SCENE := preload("res://scenes/enemies/dark_bolt.tscn")

@export var sight_range: float = 880.0
@export var fire_cooldown: float = 2.4

var _aim_timer: float = 0.0
var _cooldown_timer: float = 1.0
var _is_aiming: bool = false


func _enemy_physics(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 1400.0 * delta)
	if player_ref == null or player_ref.state == Player.State.DEAD:
		_is_aiming = false
		model_rig.play_anim("Idle")
		return

	var dx := absf(player_ref.global_position.x - global_position.x)
	var dy := absf(player_ref.global_position.y - global_position.y)
	if dx > sight_range or dy > 340.0:
		_is_aiming = false
		model_rig.play_anim("Idle")
		return

	face_player()
	if _is_aiming:
		_aim_timer -= delta
		if _aim_timer <= 0.0:
			_fire_bolt()
			_is_aiming = false
			_cooldown_timer = fire_cooldown
	else:
		_cooldown_timer -= delta
		model_rig.play_anim("Idle")
		if _cooldown_timer <= 0.0:
			_is_aiming = true
			_aim_timer = 0.62
			model_rig.play_anim("Windup", 1.0, true)
			model_rig.flash_hit(Color(0.45, 0.85, 1.0), 0.14)
			VFXManager.spawn_telegraph_glint(global_position + Vector2(float(facing) * 34.0, -82.0), Color(0.45, 0.88, 1.0))


func _fire_bolt() -> void:
	var bolt := BOLT_SCENE.instantiate() as DarkBolt
	get_parent().add_child(bolt)
	bolt.global_position = global_position + Vector2(float(facing) * 44.0, -78.0)
	bolt.setup(facing, self)
	model_rig.play_anim("AttackLight1", 1.0, true)
	SoundManager.play("bolt_fire", -3.5)


func _cancel_active_attack() -> void:
	_is_aiming = false
	_cooldown_timer = 1.2


func _on_enemy_reset() -> void:
	_is_aiming = false
	_cooldown_timer = 1.0
