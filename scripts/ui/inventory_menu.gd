class_name InventoryMenu
extends PanelContainer
## Equipment & Loadout screen: swap unlocked Blender weapons, toggle Kite Shield / Two-Handing,
## change Armor Weight Tier, and inspect live Equip Load & Roll Tier (Light / Mid / Heavy).

signal closed()

@onready var load_label: Label = $VBox/LoadBarRow/LoadLabel
@onready var load_bar: ProgressBar = $VBox/LoadBarRow/LoadBar
@onready var roll_tier_label: Label = $VBox/LoadBarRow/RollTierLabel
@onready var stats_summary: Label = $VBox/StatsSummary
@onready var weapon_list: VBoxContainer = $VBox/Columns/WeaponCol/WeaponList
@onready var shield_btn: Button = $VBox/Columns/GearCol/ShieldButton
@onready var stance_btn: Button = $VBox/Columns/GearCol/StanceButton
@onready var armor_list: VBoxContainer = $VBox/Columns/GearCol/ArmorList
@onready var close_btn: Button = $VBox/CloseButton

const WEAPON_HINTS: Dictionary = {
	"broadsword": "Starter Garrison sidearm",
	"greatsword": "Found in Upper Rampart Chest (or Siege Vanguard start)",
	"halberd": "Found in Archer Parapet Chest (or Rampart Pikeman start)",
	"warhammer": "Found in Lower Courtyard Chest (or Ash-Breaker start)",
}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	shield_btn.pressed.connect(_on_shield_pressed)
	stance_btn.pressed.connect(_on_stance_pressed)
	close_btn.pressed.connect(_on_close_pressed)
	GameState.equipment_changed.connect(refresh_ui)
	GameState.stats_changed.connect(refresh_ui)
	refresh_ui()


func open_menu() -> void:
	visible = true
	refresh_ui()
	close_btn.grab_focus()


func refresh_ui() -> void:
	if not is_node_ready():
		return

	var cur_load := GameState.get_current_equip_load()
	var max_load := GameState.get_max_equip_load()
	var pct := int(round(GameState.get_equip_load_ratio() * 100.0))
	var tier := GameState.get_roll_tier()

	load_label.text = "EQUIP LOAD: %.1f / %.1f kg (%d%%)" % [cur_load, max_load, pct]
	load_bar.max_value = max_load
	load_bar.value = minf(cur_load, max_load)

	match tier:
		"LIGHT":
			roll_tier_label.text = "LIGHT ROLL  (+18% Speed, Long i-frames)"
			roll_tier_label.add_theme_color_override("font_color", Color(0.45, 0.92, 0.56))
		"MID":
			roll_tier_label.text = "MID ROLL  (Balanced)"
			roll_tier_label.add_theme_color_override("font_color", Color(0.96, 0.84, 0.45))
		_:
			roll_tier_label.text = "HEAVY ROLL  (Slow Recovery, +25% Cost)"
			roll_tier_label.add_theme_color_override("font_color", Color(0.96, 0.36, 0.30))

	var w := GameState.get_weapon_data()
	var mult := GameState.get_attack_multiplier()
	var def_pct := int(round(GameState.get_armor_damage_reduction() * 100.0))
	stats_summary.text = "Class: %s  |  Light: %d  |  Heavy: %d  |  Poise: %d  |  Armor Mitig: %d%%" % [
		String(GameState.character_profile.get("class_name", "Garrison Knight")),
		int(round(float(w["light_dmg"]) * mult)),
		int(round(float(w["heavy_dmg"]) * mult)),
		int(round(float(w["heavy_poise"]) * GameState.get_poise_multiplier())),
		def_pct,
	]

	# Rebuild Weapon Cards
	for c in weapon_list.get_children():
		c.queue_free()

	for wid in GameState.WEAPON_ORDER:
		var wd := GameState.get_weapon_data(wid)
		var owned := wid in GameState.unlocked_weapons
		var equipped := (wid == GameState.equipped_weapon_id)

		var card := PanelContainer.new()
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 4)
		card.add_child(box)

		var top := HBoxContainer.new()
		box.add_child(top)

		var name_lbl := Label.new()
		name_lbl.text = "%s   (%.1f kg)" % [wd["name"], float(wd["weight"])]
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.add_theme_font_size_override("font_size", 15)
		name_lbl.add_theme_color_override("font_color", Color(0.98, 0.85, 0.48) if equipped else (Color(0.92, 0.93, 0.96) if owned else Color(0.48, 0.50, 0.56)))
		top.add_child(name_lbl)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(104, 28)
		if equipped:
			btn.text = "EQUIPPED"
			btn.disabled = true
		elif owned:
			btn.text = "Equip"
			btn.pressed.connect(func(): GameState.equip_weapon(wid))
		else:
			btn.text = "Locked"
			btn.disabled = true
		top.add_child(btn)

		var desc_lbl := Label.new()
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.add_theme_font_size_override("font_size", 12)
		if owned:
			desc_lbl.text = "DMG %d/%d • Poise %d • Reach %.1fm • 2H +%.0f%% — %s" % [
				int(wd["light_dmg"]),
				int(wd["heavy_dmg"]),
				int(wd["heavy_poise"]),
				float(wd["reach"]),
				(float(wd["two_hand_bonus"]) - 1.0) * 100.0,
				wd["desc"],
			]
			desc_lbl.add_theme_color_override("font_color", Color(0.74, 0.77, 0.84))
		else:
			desc_lbl.text = WEAPON_HINTS.get(wid, "Explore the fortress to uncover this weapon.")
			desc_lbl.add_theme_color_override("font_color", Color(0.54, 0.56, 0.62))
		box.add_child(desc_lbl)

		weapon_list.add_child(card)

	# Shield & Two-Hand buttons
	shield_btn.text = "Kite Shield: EQUIPPED (%.1f kg) — Click to Unequip" % GameState.SHIELD_WEIGHT if GameState.shield_equipped else "Kite Shield: UNEQUIPPED (0 kg) — Click to Equip"
	stance_btn.text = "Grip Stance: TWO-HANDED (+%.0f%% DMG / +35%% Poise)" % ((float(w["two_hand_bonus"]) - 1.0) * 100.0) if GameState.two_handing else "Grip Stance: ONE-HANDED (Shield Guard & Parry Ready)"

	# Rebuild Armor Tier buttons
	for c in armor_list.get_children():
		c.queue_free()

	for i in range(GameState.ARMOR_TIERS.size()):
		var tier_data: Dictionary = GameState.ARMOR_TIERS[i]
		var abtn := Button.new()
		var active := (i == GameState.armor_tier_idx)
		abtn.text = "%s%s  (%.1f kg • -%d%% DMG)" % [
			"✓ " if active else "",
			tier_data["name"],
			float(tier_data["weight"]),
			int(round(float(tier_data["defense"]) * 100.0)),
		]
		abtn.disabled = active
		var idx_copy := i
		abtn.pressed.connect(func(): GameState.set_armor_tier(idx_copy))
		armor_list.add_child(abtn)


func _on_shield_pressed() -> void:
	GameState.set_shield_equipped(not GameState.shield_equipped)


func _on_stance_pressed() -> void:
	GameState.toggle_two_handing()


func _on_close_pressed() -> void:
	SoundManager.play("ui_click", -5.0, 0.92)
	visible = false
	closed.emit()
