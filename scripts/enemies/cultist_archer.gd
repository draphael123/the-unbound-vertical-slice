class_name CultistArcher
extends EnemyBase
## Ranged enemy perched on elevated stonework. Telegraphs a shot, then fires a DarkBolt toward the player.

const BOLT_SCENE := preload("res://scenes/enemies/dark_bolt.tscn")

@export var sight_range: float = 14.5
@export var aim_time: float = 0.65
@export var fire_cooldown: float = 1.65

var _is_aiming: bool = false
var _timer: float = 0.5


func _enemy_physics(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)

	if player_ref == null or player_ref.state == Player.State.DEAD:
		_is_aiming = false
		model_rig.play_anim("Idle")
		return

	var dist := global_position.distance_to(player_ref.global_position)
	if dist > sight_range:
		_is_aiming = false
		model_rig.play_anim("Idle")
		return

	face_player()
	_timer -= delta

	if not _is_aiming:
		model_rig.play_anim("Idle")
		if _timer <= 0.0:
			_is_aiming = true
			_timer = aim_time
			model_rig.play_anim("Windup", 1.0, true)
			model_rig.flash_hit(Color(0.45, 0.85, 1.0), 0.18)
	else:
		if _timer <= 0.0:
			_fire_bolt()
			_is_aiming = false
			_timer = fire_cooldown
			model_rig.play_anim("AttackLight1", 1.0, true)


func _fire_bolt() -> void:
	if player_ref == null:
		return
	var bolt := BOLT_SCENE.instantiate() as DarkBolt
	bolt.source_owner = self
	var origin := Vector3(global_position.x + float(facing) * 0.65, global_position.y + 1.15, 0.0)
	var target := Vector3(player_ref.global_position.x, player_ref.global_position.y + 0.95, 0.0)
	bolt.direction = (target - origin).normalized()
	get_parent().add_child(bolt)
	bolt.global_position = origin
	SoundManager.play("bolt_fire", -3.0)


func _cancel_active_attack() -> void:
	_is_aiming = false
	_timer = 1.0


func _on_enemy_reset() -> void:
	_is_aiming = false
	_timer = 0.7
