class_name LootChest
extends Node2D
## 2D hand-inked iron-bound gothic war chest using loot_chest.png + golden shimmer PointLight2D.

const CHEST_TEX := preload("res://assets/art/loot_chest.png")
const LIGHT_TEX := preload("res://assets/art/light_radial.png")

@export var chest_id: String = "chest_rampart"
@export var reward_weapon_id: String = "greatsword"
@export var fallback_salt: int = 200
@export var bonus_skill_points: int = 0

@onready var glow_light: PointLight2D = $GlowLight

var is_opened: bool = false
var _sprite: Sprite2D = null


func _ready() -> void:
	_sprite = Sprite2D.new()
	_sprite.texture = CHEST_TEX
	_sprite.centered = true
	var th := maxf(1.0, float(CHEST_TEX.get_height()))
	var s := 78.0 / th
	_sprite.scale = Vector2(s, s)
	_sprite.offset = Vector2(0.0, -th * 0.5)
	_sprite.z_index = 2
	add_child(_sprite)

	if glow_light != null:
		glow_light.texture = LIGHT_TEX

	if chest_id in GameState.opened_chests:
		is_opened = true
		_apply_opened_visual(true)


func get_prompt_text() -> String:
	if is_opened:
		return ""
	return "[%s] Open War Chest" % SettingsManager.get_prompt_label("interact")


func interact(_player: Node) -> void:
	if is_opened:
		return
	is_opened = true
	if chest_id not in GameState.opened_chests:
		GameState.opened_chests.append(chest_id)

	_apply_opened_visual(false)
	SoundManager.play("chest_open", -1.5, 1.0, 0.02)
	VFXManager.spawn_hit_burst(global_position + Vector2(0.0, -45.0), Color(1.0, 0.84, 0.36), 20, 320.0)
	VFXManager.spawn_parry_ring(global_position + Vector2(0.0, -52.0))

	var title := "WAR CHEST OPENED"
	var subtitle := ""
	if reward_weapon_id != "" and GameState.unlock_weapon(reward_weapon_id):
		var wdata := GameState.get_weapon_data(reward_weapon_id)
		title = String(wdata["name"]).to_upper()
		subtitle = "New Weapon acquired! Equip it anytime in Armory [%s]." % SettingsManager.get_prompt_label("inventory")
	else:
		GameState.add_salt(fallback_salt, false)
		subtitle = "+%d Soul-Ash recovered from the garrison cache." % fallback_salt

	if bonus_skill_points > 0:
		GameState.skill_points += bonus_skill_points
		GameState.skills_changed.emit()
		subtitle += "  (+%d Skill Point!)" % bonus_skill_points

	GameState.banner_requested.emit(title, subtitle, Color(0.98, 0.84, 0.44))
	SaveManager.save_current_slot(true)


func _apply_opened_visual(instant: bool) -> void:
	if glow_light != null:
		glow_light.energy = 0.0
	if _sprite != null:
		if instant:
			_sprite.modulate = Color(0.55, 0.55, 0.60, 0.82)
		else:
			var tw := create_tween().set_parallel(true)
			tw.tween_property(_sprite, "scale:y", _sprite.scale.y * 0.86, 0.18)
			tw.tween_property(_sprite, "modulate", Color(0.55, 0.55, 0.60, 0.82), 0.35)
