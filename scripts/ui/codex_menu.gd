class_name CodexMenu
extends PanelContainer
## 3-Tab Chronicle & Bestiary Journal: Bestiary (kills + parry tips), Armory Lore, and Fallen Kingdom.

signal closed()

@onready var bestiary_list: VBoxContainer = $VBox/Tabs/Bestiary/Scroll/List
@onready var armory_list: VBoxContainer = $"VBox/Tabs/Armory Lore/Scroll/List"
@onready var chronicle_list: VBoxContainer = $VBox/Tabs/Chronicle/Scroll/List
@onready var close_btn: Button = $VBox/CloseButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	close_btn.pressed.connect(_on_close_pressed)
	refresh_codex()


func open_menu() -> void:
	visible = true
	refresh_codex()
	close_btn.grab_focus()


func refresh_codex() -> void:
	if not is_node_ready():
		return

	# 1. Bestiary Tab
	for c in bestiary_list.get_children():
		c.queue_free()
	for entry in GameState.BESTIARY_DATA:
		var eid := String(entry["id"])
		var kills := int(GameState.bestiary_kills.get(eid, 0))
		var discovered := kills > 0
		var card := _make_card(
			"%s   —   %s" % [entry["name"], entry["subtitle"]] if discovered else "???   (Defeat this foe to record in Bestiary)",
			"Slain: %d   •   %s\n%s" % [kills, entry["tip"], entry["lore"]] if discovered else "Encounter and defeat this enemy on the battlements to reveal its tactics and chronicle.",
			Color(0.96, 0.84, 0.50) if discovered else Color(0.54, 0.56, 0.62)
		)
		bestiary_list.add_child(card)

	# 2. Armory Lore Tab
	for c in armory_list.get_children():
		c.queue_free()
	for wid in GameState.WEAPON_ORDER:
		var wd := GameState.get_weapon_data(wid)
		var owned := wid in GameState.unlocked_weapons
		var card := _make_card(
			"%s   (%s)" % [wd["name"], "OWNED" if owned else "UNDISCOVERED"],
			"Weight %.1f kg  •  Light %d / Heavy %d  •  Poise %d  •  Reach %.1fm\n%s" % [
				float(wd["weight"]),
				int(wd["light_dmg"]),
				int(wd["heavy_dmg"]),
				int(wd["heavy_poise"]),
				float(wd["reach"]),
				wd["desc"],
			] if owned else "Hidden in an iron-bound garrison war chest somewhere along the outer wall.",
			Color(0.84, 0.90, 1.0) if owned else Color(0.54, 0.56, 0.62)
		)
		armory_list.add_child(card)

	# 3. Chronicle (World Lore) Tab
	for c in chronicle_list.get_children():
		c.queue_free()
	for ch in GameState.LORE_CHAPTERS:
		var cid := String(ch["id"])
		var unlocked := cid in GameState.codex_entries
		var card := _make_card(
			String(ch["title"]) if unlocked else "Locked Chronicle Entry",
			String(ch["lore"]) if unlocked else "Explore the fortress, unbar the shortcut gate, and defeat the Siege-Warden to uncover this chapter.",
			Color(0.95, 0.82, 0.52) if unlocked else Color(0.52, 0.54, 0.60)
		)
		chronicle_list.add_child(card)


func _make_card(title_text: String, body_text: String, title_col: Color) -> PanelContainer:
	var card := PanelContainer.new()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	card.add_child(box)

	var t := Label.new()
	t.text = title_text
	t.add_theme_font_size_override("font_size", 15)
	t.add_theme_color_override("font_color", title_col)
	box.add_child(t)

	var b := Label.new()
	b.text = body_text
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_size_override("font_size", 13)
	b.add_theme_color_override("font_color", Color(0.80, 0.82, 0.88))
	box.add_child(b)
	return card


func _on_close_pressed() -> void:
	SoundManager.play("ui_click", -5.0, 0.92)
	visible = false
	closed.emit()
