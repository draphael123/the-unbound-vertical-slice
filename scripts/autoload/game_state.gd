extends Node
## Global singleton (Autoload: GameState) holding persistent RPG & world state:
## Classes, Weapons, Inventory, Equip Load, Branching Skill Tree, Soul-Ash, and World progression.

signal salt_changed(new_salt: int)
signal stats_changed()
signal equipment_changed()
signal skills_changed()
signal flasks_changed(current: int, maximum: int)
signal sanctuary_rested()
signal boss_started(boss_name: String, max_hp: float)
signal boss_intro_started(boss_pos: Vector3, boss_name: String, boss_title: String, duration: float)
signal boss_health_changed(current_hp: float, max_hp: float)
signal boss_defeated(boss_name: String)
signal codex_unlocked(entry_title: String)
signal banner_requested(title: String, subtitle: String, color: Color)
signal prompt_changed(text: String)
signal camera_shake_requested(intensity: float, duration: float)

const SALT_ECHO_SCENE := preload("res://scenes/world/salt_echo.tscn")

# --- Starting Classes ---
const CLASSES: Array[Dictionary] = [
	{
		"id": "knight",
		"name": "Garrison Knight",
		"tagline": "Balanced Sword & Shield stalwart.",
		"weapon": "broadsword",
		"shield": true,
		"armor_tier": 2,
		"vit": 2, "end": 2, "str": 1, "flasks": 4,
		"default_head": 0, "default_cloak": 0, "default_armor": 0,
	},
	{
		"id": "vanguard",
		"name": "Siege Vanguard",
		"tagline": "Greatsword bruiser built for heavy cleaves.",
		"weapon": "greatsword",
		"shield": false,
		"armor_tier": 1,
		"vit": 2, "end": 1, "str": 3, "flasks": 4,
		"default_head": 1, "default_cloak": 3, "default_armor": 3,
	},
	{
		"id": "pikeman",
		"name": "Rampart Pikeman",
		"tagline": "Long-reach Halberd skirmisher with light rolls.",
		"weapon": "halberd",
		"shield": true,
		"armor_tier": 0,
		"vit": 1, "end": 3, "str": 2, "flasks": 4,
		"default_head": 2, "default_cloak": 1, "default_armor": 1,
	},
	{
		"id": "ashbreaker",
		"name": "Ash-Breaker",
		"tagline": "Warhammer bastion-crusher with an extra Flask.",
		"weapon": "warhammer",
		"shield": true,
		"armor_tier": 2,
		"vit": 3, "end": 1, "str": 2, "flasks": 5,
		"default_head": 4, "default_cloak": 4, "default_armor": 2,
	},
]

# --- Weapons Registry (mapped 1:1 to hero.glb Weapon_0..3 child meshes) ---
const WEAPONS: Dictionary = {
	"broadsword": {
		"id": "broadsword",
		"name": "Garrison Broadsword",
		"mesh_idx": 0,
		"weight": 4.0,
		"light_dmg": 22.0,
		"heavy_dmg": 42.0,
		"light_poise": 18.0,
		"heavy_poise": 42.0,
		"reach": 1.45,
		"speed": 1.0,
		"stamina_light": 16.0,
		"stamina_heavy": 28.0,
		"two_hand_bonus": 1.22,
		"desc": "Reliable steel blade. Crisp swings and low stamina cost.",
	},
	"greatsword": {
		"id": "greatsword",
		"name": "Siege-Cleaver Greatsword",
		"mesh_idx": 1,
		"weight": 9.5,
		"light_dmg": 34.0,
		"heavy_dmg": 62.0,
		"light_poise": 34.0,
		"heavy_poise": 68.0,
		"reach": 1.95,
		"speed": 0.76,
		"stamina_light": 24.0,
		"stamina_heavy": 38.0,
		"two_hand_bonus": 1.30,
		"desc": "Massive two-handed iron claymore. Slow swings, devastating reach & cleave.",
	},
	"halberd": {
		"id": "halberd",
		"name": "Rampart Halberd",
		"mesh_idx": 2,
		"weight": 7.0,
		"light_dmg": 28.0,
		"heavy_dmg": 50.0,
		"light_poise": 24.0,
		"heavy_poise": 48.0,
		"reach": 2.25,
		"speed": 0.86,
		"stamina_light": 20.0,
		"stamina_heavy": 34.0,
		"two_hand_bonus": 1.25,
		"desc": "Longest reach in the garrison. Keeps risen blades at bay.",
	},
	"warhammer": {
		"id": "warhammer",
		"name": "Ash-Breaker Warhammer",
		"mesh_idx": 3,
		"weight": 8.5,
		"light_dmg": 30.0,
		"heavy_dmg": 58.0,
		"light_poise": 46.0,
		"heavy_poise": 84.0,
		"reach": 1.55,
		"speed": 0.80,
		"stamina_light": 22.0,
		"stamina_heavy": 36.0,
		"two_hand_bonus": 1.28,
		"desc": "Brutal flanged hammer. Shatters enemy poise for rapid Ripostes.",
	},
}

const WEAPON_ORDER: Array[String] = ["broadsword", "greatsword", "halberd", "warhammer"]

const ARMOR_TIERS: Array[Dictionary] = [
	{"name": "Light Brigandine", "weight": 4.5, "defense": 0.00, "desc": "Featherweight leather. Ideal for Light Rolls."},
	{"name": "Medium Chainmail", "weight": 7.0, "defense": 0.10, "desc": "Balanced iron links (-10% incoming damage)."},
	{"name": "Heavy Garrison Plate", "weight": 10.0, "defense": 0.20, "desc": "Thick war-plate (-20% incoming damage, heavy load)."},
]

const SHIELD_WEIGHT := 4.5

# --- Branching Skill Tree (3 branches × 3 tiers = 9 nodes) ---
const SKILL_NODES: Array[Dictionary] = [
	# Bastion Branch
	{"id": "iron_flesh", "branch": "Bastion", "tier": 1, "req": "", "name": "Iron Flesh", "desc": "+25 Max HP."},
	{"id": "tower_guard", "branch": "Bastion", "tier": 2, "req": "iron_flesh", "name": "Tower Guard", "desc": "-25% Stamina drain when blocking."},
	{"id": "extra_flask", "branch": "Bastion", "tier": 3, "req": "tower_guard", "name": "Apothecary's Vow", "desc": "+1 Max Healing Flask & +15% heal potency."},
	# Executioner Branch
	{"id": "heavy_grip", "branch": "Executioner", "tier": 1, "req": "", "name": "Siege Grip", "desc": "+12% Melee Attack Damage."},
	{"id": "crushing_blows", "branch": "Executioner", "tier": 2, "req": "heavy_grip", "name": "Shattering Strikes", "desc": "+35% Poise Damage on all swings."},
	{"id": "executioner_edge", "branch": "Executioner", "tier": 3, "req": "crushing_blows", "name": "Executioner's Edge", "desc": "+35% Riposte & Plunging Attack Damage."},
	# Skirmisher Branch
	{"id": "fleet_foot", "branch": "Skirmisher", "tier": 1, "req": "", "name": "Fleet Foot", "desc": "+20 Max Stamina & +15% Stamina Regen."},
	{"id": "pack_mule", "branch": "Skirmisher", "tier": 2, "req": "fleet_foot", "name": "Marching Harness", "desc": "+6.0 Max Equip Load for faster rolls."},
	{"id": "ash_reaper", "branch": "Skirmisher", "tier": 3, "req": "pack_mule", "name": "Ash Reaper", "desc": "+25% Soul-Ash gained & +0.05s Parry Window."},
]

# --- Character Creator Customization Palettes ---
const ORIGINS: Array[Dictionary] = [
	{"name": "Iron Vanguard", "desc": "Frontline breach-fighters who held the border walls through seven winters of war."},
	{"name": "Siege-Breaker", "desc": "Fortress sappers and heavy infantry who outlived the last artillery lines."},
	{"name": "Border-Watch", "desc": "Exhausted scouts who first saw the necromancer's banners rise from the mass graves."},
	{"name": "Field-Chirurgeon", "desc": "Battlefield healers who tended the dying until the fallen stood back up."},
]

const KEEPSAKES: Array[Dictionary] = [
	{"id": "amber_idol", "name": "Warden's Flask", "desc": "+1 Starting Healing Flask."},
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

# --- Active Run State ---
var salt: int = 0
var level: int = 1
var vitality: int = 2
var endurance: int = 2
var strength: int = 1
var skill_points: int = 1
var max_flasks: int = 4
var current_flasks: int = 4
var salt_gain_multiplier: float = 1.0

# Inventory & Loadout
var unlocked_weapons: Array[String] = ["broadsword"]
var equipped_weapon_id: String = "broadsword"
var shield_equipped: bool = true
var armor_tier_idx: int = 2
var two_handing: bool = false
var unlocked_skills: Array[String] = []
var opened_chests: Array[String] = []

var character_profile: Dictionary = {
	"name": "Unbound",
	"class_idx": 0,
	"class_name": "Garrison Knight",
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

# --- Bestiary & Lore Codex Registry ---
const BESTIARY_DATA: Array[Dictionary] = [
	{
		"id": "hollow_soldier",
		"name": "Hollow Garrison Soldier",
		"subtitle": "Thrall Infantry",
		"tip": "Weakness: Watch for the crimson windup glint — a Timed Parry staggers them instantly for a lethal Riposte.",
		"lore": "Once the kingdom's frontline infantry, dragged back from shallow trench graves by the necromancer's binding. Their rusted cleavers still swing with drilled garrison muscle memory.",
	},
	{
		"id": "cultist_archer",
		"name": "Necromancer Acolyte",
		"subtitle": "Arbalest Canticle",
		"tip": "Weakness: Low poise and slow reload. Roll through their dark bolts or close distance with a plunging strike.",
		"lore": "Zealots who trailed the necromancer into the exhausted borderlands, loosing bone-carved bolts from the high parapets to keep rebellious dead pinned down.",
	},
	{
		"id": "sunken_warden",
		"name": "The Siege-Warden",
		"subtitle": "Risen Commander of the Iron Wall",
		"tip": "Weakness: Sweeping cleaves and slams can be Parried; roll through his Phase II Leaping Shockwave rather than blocking.",
		"lore": "In life he held the outer bastion for seven winters until his lungs gave out. Raised in iron plate and roaring ember-light, he guards the inner gate for his new master.",
	},
]

const LORE_CHAPTERS: Array[Dictionary] = [
	{
		"id": "lore_watch_holdout",
		"title": "I.  The Watch-Holdout",
		"lore": "A dying brazier tucked beneath the outer wall. Its salt-soaked embers still repel the necromancer's tether, granting brief sanctuary to any risen soldier whose will endures.",
	},
	{
		"id": "lore_decade_war",
		"title": "II.  A Decade of Exhaustion",
		"lore": "Ten years of border sieges emptied the kingdom's granaries and filled its trenches. When the necromancer marched across the mud, there were scarcely enough living hands left to bar the gates.",
	},
	{
		"id": "lore_iron_portcullis",
		"title": "III.  The Iron Portcullis",
		"lore": "Forged to seal the inner courtyard against sappers, the heavy grate can only be winch-lifted from the far rampart side—a grim testament to a garrison that expected betrayal from without, not from its own dead.",
	},
	{
		"id": "lore_unbound_rebellion",
		"title": "IV.  The Unbound",
		"lore": "Not every grave obeys the call. When the Siege-Warden fell beneath a lone rebel's steel, the necromancer's binding flickered across the battlements for the first time since the march began.",
	},
]

# World progression
var spawn_position: Vector3 = Vector3(0.0, 0.2, 0.0)
var shortcut_unlocked: bool = false
var boss_is_dead: bool = false
var bestiary_kills: Dictionary = {}
var codex_entries: Array[String] = ["lore_watch_holdout", "lore_decade_war"]
var active_salt_echo: Node3D = null


func record_enemy_kill(enemy_id: String) -> void:
	var prev := int(bestiary_kills.get(enemy_id, 0))
	bestiary_kills[enemy_id] = prev + 1
	if prev == 0:
		for entry in BESTIARY_DATA:
			if String(entry["id"]) == enemy_id:
				codex_unlocked.emit("Bestiary: %s" % entry["name"])
				break


func unlock_codex_entry(entry_id: String) -> void:
	if entry_id in codex_entries:
		return
	codex_entries.append(entry_id)
	for ch in LORE_CHAPTERS:
		if String(ch["id"]) == entry_id:
			codex_unlocked.emit("Chronicle: %s" % ch["title"])
			break


func get_class_data(idx: int = -1) -> Dictionary:
	var c_idx := idx if idx >= 0 else int(character_profile.get("class_idx", 0))
	return CLASSES[clampi(c_idx, 0, CLASSES.size() - 1)]


func get_weapon_data(weapon_id: String = "") -> Dictionary:
	var id := weapon_id if weapon_id != "" else equipped_weapon_id
	if WEAPONS.has(id):
		return WEAPONS[id]
	return WEAPONS["broadsword"]


func get_armor_data() -> Dictionary:
	return ARMOR_TIERS[clampi(armor_tier_idx, 0, ARMOR_TIERS.size() - 1)]


func has_skill(skill_id: String) -> bool:
	return skill_id in unlocked_skills


func can_unlock_skill(skill_id: String) -> bool:
	if skill_points <= 0 or has_skill(skill_id):
		return false
	for node in SKILL_NODES:
		if String(node["id"]) == skill_id:
			var req := String(node["req"])
			return req == "" or has_skill(req)
	return false


func try_unlock_skill(skill_id: String) -> bool:
	if not can_unlock_skill(skill_id):
		return false
	skill_points -= 1
	unlocked_skills.append(skill_id)
	if skill_id == "extra_flask":
		max_flasks += 1
		current_flasks = mini(max_flasks, current_flasks + 1)
		flasks_changed.emit(current_flasks, max_flasks)
	SoundManager.play("skill_unlock", -2.0, 1.0, 0.02)
	skills_changed.emit()
	stats_changed.emit()
	equipment_changed.emit()
	return true


func unlock_weapon(weapon_id: String) -> bool:
	if not WEAPONS.has(weapon_id):
		return false
	if weapon_id in unlocked_weapons:
		return false
	unlocked_weapons.append(weapon_id)
	equipment_changed.emit()
	return true


func equip_weapon(weapon_id: String) -> void:
	if weapon_id not in unlocked_weapons or not WEAPONS.has(weapon_id):
		return
	equipped_weapon_id = weapon_id
	SoundManager.play("stance_shift", -4.0)
	equipment_changed.emit()


func set_shield_equipped(enabled: bool) -> void:
	shield_equipped = enabled
	if not enabled:
		two_handing = true
	SoundManager.play("stance_shift", -4.5, 0.92)
	equipment_changed.emit()


func set_armor_tier(idx: int) -> void:
	armor_tier_idx = clampi(idx, 0, ARMOR_TIERS.size() - 1)
	SoundManager.play("stance_shift", -5.0, 0.85)
	equipment_changed.emit()


func toggle_two_handing() -> bool:
	two_handing = not two_handing
	SoundManager.play("stance_shift", -3.5, 1.08 if two_handing else 0.94)
	equipment_changed.emit()
	return two_handing


func get_current_equip_load() -> float:
	var w := float(get_weapon_data()["weight"])
	var s := SHIELD_WEIGHT if shield_equipped else 0.0
	var a := float(get_armor_data()["weight"])
	return w + s + a


func get_max_equip_load() -> float:
	var base := 22.0 + float(endurance - 1) * 3.0
	if has_skill("pack_mule"):
		base += 6.0
	return base


func get_equip_load_ratio() -> float:
	return get_current_equip_load() / max(1.0, get_max_equip_load())


func get_roll_tier() -> String:
	var r := get_equip_load_ratio()
	if r < 0.42:
		return "LIGHT"
	elif r <= 0.75:
		return "MID"
	return "HEAVY"


func get_armor_damage_reduction() -> float:
	return float(get_armor_data()["defense"])


func get_voice_pitch() -> float:
	var idx := clampi(int(character_profile.get("voice_idx", 1)), 0, VOICE_PITCHES.size() - 1)
	return float(VOICE_PITCHES[idx]["pitch"])


func get_character_name() -> String:
	var raw := String(character_profile.get("name", "Unbound")).strip_edges()
	return raw if raw != "" else "Unbound"


func reset_run() -> void:
	var cls := get_class_data()
	character_profile["class_name"] = String(cls["name"])

	level = 1
	vitality = int(cls["vit"])
	endurance = int(cls["end"])
	strength = int(cls["str"])
	skill_points = 1
	max_flasks = int(cls["flasks"])
	salt = 0
	salt_gain_multiplier = 1.0

	var start_weapon := String(cls["weapon"])
	unlocked_weapons = [start_weapon]
	if start_weapon != "broadsword":
		unlocked_weapons.append("broadsword")
	equipped_weapon_id = start_weapon
	shield_equipped = bool(cls["shield"])
	armor_tier_idx = int(cls["armor_tier"])
	two_handing = not shield_equipped
	unlocked_skills = []
	opened_chests = []

	# Apply selected starting keepsake bonus
	var k_idx := clampi(int(character_profile.get("keepsake_idx", 0)), 0, KEEPSAKES.size() - 1)
	var keepsake_id := String(KEEPSAKES[k_idx]["id"])
	match keepsake_id:
		"amber_idol":
			max_flasks += 1
		"salt_pouch":
			salt = 150
		"grasping_ring":
			salt_gain_multiplier = 1.2

	current_flasks = max_flasks
	spawn_position = Vector3(0.0, 0.2, 0.0)
	shortcut_unlocked = false
	boss_is_dead = false
	bestiary_kills = {}
	codex_entries = ["lore_watch_holdout", "lore_decade_war"]
	active_salt_echo = null
	salt_changed.emit(salt)
	flasks_changed.emit(current_flasks, max_flasks)
	stats_changed.emit()
	equipment_changed.emit()
	skills_changed.emit()


func get_max_hp() -> float:
	var base := 100.0 + float(vitality - 1) * 20.0
	if has_skill("iron_flesh"):
		base += 25.0
	return base


func get_max_stamina() -> float:
	var base := 100.0 + float(endurance - 1) * 15.0
	if has_skill("fleet_foot"):
		base += 20.0
	return base


func get_attack_multiplier() -> float:
	var mult := 1.0 + float(strength - 1) * 0.14
	if has_skill("heavy_grip"):
		mult *= 1.12
	if two_handing:
		mult *= float(get_weapon_data()["two_hand_bonus"])
	return mult


func get_poise_multiplier() -> float:
	var mult := 1.35 if two_handing else 1.0
	if has_skill("crushing_blows"):
		mult *= 1.35
	return mult


func get_crit_multiplier() -> float:
	return 1.35 if has_skill("executioner_edge") else 1.0


func get_level_up_cost() -> int:
	return 100 + (level - 1) * 75


func add_salt(amount: int, apply_keepsake_bonus: bool = true) -> void:
	if amount <= 0:
		return
	var mult := salt_gain_multiplier if apply_keepsake_bonus else 1.0
	if apply_keepsake_bonus and has_skill("ash_reaper"):
		mult += 0.25
	var gained := int(round(float(amount) * mult))
	salt += gained
	salt_changed.emit(salt)


func try_level_up(stat_name: String) -> bool:
	var cost := get_level_up_cost()
	if salt < cost:
		return false

	salt -= cost
	level += 1
	skill_points += 1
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
	skills_changed.emit()
	equipment_changed.emit()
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
	if not SettingsManager.hitstop_enabled:
		return
	var scaled_dur := duration * SettingsManager.hitstop_scale
	if scaled_dur <= 0.005:
		return
	Engine.time_scale = time_scale
	await get_tree().create_timer(scaled_dur, true, false, true).timeout
	Engine.time_scale = 1.0


func request_camera_shake(intensity: float = 0.25, duration: float = 0.18) -> void:
	camera_shake_requested.emit(intensity, duration)
