class_name Player
extends CharacterBody3D
## 2.5D Soulslike Hero controller (Sword & Shield).
## Locked to the Z = 0 gameplay plane. Uses ModelRig so you can drop in hero.glb anytime.

signal stamina_changed(current: float, maximum: float)
signal parry_succeeded()

enum State {
	LOCOMOTION,
	ROLL,
	ATTACK,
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
@export var parry_window: float = 0.20

@onready var health: HealthComponent = $HealthComponent
@onready var visual_pivot: Node3D = $VisualPivot
@onready var model_rig: ModelRig = $VisualPivot/ModelRig
@onready var weapon_hitbox: Hitbox = $VisualPivot/WeaponHitbox
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var interact_area: Area3D = $InteractArea

var state: State = State.LOCOMOTION
var facing: int = 1  # +1 = right (+X), -1 = left (-X)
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
var _parry_timer: float = 0.0
var _combo_step: int = 0
var _combo_reset_timer: float = 0.0
var _attack_buffered: String = ""
var _attack_stage: String = ""  # "windup", "active", "recovery"
var _attack_is_heavy: bool = false
var _heal_applied: bool = false
var _nearby_interactables: Array[Node] = []


func set_in_menu(active: bool) -> void:
	is_in_menu = active
	if not active:
		# Prevent the click that closed a menu from triggering an immediate sword swing!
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
	GameState.sanctuary_rested.connect(_on_sanctuary_rested)

	_sync_stats_from_game_state()
	health.reset_full()
	current_stamina = max_stamina
	stamina_changed.emit(current_stamina, max_stamina)
	global_position = Vector3(GameState.spawn_position.x, GameState.spawn_position.y, 0.0)


func _physics_process(delta: float) -> void:
	global_position.z = 0.0

	if is_in_menu:
		velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
		if not is_on_floor():
			velocity.y -= gravity * delta
		move_and_slide()
		model_rig.play_anim("Idle")
		return

	if _menu_grace_timer > 0.0:
		_menu_grace_timer -= delta

	_update_timers(delta)
	_update_interact_prompt()

	# Gravity & landing detection
	var on_floor_now := is_on_floor()
	if on_floor_now and not _was_on_floor and velocity.y <= -4.5:
		SoundManager.play("land_stone", -4.5)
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
		State.HEAL:
			_process_heal(delta)
		State.HURT:
			_process_hurt(delta)
		State.DEAD:
			velocity.x = move_toward(velocity.x, 0.0, 18.0 * delta)

	move_and_slide()
	global_position.z = 0.0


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

	# Stamina regeneration
	if _stamina_delay_timer > 0.0:
		_stamina_delay_timer -= delta
	elif state == State.LOCOMOTION and current_stamina < max_stamina:
		var rate := stamina_regen_rate * (0.35 if is_blocking else 1.0)
		current_stamina = min(max_stamina, current_stamina + rate * delta)
		stamina_changed.emit(current_stamina, max_stamina)


func _process_locomotion(delta: float) -> void:
	# Interaction check (Watch-Holdout, Lever, Mist, Soul-Ash)
	if _menu_grace_timer <= 0.0 and Input.is_action_just_pressed("interact"):
		var target := _get_closest_interactable()
		if target != null and target.has_method("interact"):
			target.interact(self)
			return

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

	# Action triggers (Roll, Heal, Light/Heavy Attack)
	if _menu_grace_timer <= 0.0:
		if Input.is_action_just_pressed("dodge") and is_on_floor() and _consume_stamina(roll_stamina_cost):
			_start_roll()
			return
		if Input.is_action_just_pressed("heal") and is_on_floor() and GameState.current_flasks > 0:
			_start_heal()
			return
		if Input.is_action_just_pressed("attack_heavy"):
			if _consume_stamina(30.0):
				_start_attack(true)
				return
		if Input.is_action_just_pressed("attack_light"):
			if _consume_stamina(16.0):
				_start_attack(false)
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

	# Jump with coyote time, jump buffering, and variable jump height!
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

	# Animations & rhythmic armored stone footsteps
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
			SoundManager.play("footstep_stone", -8.5)
	else:
		model_rig.play_anim("Idle")
		_footstep_timer = 0.08


func _start_roll() -> void:
	is_blocking = false
	state = State.ROLL
	_state_timer = roll_duration
	health.is_invulnerable = true

	var input_dir := Input.get_axis("move_left", "move_right")
	if absf(input_dir) > 0.1:
		_set_facing(1 if input_dir > 0.0 else -1)
	velocity.x = float(facing) * roll_speed
	model_rig.play_anim("Roll", 1.0, true)
	SoundManager.play("dodge_roll", -5.0)


func _process_roll(delta: float) -> void:
	_state_timer -= delta
	var elapsed := roll_duration - _state_timer
	if elapsed >= roll_iframes:
		health.is_invulnerable = false
	velocity.x = move_toward(velocity.x, float(facing) * roll_speed * 0.55, 16.0 * delta)

	if _state_timer <= 0.0:
		health.is_invulnerable = false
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

	var mult := GameState.get_attack_multiplier()
	if is_heavy:
		_combo_step = 0
		_state_timer = 0.24
		weapon_hitbox.configure(42.0 * mult, 42.0, 8.0, false)
		model_rig.play_anim("Windup", 1.2, true)
	else:
		_combo_step = (_combo_step % 2) + 1
		_combo_reset_timer = 0.85
		_state_timer = 0.11
		var dmg := (22.0 if _combo_step == 1 else 26.0) * mult
		weapon_hitbox.configure(dmg, 18.0, 4.5, false)
		model_rig.play_anim("Windup", 1.8, true)

	velocity.x = float(facing) * (3.2 if is_heavy else 2.2)


func _process_attack(delta: float) -> void:
	_state_timer -= delta
	velocity.x = move_toward(velocity.x, 0.0, 18.0 * delta)

	# Buffer follow-up light attack or dodge during active/recovery
	if _attack_stage != "windup":
		if Input.is_action_just_pressed("attack_light"):
			_attack_buffered = "light"
		elif Input.is_action_just_pressed("dodge"):
			_attack_buffered = "roll"

	if _state_timer > 0.0:
		return

	match _attack_stage:
		"windup":
			_attack_stage = "active"
			weapon_hitbox.set_active(true)
			velocity.x = float(facing) * (4.5 if _attack_is_heavy else 2.8)
			if _attack_is_heavy:
				_state_timer = 0.16
				model_rig.play_anim("AttackHeavy", 1.0, true)
				SoundManager.play("sword_heavy", -2.5)
				VFXManager.spawn_slash_arc(global_position, facing, true, Color(1.0, 0.68, 0.30))
			else:
				_state_timer = 0.12
				model_rig.play_anim("AttackLight1" if _combo_step == 1 else "AttackLight2", 1.0, true)
				SoundManager.play("sword_swing", -3.0)
				VFXManager.spawn_slash_arc(global_position, facing, false, Color(0.88, 0.92, 1.0))
		"active":
			_attack_stage = "recovery"
			weapon_hitbox.set_active(false)
			_state_timer = 0.30 if _attack_is_heavy else 0.16
		"recovery":
			state = State.LOCOMOTION
			if _attack_buffered == "roll" and is_on_floor() and _consume_stamina(roll_stamina_cost):
				_start_roll()
			elif _attack_buffered == "light" and _consume_stamina(16.0):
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
			var amount := health.max_hp * 0.55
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
		parry_succeeded.emit()
		if hitbox.source_owner != null and hitbox.source_owner.has_method("on_parried"):
			hitbox.source_owner.on_parried()
		return

	var incoming_dmg := hitbox.damage * SettingsManager.get_incoming_damage_scale()

	# 2. Check Standard Shield Block!
	if is_blocking and facing_attacker:
		var stamina_cost := incoming_dmg * 0.85
		if current_stamina >= stamina_cost:
			_consume_stamina(stamina_cost)
			health.apply_damage(incoming_dmg * 0.15, 0.0, hit_dir)
			velocity.x = hit_dir * hitbox.knockback_force * 0.65
			model_rig.flash_hit(Color(0.55, 0.78, 1.0), 0.10)
			SoundManager.play("block_clang", -2.0)
			VFXManager.spawn_hit_burst(global_position + Vector3(float(facing) * 0.45, 1.0, 0.0), Color(0.55, 0.82, 1.0), 10, 5.0)
			VFXManager.spawn_damage_number(global_position, "BLOCKED", Color(0.65, 0.85, 1.0), false)
			GameState.request_camera_shake(0.14, 0.10)
			return
		else:
			# Guard break!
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


func _on_died() -> void:
	state = State.DEAD
	weapon_hitbox.set_active(false)
	health.is_invulnerable = true
	model_rig.play_anim("Death", 1.0, true)
	SoundManager.play("player_death", -1.0, 1.0, 0.0)
	GameState.handle_player_death(global_position, get_parent())

	# Respawn back at the Sanctuary after a short dramatic beat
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
	model_rig.play_anim("Idle", 1.0, true)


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
	var target := _get_closest_interactable()
	if target != null and target.has_method("get_prompt_text"):
		GameState.prompt_changed.emit(target.get_prompt_text())
	else:
		GameState.prompt_changed.emit("")
