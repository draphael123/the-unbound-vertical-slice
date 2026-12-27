class_name HollowSoldier
extends EnemyBase
## 2D Risen Garrison Soldier: patrols rampart/courtyard, chases within leash, telegraphs parryable cleaves!

enum AIState { PATROL, CHASE, WINDUP, ATTACK, RECOVER }

@export var patrol_range: float = 240.0
@export var aggro_range: float = 490.0
@export var attack_range: float = 135.0
@export var move_speed: float = 205.0

@onready var weapon_hitbox: Hitbox2D = $VisualPivot/WeaponHitbox

var ai_state: AIState = AIState.PATROL
var _patrol_dir: int = 1
var _state_timer: float = 0.0


func _enemy_ready() -> void:
	weapon_hitbox.source_owner = self
	weapon_hitbox.configure(18.0, 16.0, 310.0, true)


func _enemy_physics(delta: float) -> void:
	if player_ref == null or player_ref.state == Player.State.DEAD:
		ai_state = AIState.PATROL

	match ai_state:
		AIState.PATROL:
			var dist_from_home := global_position.x - spawn_position.x
			if dist_from_home > patrol_range:
				_patrol_dir = -1
			elif dist_from_home < -patrol_range:
				_patrol_dir = 1
			set_facing(_patrol_dir)
			velocity.x = move_toward(velocity.x, float(_patrol_dir) * move_speed * 0.55, 1100.0 * delta)
			model_rig.play_anim("Run", 0.72)

			if player_ref != null and player_ref.state != Player.State.DEAD:
				var dx := absf(player_ref.global_position.x - global_position.x)
				var dy := absf(player_ref.global_position.y - global_position.y)
				if dx <= aggro_range and dy <= 145.0:
					ai_state = AIState.CHASE

		AIState.CHASE:
			face_player()
			var dx := absf(player_ref.global_position.x - global_position.x)
			var dy := absf(player_ref.global_position.y - global_position.y)
			if dx > aggro_range * 1.35 or dy > 220.0:
				ai_state = AIState.PATROL
				return
			if dx <= attack_range:
				ai_state = AIState.WINDUP
				_state_timer = 0.56
				velocity.x = 0.0
				model_rig.play_anim("Windup", 1.0, true)
				model_rig.flash_hit(Color(1.0, 0.42, 0.24), 0.14)
				VFXManager.spawn_telegraph_glint(global_position + Vector2(float(facing) * 32.0, -108.0), Color(1.0, 0.36, 0.22))
				SoundManager.play("telegraph_glint", -6.0)
				return

			var leash := patrol_range + 220.0
			var next_offset := (global_position.x + float(facing) * 28.0) - spawn_position.x
			if absf(next_offset) > leash:
				velocity.x = move_toward(velocity.x, 0.0, 1400.0 * delta)
				model_rig.play_anim("Idle")
			else:
				velocity.x = move_toward(velocity.x, float(facing) * move_speed, 1300.0 * delta)
				model_rig.play_anim("Run", 1.0)

		AIState.WINDUP:
			_state_timer -= delta
			velocity.x = move_toward(velocity.x, 0.0, 1400.0 * delta)
			if _state_timer <= 0.0:
				ai_state = AIState.ATTACK
				_state_timer = 0.18
				velocity.x = float(facing) * 280.0
				weapon_hitbox.set_active(true)
				model_rig.play_anim("AttackLight1", 1.0, true)
				SoundManager.play("sword_swing", -4.0, 0.88)
				VFXManager.spawn_slash_arc(global_position, facing, false, Color(0.95, 0.42, 0.28), 0.95)

		AIState.ATTACK:
			_state_timer -= delta
			velocity.x = move_toward(velocity.x, 0.0, 1000.0 * delta)
			if _state_timer <= 0.0:
				weapon_hitbox.set_active(false)
				ai_state = AIState.RECOVER
				_state_timer = 0.72

		AIState.RECOVER:
			_state_timer -= delta
			velocity.x = move_toward(velocity.x, 0.0, 1300.0 * delta)
			model_rig.play_anim("Idle")
			if _state_timer <= 0.0:
				ai_state = AIState.CHASE


func _cancel_active_attack() -> void:
	weapon_hitbox.set_active(false)
	ai_state = AIState.RECOVER
	_state_timer = 0.45


func _on_enemy_reset() -> void:
	ai_state = AIState.PATROL
	weapon_hitbox.set_active(false)
