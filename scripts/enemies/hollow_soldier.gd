class_name HollowSoldier
extends EnemyBase
## Basic melee enemy: patrols a stone walkway, chases the hero, and executes a telegraphed parryable slash.

enum AIState {
	PATROL,
	CHASE,
	WINDUP,
	ATTACK,
	RECOVER,
}

@export var patrol_range: float = 3.5
@export var patrol_speed: float = 1.9
@export var chase_speed: float = 3.6
@export var aggro_range: float = 8.5
@export var attack_range: float = 1.85
@export var attack_damage: float = 18.0

@onready var weapon_hitbox: Hitbox = $VisualPivot/WeaponHitbox

var ai_state: AIState = AIState.PATROL
var _patrol_dir: int = 1
var _state_timer: float = 0.0


func _enemy_ready() -> void:
	weapon_hitbox.source_owner = self
	weapon_hitbox.configure(attack_damage, 18.0, 5.5, true)


func _enemy_physics(delta: float) -> void:
	if player_ref == null or player_ref.state == Player.State.DEAD:
		ai_state = AIState.PATROL

	match ai_state:
		AIState.PATROL:
			_do_patrol(delta)
		AIState.CHASE:
			_do_chase(delta)
		AIState.WINDUP:
			_state_timer -= delta
			velocity.x = move_toward(velocity.x, 0.0, 24.0 * delta)
			if _state_timer <= 0.0:
				ai_state = AIState.ATTACK
				_state_timer = 0.18
				weapon_hitbox.set_active(true)
				velocity.x = float(facing) * 3.8
				model_rig.play_anim("AttackLight1", 1.0, true)
				SoundManager.play("sword_swing", -4.5, 0.85)
		AIState.ATTACK:
			_state_timer -= delta
			velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
			if _state_timer <= 0.0:
				weapon_hitbox.set_active(false)
				ai_state = AIState.RECOVER
				_state_timer = 0.65
				model_rig.play_anim("Idle")
		AIState.RECOVER:
			_state_timer -= delta
			velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
			if _state_timer <= 0.0:
				ai_state = AIState.CHASE


func _do_patrol(delta: float) -> void:
	if _can_see_player():
		ai_state = AIState.CHASE
		return

	if global_position.x > spawn_position.x + patrol_range:
		_patrol_dir = -1
	elif global_position.x < spawn_position.x - patrol_range:
		_patrol_dir = 1

	set_facing(_patrol_dir)
	velocity.x = move_toward(velocity.x, float(_patrol_dir) * patrol_speed, 22.0 * delta)
	model_rig.play_anim("Run", 0.75)


func _do_chase(delta: float) -> void:
	if not _can_see_player(1.35):
		ai_state = AIState.PATROL
		return

	face_player()
	var dx := absf(player_ref.global_position.x - global_position.x)
	if dx <= attack_range and absf(player_ref.global_position.y - global_position.y) < 1.8:
		ai_state = AIState.WINDUP
		_state_timer = 0.48
		model_rig.play_anim("Windup", 1.0, true)
		model_rig.flash_hit(Color(1.0, 0.42, 0.25), 0.14)
		VFXManager.spawn_telegraph_glint(global_position + Vector3(float(facing) * 0.45, 1.55, 0.0), Color(1.0, 0.36, 0.22))
		SoundManager.play("telegraph_glint", -6.5)
		return

	# Prevent walking blindly off rampart ledges while chasing
	var max_leash := patrol_range + 3.2
	var next_x := global_position.x + float(facing) * chase_speed * delta
	if absf(next_x - spawn_position.x) > max_leash:
		velocity.x = move_toward(velocity.x, 0.0, 28.0 * delta)
		model_rig.play_anim("Idle")
		return

	velocity.x = move_toward(velocity.x, float(facing) * chase_speed, 28.0 * delta)
	model_rig.play_anim("Run")


func _can_see_player(range_mult: float = 1.0) -> bool:
	if player_ref == null or player_ref.state == Player.State.DEAD:
		return false
	var dx := absf(player_ref.global_position.x - global_position.x)
	var dy := absf(player_ref.global_position.y - global_position.y)
	return dx <= aggro_range * range_mult and dy <= 2.4


func _cancel_active_attack() -> void:
	weapon_hitbox.set_active(false)
	ai_state = AIState.RECOVER
	_state_timer = 0.45


func _on_enemy_reset() -> void:
	ai_state = AIState.PATROL
	_state_timer = 0.0
	weapon_hitbox.set_active(false)
