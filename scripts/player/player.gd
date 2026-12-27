class_name Player
extends CharacterBody3D
## 2.5D Soulslike Hero controller with:
## - 4 Swappable Weapons (Broadsword, Greatsword, Halberd, Warhammer) with dynamic reach & moveset timing
## - Equip Load Roll Tiers (Light / Mid / Heavy Roll)
## - Two-Handing Stance Toggle (1H Shield Guard vs 2H Heavy Damage & Poise)
## - Air / Plunging Attacks, Dedicated Riposte Finishers on Staggered Foes, and Gamepad Rumble!

signal stamina_changed(current: float, maximum: float)
signal parry_succeeded()

enum State {
	LOCOMOTION,
	ROLL,
	ATTACK,
	PLUNGE,
	RIPOSTE,
	HEAL,
	HURT,
	DEAD,
}

@export_group("Movement")
@export var move_speed: float = 6.2
@export var block_move_speed: float = 2.6
@export var jump_velocity: float = 11.6
@export var gravity: float = 28.0
@export var coyote_time: float = 0.12
@export var jump_buffer_time: float = 0.12

@export_group("Combat & Stamina")
@export var stamina_regen_rate: float = 34.0
@export var stamina_regen_delay: float = 0.65
@export var roll_speed: float = 10.5
@export var roll_duration: float = 0.36
@export var roll_iframes: float = 0.27
@export var roll_stamina_cost: float = 22.0

@onready var health: HealthComponent = $HealthComponent
@onready var visual_pivot: Node3D = $VisualPivot
@onready var model_rig: ModelRig = $VisualPivot/ModelRig
@onready var weapon_hitbox: Hitbox = $VisualPivot/WeaponHitbox
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var interact_area: Area3D = $InteractArea

var state: State = State.LOCOMOTION
var facing: int = 1
var max_stamina: float = 100.0
var current_stamina: float = 100.0
var is_blocking: bool = false
var is_in_menu: bool = false

var _stamina_delay_timer: float = 0.0
var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _menu_grace_timer: float = 0.0
var _footstep_timer: float = 0.0
var _was_on_floor: bool = true
var _state_timer: float = 0.0
var _roll_active_duration: float = 0.36
var _roll_active_iframes: float = 0.27
var _roll_active_speed: float = 10.5
var _roll_is_heavy: bool = false
var _parry_timer: float = 0.0
var _combo_step: int = 0
var _combo_reset_timer: float = 0.0
var _attack_buffered: String = ""
var _attack_stage: String = ""
var _attack_is_heavy: bool = false
var _plunge_impacted: bool = false
var _riposte_target: EnemyBase = null
var _riposte_struck: bool = false
var _heal_applied: bool = false
var _nearby_interactables: Array[Node] = []


func set_in_menu(active: bool) -> void:
	is_in_menu = active
	if not active:
		_menu_grace_timer = 0.20


func _ready() -> void:
	add_to_group("player")
	axis_lock_linear_z = true
	axis_lock_angular_x = true
	axis_lock_angular_y = true
	axis_lock_angular_z = true

	weapon_hitbox.source_owner = self
	hurtbox.owner_node = self
	hurtbox.hit_received.connect(_on_hit_received)
	health.died.connect(_on_died)
	interact_area.area_entered.connect(_on_interact_area_entered)
	interact_area.area_exited.connect(_on_interact_area_exited)

	GameState.stats_changed.connect(_sync_stats_from_game_state)
	GameState.equipment_changed.connect(_sync_weapon_hitbox)
	GameState.sanctuary_rested.connect(_on_sanctuary_rested)

	_sync_stats_from_game_state()
	_sync_weapon_hitbox()
	health.reset_full()
	current_stamina = max_stamina
	stamina_changed.emit(current_stamina, max_stamina)
	global_position = Vector3(GameState.spawn_position.x, GameState.spawn_position.y, 0.0)


func _sync_weapon_hitbox() -> void:
	var w := GameState.get_weapon_data()
	var reach := float(w.get("reach", 1.45))
	var shape_node := weapon_hitbox.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if shape_node != null and shape_node.shape is BoxShape3D:
		var box := (shape_node.shape as BoxShape3D).duplicate() as BoxShape3D
		box.size = Vector3(reach, 1.25, 1.35)
		shape_node.shape = box
		shape_node.position = Vector3(reach * 0.55 + 0.25, 1.05, 0.0)


func _physics_process(delta: float) -> void:
	global_position.z = 0.0

	if is_in_menu:
		velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
		if not is_on_floor():
			velocity.y -= gravity * delta
		move_and_slide()
		model_rig.play_anim("Idle_TwoHand" if GameState.two_handing else "Idle")
		return

	if _menu_grace_timer > 0.0:
		_menu_grace_timer -= delta

	_update_timers(delta)
	_update_interact_prompt()

	var on_floor_now := is_on_floor()
	if on_floor_now and not _was_on_floor and velocity.y <= -4.5 and state != State.PLUNGE:
		_play_footstep("land_stone", -4.5)
		VFXManager.spawn_dust_puff(global_position, 0.0, 1.15)
	_was_on_floor = on_floor_now

	if not on_floor_now:
		velocity.y -= gravity * delta
	else:
		_coyote_timer = coyote_time

	match state:
		State.LOCOMOTION:
			_process_locomotion(delta)
		State.ROLL:
			_process_roll(delta)
		State.ATTACK:
			_process_attack(delta)
		State.PLUNGE:
			_process_plunge(delta)
		State.RIPOSTE:
			_process_riposte(delta)
		State.HEAL:
			_process_heal(delta)
		State.HURT:
			_process_hurt(delta)
		State.DEAD:
			velocity.x = move_toward(velocity.x, 0.0, 18.0 * delta)

	move_and_slide()
	global_position.z = 0.0


func _play_footstep(sfx_name: String, base_db: float) -> void:
	var vol := SettingsManager.footstep_volume
	if vol <= 0.01:
		return
	SoundManager.play(sfx_name, base_db + linear_to_db(vol))


func _update_timers(delta: float) -> void:
	if _coyote_timer > 0.0:
		_coyote_timer -= delta
	if _jump_buffer_timer > 0.0:
		_jump_buffer_timer -= delta
	if _parry_timer > 0.0:
		_parry_timer -= delta
	if _combo_reset_timer > 0.0:
		_combo_reset_timer -= delta
		if _combo_reset_timer <= 0.0:
			_combo_step = 0

	if _stamina_delay_timer > 0.0:
		_stamina_delay_timer -= delta
	elif state == State.LOCOMOTION and current_stamina < max_stamina:
		var regen_mult := 1.15 if GameState.has_skill("fleet_foot") else 1.0
		var rate := stamina_regen_rate * regen_mult * (0.35 if is_blocking else 1.0)
		current_stamina = min(max_stamina, current_stamina + rate * delta)
		stamina_changed.emit(current_stamina, max_stamina)


func _process_locomotion(delta: float) -> void:
	# Interaction check (Watch-Holdout, Lever, Mist, Loot Chest, Soul-Ash)
	if _menu_grace_timer <= 0.0 and Input.is_action_just_pressed("interact"):
		var target := _get_closest_interactable()
		if target != null and target.has_method("interact"):
			target.interact(self)
			return

	# Two-Handing Stance Toggle
	if _menu_grace_timer <= 0.0 and Input.is_action_just_pressed("toggle_two_hand"):
		var now_2h := GameState.toggle_two_handing()
		VFXManager.spawn_damage_number(
			global_position + Vector3(0.0, 0.4, 0.0),
			"TWO-HAND STANCE" if now_2h else "ONE-HAND + SHIELD",
			Color(0.95, 0.84, 0.50),
			false
		)

	# Block & Timed Parry
	if _menu_grace_timer <= 0.0 and Input.is_action_just_pressed("block"):
		is_blocking = true
		_parry_timer = SettingsManager.get_parry_window()
		model_rig.play_anim("Parry", 1.0, true)
		model_rig.flash_hit(Color(0.95, 0.85, 0.45), 0.08)
	elif Input.is_action_pressed("block"):
		is_blocking = true
	else:
		is_blocking = false

	# Action triggers (Roll, Heal, Riposte, Air Plunge, Light/Heavy Attack)
	if _menu_grace_timer <= 0.0:
		if Input.is_action_just_pressed("dodge") and is_on_floor():
			var roll_cost := _get_roll_stamina_cost()
			if _consume_stamina(roll_cost):
				_start_roll()
				return
		if Input.is_action_just_pressed("heal") and is_on_floor() and GameState.current_flasks > 0:
			_start_heal()
			return

		var pressed_heavy := Input.is_action_just_pressed("attack_heavy")
		var pressed_light := Input.is_action_just_pressed("attack_light")
		if pressed_light or pressed_heavy:
			# 1. Plunging Attack if airborne!
			if not is_on_floor():
				var w_air := GameState.get_weapon_data()
				if _consume_stamina(float(w_air["stamina_light"])):
					_start_plunge()
					return

			# 2. Dedicated Riposte Finisher if a staggered/parried enemy is right in front!
			var riposte_enemy := _find_riposte_target()
			if riposte_enemy != null:
				_start_riposte(riposte_enemy)
				return

			# 3. Standard Weapon Light or Heavy Attack
			var w := GameState.get_weapon_data()
			var stam_cost := float(w["stamina_heavy"] if pressed_heavy else w["stamina_light"])
			if _consume_stamina(stam_cost):
				_start_attack(pressed_heavy)
				return

	# Horizontal movement
	var input_dir := Input.get_axis("move_left", "move_right")
	var speed := block_move_speed if is_blocking else move_speed
	if absf(input_dir) > 0.1:
		velocity.x = move_toward(velocity.x, signf(input_dir) * speed, 42.0 * delta)
		if not is_blocking:
			_set_facing(1 if input_dir > 0.0 else -1)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 48.0 * delta)

	# Jump with coyote time, jump buffering, and variable jump height
	if Input.is_action_just_pressed("jump"):
		_jump_buffer_timer = jump_buffer_time
	if Input.is_action_just_released("jump") and velocity.y > 4.2:
		velocity.y *= 0.56

	if _jump_buffer_timer > 0.0 and _coyote_timer > 0.0:
		velocity.y = jump_velocity
		_jump_buffer_timer = 0.0
		_coyote_timer = 0.0
		is_blocking = false
		SoundManager.play("jump", -6.0)
		VFXManager.spawn_dust_puff(global_position, float(facing), 0.9)

	# Animations & footsteps
	if not is_on_floor():
		model_rig.play_anim("Jump")
		_footstep_timer = 0.05
	elif is_blocking:
		if _parry_timer <= 0.0:
			model_rig.play_anim("Block")
		_footstep_timer = 0.1
	elif absf(velocity.x) > 0.8:
		model_rig.play_anim("Run")
		_footstep_timer -= delta
		if _footstep_timer <= 0.0:
			_footstep_timer = 0.30
			_play_footstep("footstep_stone", -8.5)
	else:
		model_rig.play_anim("Idle_TwoHand" if GameState.two_handing else "Idle")
		_footstep_timer = 0.08


func _get_roll_stamina_cost() -> float:
	match GameState.get_roll_tier():
		"LIGHT":
			return roll_stamina_cost * 0.85
		"HEAVY":
			return roll_stamina_cost * 1.25
		_:
			return roll_stamina_cost


func _start_roll() -> void:
	is_blocking = false
	state = State.ROLL

	var tier := GameState.get_roll_tier()
	_roll_is_heavy = (tier == "HEAVY")
	match tier:
		"LIGHT":
			_roll_active_duration = 0.31
			_roll_active_iframes = 0.30
			_roll_active_speed = roll_speed * 1.18
		"HEAVY":
			_roll_active_duration = 0.48
			_roll_active_iframes = 0.21
			_roll_active_speed = roll_speed * 0.72
		_:
			_roll_active_duration = roll_duration
			_roll_active_iframes = roll_iframes
			_roll_active_speed = roll_speed

	_state_timer = _roll_active_duration
	health.is_invulnerable = true

	var input_dir := Input.get_axis("move_left", "move_right")
	if absf(input_dir) > 0.1:
		_set_facing(1 if input_dir > 0.0 else -1)
	velocity.x = float(facing) * _roll_active_speed
	model_rig.play_anim("Roll", 1.18 if tier == "LIGHT" else (0.76 if tier == "HEAVY" else 1.0), true)
	SoundManager.play("dodge_roll", -5.0, 1.12 if tier == "LIGHT" else (0.82 if tier == "HEAVY" else 1.0))
	VFXManager.spawn_dust_puff(global_position, float(facing), 1.2 if _roll_is_heavy else 0.85)


func _process_roll(delta: float) -> void:
	_state_timer -= delta
	var elapsed := _roll_active_duration - _state_timer
	if elapsed >= _roll_active_iframes:
		health.is_invulnerable = false
	velocity.x = move_toward(velocity.x, float(facing) * _roll_active_speed * 0.55, 16.0 * delta)

	if _state_timer <= 0.0:
		health.is_invulnerable = false
		if _roll_is_heavy:
			_play_footstep("land_stone", -3.0)
			VFXManager.spawn_dust_puff(global_position, 0.0, 1.35)
			GameState.request_camera_shake(0.10, 0.08)
		state = State.LOCOMOTION


func _try_auto_face_enemy() -> void:
	if not SettingsManager.auto_face_target:
		return
	var best_dx := 4.5
	var best_dir := 0
	for node in get_tree().get_nodes_in_group("enemies"):
		if node is EnemyBase and not (node as EnemyBase).is_dead:
			var dx := (node as Node3D).global_position.x - global_position.x
			var dy := absf((node as Node3D).global_position.y - global_position.y)
			if dy < 2.2 and absf(dx) < best_dx:
				best_dx = absf(dx)
				best_dir = 1 if dx >= 0.0 else -1
	if best_dir != 0:
		_set_facing(best_dir)


func _find_riposte_target() -> EnemyBase:
	var best: EnemyBase = null
	var best_dist := 2.45
	for node in get_tree().get_nodes_in_group("enemies"):
		if node is EnemyBase:
			var enemy := node as EnemyBase
			if not enemy.is_dead and enemy.is_staggered:
				var d := global_position.distance_to(enemy.global_position)
				if d <= best_dist:
					best_dist = d
					best = enemy
	return best


func _start_riposte(target: EnemyBase) -> void:
	is_blocking = false
	state = State.RIPOSTE
	_riposte_target = target
	_riposte_struck = false
	_state_timer = 0.56
	health.is_invulnerable = true

	var dx := target.global_position.x - global_position.x
	if absf(dx) > 0.05:
		_set_facing(1 if dx > 0.0 else -1)
	velocity.x = float(facing) * 4.5
	model_rig.play_anim("AttackRiposte", 1.0, true)
	model_rig.flash_hit(Color(1.0, 0.90, 0.42), 0.16)
	SoundManager.play("sword_heavy", -2.5, 1.15)


func _process_riposte(delta: float) -> void:
	_state_timer -= delta
	velocity.x = move_toward(velocity.x, 0.0, 18.0 * delta)

	if not _riposte_struck and _state_timer <= 0.34:
		_riposte_struck = true
		if is_instance_valid(_riposte_target) and not _riposte_target.is_dead:
			var w := GameState.get_weapon_data()
			var base_dmg := float(w["heavy_dmg"]) * GameState.get_attack_multiplier() * 1.95 * GameState.get_crit_multiplier()
			_riposte_target.receive_riposte(base_dmg, float(facing))
			SoundManager.play("riposte_crit", 0.0, 1.0, 0.02)
			VFXManager.spawn_parry_ring(_riposte_target.global_position + Vector3(0.0, 1.15, 0.0))
			VFXManager.spawn_slash_arc(global_position, facing, true, Color(1.0, 0.88, 0.36))
			GameState.trigger_hitstop(0.11, 0.05)
			GameState.request_camera_shake(0.45, 0.28)
			SettingsManager.trigger_rumble(0.7, 1.0, 0.26)

	if _state_timer <= 0.0:
		health.is_invulnerable = false
		_riposte_target = null
		state = State.LOCOMOTION


func _start_plunge() -> void:
	is_blocking = false
	state = State.PLUNGE
	_plunge_impacted = false
	_state_timer = 0.90
	var w := GameState.get_weapon_data()
	var dmg := float(w["heavy_dmg"]) * 1.25 * GameState.get_attack_multiplier() * GameState.get_crit_multiplier()
	var poise := float(w["heavy_poise"]) * 1.35 * GameState.get_poise_multiplier()
	weapon_hitbox.configure(dmg, poise, 9.5, false)
	weapon_hitbox.set_active(true)
	velocity.x = float(facing) * 2.8
	velocity.y = minf(velocity.y, -14.5)
	model_rig.play_anim("AttackPlunge", 1.0, true)
	SoundManager.play("sword_heavy", -2.5, 1.10)


func _process_plunge(delta: float) -> void:
	_state_timer -= delta
	if not _plunge_impacted:
		velocity.y -= gravity * 0.65 * delta
		if is_on_floor() or _state_timer <= 0.25:
			_plunge_impacted = true
			_state_timer = 0.28
			velocity.x = 0.0
			weapon_hitbox.set_active(false)
			_play_footstep("land_stone", -1.5)
			VFXManager.spawn_shockwave(global_position, 1.9, Color(1.0, 0.72, 0.32))
			GameState.request_camera_shake(0.32, 0.20)
			SettingsManager.trigger_rumble(0.45, 0.80, 0.18)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 24.0 * delta)
		if _state_timer <= 0.0:
			state = State.LOCOMOTION


func _start_attack(is_heavy: bool) -> void:
	is_blocking = false
	state = State.ATTACK
	_attack_is_heavy = is_heavy
	_attack_buffered = ""
	_attack_stage = "windup"

	var input_dir := Input.get_axis("move_left", "move_right")
	if absf(input_dir) > 0.1:
		_set_facing(1 if input_dir > 0.0 else -1)
	else:
		_try_auto_face_enemy()

	var w := GameState.get_weapon_data()
	var spd := float(w["speed"])
	var dmg_mult := GameState.get_attack_multiplier()
	var poise_mult := GameState.get_poise_multiplier()

	if is_heavy:
		_combo_step = 0
		_state_timer = 0.24 / spd
		weapon_hitbox.configure(float(w["heavy_dmg"]) * dmg_mult, float(w["heavy_poise"]) * poise_mult, 8.2, false)
		model_rig.play_anim("Windup", 1.2 * spd, true)
	else:
		_combo_step = (_combo_step % 2) + 1
		_combo_reset_timer = 0.90
		_state_timer = 0.11 / spd
		var base_l := float(w["light_dmg"]) * (1.0 if _combo_step == 1 else 1.15)
		weapon_hitbox.configure(base_l * dmg_mult, float(w["light_poise"]) * poise_mult, 4.8, false)
		model_rig.play_anim("Windup", 1.8 * spd, true)

	velocity.x = float(facing) * (3.2 if is_heavy else 2.2)


func _process_attack(delta: float) -> void:
	_state_timer -= delta
	velocity.x = move_toward(velocity.x, 0.0, 18.0 * delta)

	if _attack_stage != "windup":
		if Input.is_action_just_pressed("attack_light"):
			_attack_buffered = "light"
		elif Input.is_action_just_pressed("attack_heavy"):
			_attack_buffered = "heavy"
		elif Input.is_action_just_pressed("dodge"):
			_attack_buffered = "roll"

	if _state_timer > 0.0:
		return

	var w := GameState.get_weapon_data()
	var spd := float(w["speed"])
	var reach_scale := float(w["reach"]) / 1.45

	match _attack_stage:
		"windup":
			_attack_stage = "active"
			weapon_hitbox.set_active(true)
			velocity.x = float(facing) * (4.5 if _attack_is_heavy else 2.8)
			if _attack_is_heavy:
				_state_timer = 0.16 / spd
				model_rig.play_anim("AttackHeavy", spd, true)
				SoundManager.play("sword_heavy", -2.5, clampf(spd, 0.72, 1.12))
				VFXManager.spawn_slash_arc(global_position, facing, true, Color(1.0, 0.68, 0.30), reach_scale)
				SettingsManager.trigger_rumble(0.25, 0.45, 0.10)
			else:
				_state_timer = 0.12 / spd
				model_rig.play_anim("AttackLight1" if _combo_step == 1 else "AttackLight2", spd, true)
				SoundManager.play("sword_swing", -3.0, clampf(spd, 0.78, 1.15))
				VFXManager.spawn_slash_arc(global_position, facing, false, Color(0.88, 0.92, 1.0), reach_scale)
		"active":
			_attack_stage = "recovery"
			weapon_hitbox.set_active(false)
			_state_timer = (0.30 if _attack_is_heavy else 0.16) / spd
		"recovery":
			state = State.LOCOMOTION
			if _attack_buffered == "roll" and is_on_floor() and _consume_stamina(_get_roll_stamina_cost()):
				_start_roll()
			elif _attack_buffered == "heavy" and _consume_stamina(float(w["stamina_heavy"])):
				_start_attack(true)
			elif _attack_buffered == "light" and _consume_stamina(float(w["stamina_light"])):
				_start_attack(false)


func _start_heal() -> void:
	is_blocking = false
	state = State.HEAL
	_state_timer = 0.55
	_heal_applied = false
	velocity.x *= 0.25
	model_rig.play_anim("Heal", 1.0, true)


func _process_heal(delta: float) -> void:
	_state_timer -= delta
	velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
	if not _heal_applied and _state_timer <= 0.25:
		_heal_applied = true
		if GameState.consume_flask():
			var heal_ratio := 0.70 if GameState.has_skill("extra_flask") else 0.55
			var amount := health.max_hp * heal_ratio
			health.heal(amount)
			model_rig.flash_hit(Color(0.95, 0.72, 0.25), 0.16)
			SoundManager.play("heal_flask", -2.0, 1.0, 0.03)
			VFXManager.spawn_heal_swirl(global_position)
			VFXManager.spawn_damage_number(global_position, "+%d HP" % int(round(amount)), Color(0.45, 0.96, 0.52), false)
	if _state_timer <= 0.0:
		state = State.LOCOMOTION


func _process_hurt(delta: float) -> void:
	_state_timer -= delta
	velocity.x = move_toward(velocity.x, 0.0, 18.0 * delta)
	if _state_timer <= 0.0:
		state = State.LOCOMOTION


func _on_hit_received(hitbox: Hitbox) -> void:
	if state == State.DEAD or health.is_invulnerable:
		return

	var hit_dir: float = signf(global_position.x - hitbox.global_position.x)
	if hit_dir == 0.0:
		hit_dir = -float(facing)
	var facing_attacker := (hit_dir == -float(facing))

	# 1. Check Timed Parry!
	if is_blocking and _parry_timer > 0.0 and hitbox.parryable and facing_attacker:
		_parry_timer = 0.0
		model_rig.flash_hit(Color(1.0, 0.92, 0.45), 0.18)
		SoundManager.play("parry_clang", 0.0, 1.0, 0.03)
		VFXManager.spawn_parry_ring(global_position + Vector3(float(facing) * 0.55, 1.05, 0.0))
		VFXManager.spawn_damage_number(global_position, "PARRY!", Color(1.0, 0.90, 0.36), true)
		GameState.trigger_hitstop(0.095, 0.05)
		GameState.request_camera_shake(0.35, 0.22)
		SettingsManager.trigger_rumble(0.8, 0.9, 0.20)
		parry_succeeded.emit()
		if hitbox.source_owner != null and hitbox.source_owner.has_method("on_parried"):
			hitbox.source_owner.on_parried()
		return

	var incoming_dmg := hitbox.damage * SettingsManager.get_incoming_damage_scale() * (1.0 - GameState.get_armor_damage_reduction())

	# 2. Check Shield Block (1H + Shield) or Weapon Guard (2H / No Shield)
	if is_blocking and facing_attacker:
		var has_shield := GameState.shield_equipped and not GameState.two_handing
		var stam_factor := 0.85 if has_shield else 1.15
		if GameState.has_skill("tower_guard"):
			stam_factor *= 0.75
		var chip_ratio := 0.12 if has_shield else 0.40
		var stamina_cost := incoming_dmg * stam_factor
		if current_stamina >= stamina_cost:
			_consume_stamina(stamina_cost)
			health.apply_damage(incoming_dmg * chip_ratio, 0.0, hit_dir)
			velocity.x = hit_dir * hitbox.knockback_force * 0.65
			model_rig.flash_hit(Color(0.55, 0.78, 1.0), 0.10)
			SoundManager.play("block_clang", -2.0, 1.0 if has_shield else 1.18)
			VFXManager.spawn_hit_burst(global_position + Vector3(float(facing) * 0.45, 1.0, 0.0), Color(0.55, 0.82, 1.0), 10, 5.0)
			VFXManager.spawn_damage_number(global_position, "BLOCKED" if has_shield else "GUARDED", Color(0.65, 0.85, 1.0), false)
			GameState.request_camera_shake(0.14, 0.10)
			SettingsManager.trigger_rumble(0.35, 0.25, 0.10)
			return
		else:
			current_stamina = 0.0
			stamina_changed.emit(current_stamina, max_stamina)
			is_blocking = false

	# 3. Full Hit Taken
	weapon_hitbox.set_active(false)
	var applied := health.apply_damage(incoming_dmg, hitbox.poise_damage, hit_dir)
	if applied and state != State.DEAD:
		state = State.HURT
		_state_timer = 0.28
		velocity.x = hit_dir * hitbox.knockback_force
		velocity.y = max(velocity.y, 2.2)
		model_rig.play_anim("Hurt", 1.0, true)
		model_rig.flash_hit(Color(1.0, 0.22, 0.18), 0.14)
		SoundManager.play("player_hurt", -1.5, GameState.get_voice_pitch())
		VFXManager.spawn_hit_burst(global_position + Vector3(0.0, 1.0, 0.0), Color(0.95, 0.22, 0.18), 14, 5.5)
		VFXManager.spawn_damage_number(global_position, "-%d" % int(round(incoming_dmg)), Color(1.0, 0.34, 0.30), false)
		GameState.request_camera_shake(0.24, 0.16)
		SettingsManager.trigger_rumble(0.55, 0.75, 0.18)


func _on_died() -> void:
	state = State.DEAD
	weapon_hitbox.set_active(false)
	health.is_invulnerable = true
	model_rig.play_anim("Death", 1.0, true)
	SoundManager.play("player_death", -1.0, 1.0, 0.0)
	SettingsManager.trigger_rumble(0.8, 1.0, 0.40)
	GameState.handle_player_death(global_position, get_parent())

	await get_tree().create_timer(2.4).timeout
	_respawn_at_sanctuary()


func _respawn_at_sanctuary() -> void:
	global_position = GameState.spawn_position
	velocity = Vector3.ZERO
	state = State.LOCOMOTION
	health.is_invulnerable = false
	health.reset_full()
	current_stamina = max_stamina
	stamina_changed.emit(current_stamina, max_stamina)
	GameState.refill_flasks()
	GameState.sanctuary_rested.emit()
	model_rig.play_anim("Idle_TwoHand" if GameState.two_handing else "Idle", 1.0, true)


func _consume_stamina(amount: float) -> bool:
	if current_stamina <= 0.0:
		return false
	current_stamina = max(0.0, current_stamina - amount)
	_stamina_delay_timer = stamina_regen_delay
	stamina_changed.emit(current_stamina, max_stamina)
	return true


func _set_facing(dir: int) -> void:
	if dir == 0 or dir == facing:
		return
	facing = dir
	visual_pivot.rotation.y = 0.0 if facing > 0 else PI


func _sync_stats_from_game_state() -> void:
	health.set_max_hp(GameState.get_max_hp(), false)
	max_stamina = GameState.get_max_stamina()
	current_stamina = min(current_stamina, max_stamina)
	stamina_changed.emit(current_stamina, max_stamina)


func _on_sanctuary_rested() -> void:
	health.set_max_hp(GameState.get_max_hp(), true)
	max_stamina = GameState.get_max_stamina()
	current_stamina = max_stamina
	stamina_changed.emit(current_stamina, max_stamina)


func _on_interact_area_entered(area: Area3D) -> void:
	var owner_obj := area.get_parent()
	if owner_obj != null and owner_obj.has_method("interact") and owner_obj not in _nearby_interactables:
		_nearby_interactables.append(owner_obj)


func _on_interact_area_exited(area: Area3D) -> void:
	var owner_obj := area.get_parent()
	_nearby_interactables.erase(owner_obj)


func _get_closest_interactable() -> Node:
	var best: Node = null
	var best_dist := INF
	for i in range(_nearby_interactables.size() - 1, -1, -1):
		var obj := _nearby_interactables[i]
		if not is_instance_valid(obj):
			_nearby_interactables.remove_at(i)
			continue
		if obj is Node3D:
			var d := global_position.distance_to(obj.global_position)
			if d < best_dist:
				best_dist = d
				best = obj
	return best


func _update_interact_prompt() -> void:
	if state == State.DEAD or is_in_menu:
		GameState.prompt_changed.emit("")
		return
	var riposte_enemy := _find_riposte_target()
	if riposte_enemy != null:
		GameState.prompt_changed.emit("[%s] RIPOSTE EXECUTION!" % SettingsManager.get_prompt_label("attack_light"))
		return
	var target := _get_closest_interactable()
	if target != null and target.has_method("get_prompt_text"):
		GameState.prompt_changed.emit(target.get_prompt_text())
	else:
		GameState.prompt_changed.emit("")
