class_name LootChest
extends Node3D
## Iron-bound dark-gothic war chest using Blender loot_chest.glb.
## Grants a weapon unlock (or bonus Soul-Ash if already owned) + optional Skill Point.

const CHEST_GLB_PATH := "res://assets/models/loot_chest.glb"

@export var chest_id: String = "chest_rampart"
@export var reward_weapon_id: String = "greatsword"
@export var fallback_salt: int = 200
@export var bonus_skill_points: int = 0

@onready var interact_area: Area3D = $InteractArea
@onready var glow_light: OmniLight3D = $GlowLight

var is_opened: bool = false
var _lid_node: Node3D = null


func _ready() -> void:
	_spawn_chest_model()
	if chest_id in GameState.opened_chests:
		is_opened = true
		_apply_opened_visual(true)


func _spawn_chest_model() -> void:
	if ResourceLoader.exists(CHEST_GLB_PATH):
		var scene := load(CHEST_GLB_PATH)
		if scene is PackedScene:
			var inst := (scene as PackedScene).instantiate()
			if inst is Node3D:
				add_child(inst)
				_lid_node = _find_node_by_name(inst, "ChestLid")


func _find_node_by_name(root: Node, target_name: String) -> Node3D:
	if root.name == target_name and root is Node3D:
		return root as Node3D
	for c in root.get_children():
		var found := _find_node_by_name(c, target_name)
		if found != null:
			return found
	return null


func get_prompt_text() -> String:
	if is_opened:
		return ""
	var key := SettingsManager.get_prompt_label("interact")
	return "[%s] Open War Chest" % key


func interact(_player: Node) -> void:
	if is_opened:
		return
	is_opened = true
	if chest_id not in GameState.opened_chests:
		GameState.opened_chests.append(chest_id)

	_apply_opened_visual(false)
	SoundManager.play("chest_open", -1.5, 1.0, 0.02)
	VFXManager.spawn_hit_burst(global_position + Vector3(0.0, 0.65, 0.0), Color(1.0, 0.84, 0.36), 22, 6.0)
	VFXManager.spawn_parry_ring(global_position + Vector3(0.0, 0.72, 0.0))

	var title := "WAR CHEST OPENED"
	var subtitle := ""
	if reward_weapon_id != "" and GameState.unlock_weapon(reward_weapon_id):
		var wdata := GameState.get_weapon_data(reward_weapon_id)
		title = String(wdata["name"]).to_upper()
		subtitle = "New Weapon acquired! Equip it anytime in Inventory [%s]." % SettingsManager.get_prompt_label("inventory")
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
		glow_light.light_energy = 0.0
	if _lid_node != null:
		if instant:
			_lid_node.position.y += 0.20
			_lid_node.position.z -= 0.22
			_lid_node.rotation_degrees.x = -72.0
		else:
			var tw := create_tween().set_parallel(true)
			tw.tween_property(_lid_node, "position:y", _lid_node.position.y + 0.20, 0.35)
			tw.tween_property(_lid_node, "position:z", _lid_node.position.z - 0.22, 0.35)
			tw.tween_property(_lid_node, "rotation_degrees:x", -72.0, 0.35)
