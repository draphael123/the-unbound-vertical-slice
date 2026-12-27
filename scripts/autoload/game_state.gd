extends Node
## Global singleton (Autoload: GameState) that holds persistent vertical-slice state:
## Salt currency, player RPG stats, sanctuary checkpoints, shortcut unlock, and boss progress.

signal salt_changed(new_salt: int)
signal stats_changed()
signal flasks_changed(current: int, maximum: int)
signal sanctuary_rested()
signal boss_started(boss_name: String, max_hp: float)
signal boss_health_changed(current_hp: float, max_hp: float)
signal boss_defeated(boss_name: String)
signal banner_requested(title: String, subtitle: String, color: Color)
signal prompt_changed(text: String)
signal camera_shake_requested(intensity: float, duration: float)

const SALT_ECHO_SCENE := preload("res://scenes/world/salt_echo.tscn")

# Player progression & economy
var salt: int = 0
var level: int = 1
var vitality: int = 1   # Increases Max HP
var endurance: int = 1  # Increases Max Stamina
var strength: int = 1   # Increases Attack Damage

# Healing flasks (refilled at Sanctuary)
var max_flasks: int = 4
var current_flasks: int = 4
var salt_gain_multiplier: float = 1.0

# Character Creator Profile (applied live to Hero ModelRig, HUD, and starting bonuses)
const ORIGINS: Array[Dictionary] = [
	{"name": "Iron Vanguard", "desc": "Frontline breach-fighters who held the border walls through seven winters of war."},
	{"name": "Siege-Breaker", "desc": "Fortress sappers and heavy infantry who outlived the last artillery lines."},
	{"name": "Border-Watch", "desc": "Exhausted scouts who first saw the necromancer's banners rise from the mass graves."},
	{"name": "Field-Chirurgeon", "desc": "Battlefield healers who tended the dying until the fallen stood back up."},
]

const KEEPSAKES: Array[Dictionary] = [
	{"id": "amber_idol", "name": "Warden's Flask", "desc": "+1 Starting Healing Flask (5 total)."},
	{"id": "salt_pouch", "name": "Soldier's Ash-Pouch", "desc": "Begin with +150 Soul-Ash for an early level-up."},
	{"id": "grasping_ring", "name": "Plundered Signet", "desc": "+20% bonus Soul-Ash gained from slain foes."},
]

const HAIR_STYLES: Array[String] = ["Knight Helm", "Crested Plume", "Hooded Cowl", "Long Flowing", "Short Crop"]

const SKIN_COLORS: Array[Dictionary] = [
	{"name": "Pale Ivory", "color": Color(0.84, 0.72, 0.63)},
	{"name": "Weathered Fair", "color": Color(0.76, 0.61, 0.50)},
	{"name": "Warm Olive", "color": Color(0.65, 0.50, 0.38)},
	{"name": "Suntanned", "color": Color(0.52, 0.38, 0.28)},
	{"name": "Deep Umber", "color": Color(0.35, 0.24, 0.18)},
	{"name": "Risen Ash", "color": Color(0.64, 0.66, 0.69)},
]

const HAIR_COLORS: Array[Dictionary] = [
	{"name": "Raven Black", "color": Color(0.11, 0.11, 0.13)},
	{"name": "Ash Grey", "color": Color(0.56, 0.57, 0.60)},
	{"name": "Burnt Auburn", "color": Color(0.46, 0.18, 0.12)},
	{"name": "Pale Flax", "color": Color(0.80, 0.72, 0.52)},
	{"name": "Blood Crimson", "color": Color(0.58, 0.11, 0.14)},
]

const CLOAK_COLORS: Array[Dictionary] = [
	{"name": "Blood Crimson", "color": Color(0.38, 0.11, 0.13)},
	{"name": "Garrison Slate", "color": Color(0.16, 0.26, 0.34)},
	{"name": "Trench Moss", "color": Color(0.17, 0.28, 0.19)},
	{"name": "Bone Parchment", "color": Color(0.64, 0.60, 0.52)},
	{"name": "Night Indigo", "color": Color(0.20, 0.15, 0.33)},
]

const ARMOR_FINISHES: Array[Dictionary] = [
	{"name": "Tarnished Steel", "color": Color(0.24, 0.27, 0.34)},
	{"name": "Burnished Iron", "color": Color(0.38, 0.40, 0.44)},
	{"name": "Siege Bronze", "color": Color(0.30, 0.36, 0.31)},
	{"name": "Obsidian Plate", "color": Color(0.12, 0.13, 0.16)},
]

const EYE_COLORS: Array[Dictionary] = [
	{"name": "Defiant Gold", "color": Color(0.95, 0.78, 0.40)},
	{"name": "Pale Ash", "color": Color(0.82, 0.92, 1.00)},
	{"name": "Blood Ruby", "color": Color(0.95, 0.24, 0.22)},
	{"name": "Necro Violet", "color": Color(0.68, 0.42, 0.96)},
]

const VOICE_PITCHES: Array[Dictionary] = [
	{"name": "Deep", "pitch": 0.86},
	{"name": "Balanced", "pitch": 1.00},
	{"name": "Sharp", "pitch": 1.14},
]

var character_profile: Dictionary = {
	"name": "Unbound",
	"class_name": "Garrison Knight (Sword & Shield)",
	"origin_idx": 0,
	"keepsake_idx": 0,
	"hair_style_idx": 0,
	"skin_idx": 5,
	"hair_color_idx": 0,
	"cloak_idx": 0,
	"armor_idx": 0,
	"eye_idx": 0,
	"voice_idx": 1,
}

# World progression
var spawn_position: Vector3 = Vector3(0.0, 0.2, 0.0)
var shortcut_unlocked: bool = false
var boss_is_dead: bool = false

# Dropped Salt Echo reference (only one active at a time, classic Soulslike rule)
var active_salt_echo: Node3D = null


func get_voice_pitch() -> float:
	var idx := clampi(int(character_profile.get("voice_idx", 1)), 0, VOICE_PITCHES.size() - 1)
	return float(VOICE_PITCHES[idx]["pitch"])


func get_character_name() -> String:
	var raw := String(character_profile.get("name", "Unbound")).strip_edges()
	return raw if raw != "" else "Unbound"


func reset_run() -> void:
	level = 1
	vitality = 1
	endurance = 1
	strength = 1
	max_flasks = 4
	salt = 0
	salt_gain_multiplier = 1.0

	# Apply selected starting keepsake bonus
	var k_idx := clampi(int(character_profile.get("keepsake_idx", 0)), 0, KEEPSAKES.size() - 1)
	var keepsake_id := String(KEEPSAKES[k_idx]["id"])
	match keepsake_id:
		"amber_idol":
			max_flasks = 5
		"salt_pouch":
			salt = 150
		"grasping_ring":
			salt_gain_multiplier = 1.2

	current_flasks = max_flasks
	spawn_position = Vector3(0.0, 0.2, 0.0)
	shortcut_unlocked = false
	boss_is_dead = false
	active_salt_echo = null
	salt_changed.emit(salt)
	flasks_changed.emit(current_flasks, max_flasks)
	stats_changed.emit()


func get_max_hp() -> float:
	return 100.0 + float(vitality - 1) * 20.0


func get_max_stamina() -> float:
	return 100.0 + float(endurance - 1) * 15.0


func get_attack_multiplier() -> float:
	return 1.0 + float(strength - 1) * 0.15


func get_level_up_cost() -> int:
	return 100 + (level - 1) * 75


func add_salt(amount: int, apply_keepsake_bonus: bool = true) -> void:
	if amount <= 0:
		return
	var gained := int(round(float(amount) * (salt_gain_multiplier if apply_keepsake_bonus else 1.0)))
	salt += gained
	salt_changed.emit(salt)


func try_level_up(stat_name: String) -> bool:
	var cost := get_level_up_cost()
	if salt < cost:
		return false

	salt -= cost
	level += 1
	match stat_name:
		"vitality":
			vitality += 1
		"endurance":
			endurance += 1
		"strength":
			strength += 1
		_:
			return false

	salt_changed.emit(salt)
	stats_changed.emit()
	SoundManager.play("level_up", -2.0, 1.0, 0.02)
	return true


func refill_flasks() -> void:
	current_flasks = max_flasks
	flasks_changed.emit(current_flasks, max_flasks)


func consume_flask() -> bool:
	if current_flasks <= 0:
		return false
	current_flasks -= 1
	flasks_changed.emit(current_flasks, max_flasks)
	return true


func rest_at_sanctuary(sanctuary_pos: Vector3) -> void:
	spawn_position = Vector3(sanctuary_pos.x, sanctuary_pos.y + 0.2, 0.0)
	refill_flasks()
	sanctuary_rested.emit()
	banner_requested.emit("WATCH-HOLDOUT KINDLED", "Health and Flasks restored. The necromancer's dead stir once more.", Color(0.95, 0.82, 0.55))


func handle_player_death(death_position: Vector3, world_parent: Node) -> void:
	# Drop all carried Soul-Ash at the death site (replacing any older unrecovered remnant)
	if is_instance_valid(active_salt_echo):
		active_salt_echo.queue_free()
		active_salt_echo = null

	if salt > 0 and world_parent != null:
		var echo := SALT_ECHO_SCENE.instantiate()
		echo.stored_salt = salt
		world_parent.add_child(echo)
		echo.global_position = Vector3(death_position.x, death_position.y + 0.4, 0.0)
		active_salt_echo = echo
		salt = 0
		salt_changed.emit(salt)

	banner_requested.emit("THE BINDING SLIPS", "Your Soul-Ash lingers where you fell...", Color(0.85, 0.22, 0.22))


func trigger_hitstop(duration: float = 0.055, time_scale: float = 0.08) -> void:
	## Brief freeze-frame on heavy hits or parries to make combat feel weighty.
	if not SettingsManager.hitstop_enabled:
		return
	Engine.time_scale = time_scale
	await get_tree().create_timer(duration, true, false, true).timeout
	Engine.time_scale = 1.0


func request_camera_shake(intensity: float = 0.25, duration: float = 0.18) -> void:
	camera_shake_requested.emit(intensity, duration)
