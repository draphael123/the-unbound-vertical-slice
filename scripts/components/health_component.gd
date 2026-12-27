class_name HealthComponent
extends Node
## Reusable HP + Poise (Stagger) component shared by the Hero, regular enemies, and Boss.

signal health_changed(current_hp: float, max_hp: float)
signal damaged(amount: float, from_direction: float, was_poise_broken: bool)
signal poise_broken()
signal healed(amount: float)
signal died()

@export var max_hp: float = 100.0
@export var max_poise: float = 40.0
@export var poise_regen_delay: float = 3.0
@export var poise_regen_rate: float = 15.0

var current_hp: float = 100.0
var current_poise: float = 40.0
var is_invulnerable: bool = false
var is_dead: bool = false

var _poise_regen_timer: float = 0.0


func _ready() -> void:
	reset_full()


func _process(delta: float) -> void:
	if is_dead:
		return
	if _poise_regen_timer > 0.0:
		_poise_regen_timer -= delta
	elif current_poise < max_poise:
		current_poise = min(max_poise, current_poise + poise_regen_rate * delta)


func reset_full() -> void:
	is_dead = false
	current_hp = max_hp
	current_poise = max_poise
	_poise_regen_timer = 0.0
	health_changed.emit(current_hp, max_hp)


func set_max_hp(new_max: float, refill: bool = false) -> void:
	max_hp = max(1.0, new_max)
	if refill:
		current_hp = max_hp
	else:
		current_hp = min(current_hp, max_hp)
	health_changed.emit(current_hp, max_hp)


func apply_damage(amount: float, poise_damage: float = 0.0, from_direction: float = 0.0) -> bool:
	if is_dead or is_invulnerable:
		return false

	var actual_damage: float = max(0.0, amount)
	current_hp = max(0.0, current_hp - actual_damage)
	health_changed.emit(current_hp, max_hp)

	var broke_poise := false
	if poise_damage > 0.0:
		_poise_regen_timer = poise_regen_delay
		current_poise -= poise_damage
		if current_poise <= 0.0:
			current_poise = max_poise
			broke_poise = true
			poise_broken.emit()

	damaged.emit(actual_damage, from_direction, broke_poise)

	if current_hp <= 0.0:
		is_dead = true
		died.emit()

	return true


func heal(amount: float) -> void:
	if is_dead or amount <= 0.0:
		return
	current_hp = min(max_hp, current_hp + amount)
	health_changed.emit(current_hp, max_hp)
	healed.emit(amount)
