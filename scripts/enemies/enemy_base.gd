class_name EnemyBase
extends CharacterBody3D
## Shared base class for all 2.5D enemies and the Boss.
## Handles gravity, Z-lock, stagger/parry vulnerability, floating health bar, salt drops, and sanctuary respawn.

@export var salt_reward: int = 65
@export var is_boss: bool = false
@export var gravity: float = 28.0
@export var stagger_duration: float = 1.9
@export var hp_bar_height: float = 2.15

@onready var health: HealthComponent = $HealthComponent
@onready var visual_pivot: Node3D = $VisualPivot
@onready var model_rig: ModelRig = $VisualPivot/ModelRig
@onready var hurtbox: Hurtbox = $Hurtbox

var spawn_position: Vector3 = Vector3.ZERO
var facing: int = -1
var is_staggered: bool = false
var is_dead: bool = false
var player_ref: Player = null

var _stagger_timer: float = 0.0
var _hp_bar_bg: MeshInstance3D = null
var _hp_bar_fill: MeshInstance3D = null


func _ready() -> void:
	add_to_group("enemies")
	spawn_position = Vector3(global_position.x, global_position.y, 0.0)
	axis_lock_linear_z = true
	axis_lock_angular_x = true
	axis_lock_angular_y = true
	axis_lock_angular_z = true

	hurtbox.owner_node = self
	hurtbox.hit_received.connect(_on_hit_received)
	health.poise_broken.connect(_on_poise_broken)
	health.died.connect(_on_died)
	health.health_changed.connect(_on_health_changed)

	GameState.sanctuary_rested.connect(_on_sanctuary_rested)

	if not is_boss:
		_build_world_hp_bar()

	_enemy_ready()


func _enemy_ready() -> void:
	pass


func _physics_process(delta: float) -> void:
	global_position.z = 0.0
	if player_ref == null:
		player_ref = get_tree().get_first_node_in_group("player") as Player

	if not is_on_floor():
		velocity.y -= gravity * delta

	if is_dead:
		velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
		move_and_slide()
		return

	if is_staggered:
		_stagger_timer -= delta
		velocity.x = move_toward(velocity.x, 0.0, 18.0 * delta)
		model_rig.play_anim("Staggered")
		if _stagger_timer <= 0.0:
			is_staggered = false
		move_and_slide()
		global_position.z = 0.0
		return

	_enemy_physics(delta)
	move_and_slide()
	global_position.z = 0.0


func _enemy_physics(_delta: float) -> void:
	pass


func set_facing(dir: int) -> void:
	if dir == 0 or dir == facing:
		return
	facing = dir
	visual_pivot.rotation.y = 0.0 if facing > 0 else PI


func face_player() -> void:
	if player_ref == null:
		return
	var dx := player_ref.global_position.x - global_position.x
	if absf(dx) > 0.15:
		set_facing(1 if dx > 0.0 else -1)


func on_parried() -> void:
	## Called directly by the Player when a timed Parry deflects our attack.
	is_staggered = true
	_stagger_timer = stagger_duration + 0.5
	_cancel_active_attack()
	model_rig.play_anim("Staggered", 1.0, true)
	model_rig.flash_hit(Color(1.0, 0.88, 0.35), 0.25)
	VFXManager.spawn_stagger_halo(global_position)


func _cancel_active_attack() -> void:
	pass


func receive_riposte(damage: float, hit_dir: float) -> void:
	## Called by Player during a dedicated Riposte Finisher against a staggered enemy.
	if is_dead:
		return
	is_staggered = false
	_stagger_timer = 0.0
	VFXManager.spawn_hit_burst(global_position + Vector3(0.0, 1.2, 0.0), Color(1.0, 0.88, 0.30), 28, 8.5)
	VFXManager.spawn_directional_sparks(global_position + Vector3(0.0, 1.15, 0.0), hit_dir, Color(1.0, 0.90, 0.36), true)
	VFXManager.spawn_damage_number(global_position + Vector3(0.0, 0.35, 0.0), "RIPOSTE  %d!" % int(round(damage)), Color(1.0, 0.90, 0.32), true)
	health.apply_damage(damage, 0.0, hit_dir)
	velocity.x = hit_dir * (4.0 if is_boss else 8.5)
	model_rig.flash_hit(Color(1.0, 0.92, 0.40), 0.22)


func _on_hit_received(hitbox: Hitbox) -> void:
	if is_dead:
		return
	var hit_dir: float = signf(global_position.x - hitbox.global_position.x)
	var dmg := hitbox.damage
	var was_crit := is_staggered
	if is_staggered:
		dmg *= 1.75
		is_staggered = false
		SoundManager.play("hit_flesh", -0.5, 0.82)
		VFXManager.spawn_hit_burst(global_position + Vector3(0.0, 1.15, 0.0), Color(1.0, 0.86, 0.30), 22, 7.5)
		VFXManager.spawn_directional_sparks(global_position + Vector3(0.0, 1.15, 0.0), hit_dir, Color(1.0, 0.88, 0.34), true)
		VFXManager.spawn_damage_number(global_position, "%d!" % int(round(dmg)), Color(1.0, 0.88, 0.32), true)
		GameState.trigger_hitstop(0.085, 0.06)
		GameState.request_camera_shake(0.32, 0.20)
	else:
		SoundManager.play("hit_flesh", -3.0)
		VFXManager.spawn_hit_burst(global_position + Vector3(0.0, 1.1, 0.0), Color(0.95, 0.45, 0.25), 12, 5.5)
		VFXManager.spawn_directional_sparks(global_position + Vector3(0.0, 1.1, 0.0), hit_dir, Color(1.0, 0.72, 0.32), dmg >= 40.0)
		VFXManager.spawn_damage_number(global_position, "%d" % int(round(dmg)), Color(0.98, 0.94, 0.86), false)
		GameState.trigger_hitstop(0.04, 0.12)
		GameState.request_camera_shake(0.14, 0.10)

	health.apply_damage(dmg, hitbox.poise_damage, hit_dir)
	velocity.x = hit_dir * hitbox.knockback_force * (0.35 if is_boss else 1.0)
	model_rig.flash_hit(Color(1.0, 0.85, 0.35) if was_crit else Color(1.0, 0.32, 0.22), 0.12)


func _on_poise_broken() -> void:
	if is_dead:
		return
	is_staggered = true
	_stagger_timer = stagger_duration
	_cancel_active_attack()
	model_rig.play_anim("Staggered", 1.0, true)
	model_rig.flash_hit(Color(1.0, 0.72, 0.25), 0.20)
	VFXManager.spawn_stagger_halo(global_position)
	SoundManager.play("block_clang", -2.5, 0.72)
	VFXManager.spawn_damage_number(global_position + Vector3(0.0, 0.3, 0.0), "STAGGERED!", Color(1.0, 0.78, 0.30), true)


func _on_died() -> void:
	is_dead = true
	is_staggered = false
	_cancel_active_attack()
	hurtbox.set_deferred("monitorable", false)
	hurtbox.set_deferred("monitoring", false)
	set_collision_layer_value(3, false)
	model_rig.play_anim("Death", 1.0, true)
	SoundManager.play("enemy_death", -2.5)
	VFXManager.spawn_death_burst(global_position, is_boss)
	GameState.add_salt(salt_reward)
	var b_id := "sunken_warden" if is_boss else ("cultist_archer" if model_rig.fallback_archetype == "archer" else "hollow_soldier")
	GameState.record_enemy_kill(b_id)
	if _hp_bar_bg != null:
		_hp_bar_bg.visible = false
	_on_enemy_died()


func _on_enemy_died() -> void:
	pass


func _on_sanctuary_rested() -> void:
	if is_boss and GameState.boss_is_dead:
		return
	reset_enemy()


func reset_enemy() -> void:
	global_position = spawn_position
	velocity = Vector3.ZERO
	is_dead = false
	is_staggered = false
	_stagger_timer = 0.0
	_cancel_active_attack()
	hurtbox.set_deferred("monitorable", true)
	hurtbox.set_deferred("monitoring", true)
	set_collision_layer_value(3, true)
	health.reset_full()
	model_rig.play_anim("Idle", 1.0, true)
	if _hp_bar_bg != null:
		_hp_bar_bg.visible = false
	_on_enemy_reset()


func _on_enemy_reset() -> void:
	pass


func _build_world_hp_bar() -> void:
	_hp_bar_bg = MeshInstance3D.new()
	var bg_mesh := BoxMesh.new()
	bg_mesh.size = Vector3(1.15, 0.10, 0.04)
	var bg_mat := StandardMaterial3D.new()
	bg_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bg_mat.albedo_color = Color(0.08, 0.07, 0.09)
	bg_mesh.surface_set_material(0, bg_mat)
	_hp_bar_bg.mesh = bg_mesh
	_hp_bar_bg.position = Vector3(0.0, hp_bar_height, 0.0)
	_hp_bar_bg.visible = false
	add_child(_hp_bar_bg)

	_hp_bar_fill = MeshInstance3D.new()
	var fill_mesh := BoxMesh.new()
	fill_mesh.size = Vector3(1.09, 0.06, 0.05)
	var fill_mat := StandardMaterial3D.new()
	fill_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fill_mat.albedo_color = Color(0.78, 0.16, 0.18)
	fill_mesh.surface_set_material(0, fill_mat)
	_hp_bar_fill.mesh = fill_mesh
	_hp_bar_bg.add_child(_hp_bar_fill)


func _on_health_changed(current_hp: float, max_hp: float) -> void:
	if _hp_bar_bg == null or _hp_bar_fill == null:
		return
	if is_dead or current_hp >= max_hp:
		_hp_bar_bg.visible = false
		return
	_hp_bar_bg.visible = true
	var ratio := clampf(current_hp / max(1.0, max_hp), 0.0, 1.0)
	_hp_bar_fill.scale.x = max(0.001, ratio)
	_hp_bar_fill.position.x = -0.545 * (1.0 - ratio)
