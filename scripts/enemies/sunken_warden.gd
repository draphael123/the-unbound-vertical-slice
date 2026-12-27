class_name SunkenWarden
extends EnemyBase
## Vertical Slice Boss: The Sunken Warden.
## Phase 1 (100%-50% HP): Sweeping Cleave (parryable) and Crushing Slam (parryable).
## Phase 2 (<50% HP): Enraged speed boost, Double Cleave combo, and unparryable Leaping Shockwave!

enum BossState {
	DORMANT,
	INTRO,
	APPROACH,
	WINDUP,
	ATTACK,
	LEAP_WINDUP,
	LEAP_AIR,
	RECOVER,
}

@export var boss_name: String = "THE SIEGE-WARDEN"
@export var move_speed: float = 3.8
@export var arena_min_x: float = 32.5
@export var arena_max_x: float = 50.8

@onready var weapon_hitbox: Hitbox = $VisualPivot/WeaponHitbox
@onready var shockwave_hitbox: Hitbox = $ShockwaveHitbox

var boss_state: BossState = BossState.DORMANT
var phase: int = 1
var _state_timer: float = 0.0
var _aura_timer: float = 0.0
var _current_move: String = "cleave"
var _combo_follow_up: bool = false
var _leap_target_x: float = 0.0


func _enemy_ready() -> void:
	is_boss = true
	weapon_hitbox.source_owner = self
	shockwave_hitbox.source_owner = self
	health.health_changed.connect(_on_boss_hp_changed)
	if GameState.boss_is_dead:
		is_dead = true
		visible = false
		hurtbox.set_deferred("monitorable", false)
		hurtbox.set_deferred("monitoring", false)
		set_collision_layer_value(3, false)


func activate_boss() -> void:
	if is_dead or boss_state != BossState.DORMANT:
		return
	face_player()
	boss_state = BossState.INTRO
	_state_timer = 1.95
	GameState.boss_started.emit(boss_name, health.max_hp)
	GameState.boss_health_changed.emit(health.current_hp, health.max_hp)
	GameState.boss_intro_started.emit(global_position + Vector3(0.0, 1.9, 0.0), boss_name, "Risen Commander of the Iron Wall", 2.2)
	model_rig.play_anim("Idle_Roar", 1.0, true)
	model_rig.flash_hit(Color(1.0, 0.55, 0.2), 0.30)
	VFXManager.spawn_shockwave(global_position, 2.5, Color(0.68, 0.42, 1.0))
	SoundManager.play("boss_roar", 0.0, 0.96, 0.02)
	GameState.request_camera_shake(0.32, 0.35)
	SettingsManager.trigger_rumble(0.45, 0.70, 0.25)


func _enemy_physics(delta: float) -> void:
	global_position.x = clampf(global_position.x, arena_min_x, arena_max_x)

	if boss_state == BossState.DORMANT:
		velocity.x = 0.0
		model_rig.play_anim("Idle")
		return

	if boss_state == BossState.INTRO:
		velocity.x = 0.0
		_state_timer -= delta
		if _state_timer <= 0.0:
			boss_state = BossState.APPROACH
		return

	if player_ref == null or player_ref.state == Player.State.DEAD:
		boss_state = BossState.DORMANT
		return

	# Check Phase 2 transition at 50% HP
	if phase == 1 and health.current_hp <= health.max_hp * 0.5:
		phase = 2
		model_rig.flash_hit(Color(1.0, 0.35, 0.12), 0.40)
		SoundManager.play("boss_roar", 0.0, 0.90, 0.02)
		VFXManager.spawn_shockwave(global_position, 2.8, Color(1.0, 0.35, 0.12))
		GameState.request_camera_shake(0.45, 0.35)
		GameState.banner_requested.emit("THE BINDING SURGES", "Phase II — The Siege-Warden unleashes his Leaping Slam!", Color(0.95, 0.42, 0.18))

	# Subtle Phase 2 ember aura bursts
	if phase == 2:
		_aura_timer -= delta
		if _aura_timer <= 0.0:
			_aura_timer = 0.42
			VFXManager.spawn_hit_burst(global_position + Vector3(0.0, 1.8, 0.0), Color(1.0, 0.42, 0.14), 5, 2.6)

	match boss_state:
		BossState.APPROACH:
			_do_approach(delta)
		BossState.WINDUP:
			_do_windup(delta)
		BossState.ATTACK:
			_do_attack(delta)
		BossState.LEAP_WINDUP:
			_state_timer -= delta
			velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
			if _state_timer <= 0.0:
				boss_state = BossState.LEAP_AIR
				var clamped_target := clampf(_leap_target_x, arena_min_x + 1.0, arena_max_x - 1.0)
				var dx := clampf(clamped_target - global_position.x, -8.5, 8.5)
				velocity.x = dx * 1.45
				velocity.y = 11.2
				model_rig.play_anim("Jump", 1.0, true)
				SoundManager.play("jump", -3.0, 0.65)
		BossState.LEAP_AIR:
			if is_on_floor() and velocity.y <= 0.0:
				_trigger_shockwave_landing()
		BossState.RECOVER:
			_state_timer -= delta
			velocity.x = move_toward(velocity.x, 0.0, 22.0 * delta)
			model_rig.play_anim("Idle")
			if _state_timer <= 0.0:
				boss_state = BossState.APPROACH


func _do_approach(delta: float) -> void:
	face_player()
	var dist := absf(player_ref.global_position.x - global_position.x)
	var speed := move_speed * (1.24 if phase == 2 else 1.0)

	# Choose attack based on distance and phase
	if phase == 2 and dist > 6.2 and dist < 12.0 and randf() < 0.032:
		_start_leap_slam()
		return
	if phase == 2 and dist <= 2.2 and randf() < 0.045:
		# Phase 2 Backstep Sweep to punish hugging the boss
		velocity.x = -float(facing) * 6.4
		_start_melee("cleave")
		return
	if dist <= 3.1:
		_start_melee("cleave")
		return
	if dist <= 4.8 and randf() < 0.045:
		_start_melee("slam")
		return

	velocity.x = move_toward(velocity.x, float(facing) * speed, 20.0 * delta)
	model_rig.play_anim("Run", 0.9 if phase == 1 else 1.15)


func _start_melee(move_type: String) -> void:
	face_player()
	_current_move = move_type
	_combo_follow_up = (phase == 2 and move_type == "cleave")
	boss_state = BossState.WINDUP
	var speed_factor := 0.82 if phase == 2 else 1.0
	_state_timer = (0.55 if move_type == "cleave" else 0.78) * speed_factor
	model_rig.play_anim("Windup", 1.0 / speed_factor, true)
	model_rig.flash_hit(Color(1.0, 0.55, 0.22), 0.16)
	VFXManager.spawn_telegraph_glint(global_position + Vector3(float(facing) * 0.8, 2.55, 0.0), Color(1.0, 0.50, 0.18))
	SoundManager.play("telegraph_glint", -4.5, 0.82)


func _do_windup(delta: float) -> void:
	_state_timer -= delta
	velocity.x = move_toward(velocity.x, 0.0, 24.0 * delta)
	if _state_timer > 0.0:
		return

	boss_state = BossState.ATTACK
	if _current_move == "cleave":
		weapon_hitbox.configure(24.0, 24.0, 6.5, true)
		_state_timer = 0.20
		velocity.x = float(facing) * 5.2
		model_rig.play_anim("AttackLight1", 1.0, true)
		SoundManager.play("sword_heavy", -2.0, 0.85)
		VFXManager.spawn_slash_arc(global_position + Vector3(0.0, 0.6, 0.0), facing, true, Color(1.0, 0.55, 0.22))
	else:
		weapon_hitbox.configure(34.0, 38.0, 9.5, true)
		_state_timer = 0.24
		velocity.x = float(facing) * 6.5
		model_rig.play_anim("AttackHeavy", 1.0, true)
		SoundManager.play("sword_heavy", -0.5, 0.72)
		VFXManager.spawn_slash_arc(global_position + Vector3(0.0, 0.7, 0.0), facing, true, Color(1.0, 0.35, 0.14))
		GameState.request_camera_shake(0.28, 0.18)

	weapon_hitbox.set_active(true)


func _do_attack(delta: float) -> void:
	_state_timer -= delta
	velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
	if _state_timer > 0.0:
		return

	weapon_hitbox.set_active(false)
	shockwave_hitbox.set_active(false)

	if _combo_follow_up:
		_combo_follow_up = false
		face_player()
		_current_move = "slam"
		boss_state = BossState.WINDUP
		_state_timer = 0.42
		model_rig.play_anim("Windup", 1.3, true)
		model_rig.flash_hit(Color(1.0, 0.35, 0.15), 0.14)
		VFXManager.spawn_telegraph_glint(global_position + Vector3(float(facing) * 0.8, 2.55, 0.0), Color(1.0, 0.35, 0.14))
		return

	boss_state = BossState.RECOVER
	_state_timer = 0.85 if phase == 1 else 0.62


func _start_leap_slam() -> void:
	face_player()
	_leap_target_x = player_ref.global_position.x
	boss_state = BossState.LEAP_WINDUP
	_state_timer = 0.55
	model_rig.play_anim("Windup", 1.0, true)
	model_rig.flash_hit(Color(1.0, 0.25, 0.10), 0.28)


func _trigger_shockwave_landing() -> void:
	velocity.x = 0.0
	boss_state = BossState.ATTACK
	_current_move = "shockwave"
	_combo_follow_up = false
	_state_timer = 0.22
	shockwave_hitbox.configure(30.0, 40.0, 10.0, false)
	shockwave_hitbox.set_active(true)
	model_rig.play_anim("AttackHeavy", 1.0, true)
	SoundManager.play("boss_roar", 0.5, 0.80, 0.03)
	VFXManager.spawn_shockwave(global_position, 3.3, Color(1.0, 0.42, 0.15))
	GameState.request_camera_shake(0.55, 0.32)
	SettingsManager.trigger_rumble(0.65, 0.90, 0.28)


func _cancel_active_attack() -> void:
	weapon_hitbox.set_active(false)
	shockwave_hitbox.set_active(false)
	_combo_follow_up = false
	if boss_state != BossState.DORMANT:
		boss_state = BossState.RECOVER
		_state_timer = 0.5


func _on_boss_hp_changed(current_hp: float, max_hp: float) -> void:
	if boss_state != BossState.DORMANT:
		GameState.boss_health_changed.emit(current_hp, max_hp)


func _on_enemy_died() -> void:
	GameState.boss_is_dead = true
	GameState.skill_points += 1
	GameState.skills_changed.emit()
	GameState.unlock_codex_entry("lore_unbound_rebellion")
	GameState.boss_defeated.emit(boss_name)
	SoundManager.play("sanctuary_rest", 0.0, 0.82, 0.0)
	GameState.request_camera_shake(0.6, 0.45)
	SettingsManager.trigger_rumble(0.8, 1.0, 0.35)
	GameState.banner_requested.emit("COMMANDER UNBOUND", "The Siege-Warden has fallen (+500 Soul-Ash • +1 Skill Point)", Color(0.95, 0.84, 0.48))


func _on_enemy_reset() -> void:
	boss_state = BossState.DORMANT
	phase = 1
	_combo_follow_up = false
	weapon_hitbox.set_active(false)
	shockwave_hitbox.set_active(false)
