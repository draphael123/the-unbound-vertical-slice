class_name SaveSlotsMenu
extends PanelContainer
## 3-Slot Save Selection & Management panel embedded in the Title Screen.

signal load_slot_requested(slot_id: int)
signal new_slot_requested(slot_id: int)
signal closed()

@onready var slots_list: VBoxContainer = $VBox/SlotsList
@onready var back_btn: Button = $VBox/BackButton


func _ready() -> void:
	back_btn.pressed.connect(func():
		SoundManager.play("ui_click", -5.0, 0.92)
		visible = false
		closed.emit()
	)
	refresh_slots()


func open_menu() -> void:
	refresh_slots()
	visible = true
	back_btn.grab_focus()


func refresh_slots() -> void:
	for child in slots_list.get_children():
		child.queue_free()

	var roman := ["I", "II", "III"]
	for slot_id in range(1, SaveManager.MAX_SLOTS + 1):
		var info := SaveManager.get_slot_summary(slot_id)
		var card := PanelContainer.new()
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.09, 0.095, 0.125, 0.94)
		style.border_width_left = 1
		style.border_width_top = 1
		style.border_width_right = 1
		style.border_width_bottom = 1
		style.border_color = Color(0.45, 0.37, 0.25, 0.85)
		style.content_margin_left = 14.0
		style.content_margin_top = 10.0
		style.content_margin_right = 14.0
		style.content_margin_bottom = 10.0
		card.add_theme_stylebox_override("panel", style)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		card.add_child(row)

		var info_col := VBoxContainer.new()
		info_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info_col)

		var title := Label.new()
		title.add_theme_font_size_override("font_size", 16)
		var sub := Label.new()
		sub.add_theme_font_size_override("font_size", 12)
		sub.add_theme_color_override("font_color", Color(0.74, 0.75, 0.80))

		if info.get("exists", false):
			title.add_theme_color_override("font_color", Color(0.95, 0.84, 0.56))
			title.text = "Slot %s  —  %s  (Lv. %d • %s)" % [
				roman[slot_id - 1],
				info["name"],
				int(info["level"]),
				info["regiment"],
			]
			var badges: Array[String] = []
			badges.append("%d Soul-Ash" % int(info["salt"]))
			badges.append("Time %s" % SaveManager.format_playtime(float(info["playtime_sec"])))
			if bool(info["shortcut_unlocked"]):
				badges.append("Gate Open")
			if bool(info["boss_is_dead"]):
				badges.append("Siege-Warden Slain")
			sub.text = "  •  ".join(badges)
			info_col.add_child(title)
			info_col.add_child(sub)

			var load_btn := Button.new()
			load_btn.text = "Load"
			load_btn.custom_minimum_size = Vector2(78, 34)
			load_btn.pressed.connect(func():
				SoundManager.play("save_chime", -3.0, 1.0, 0.0)
				visible = false
				load_slot_requested.emit(slot_id)
			)
			row.add_child(load_btn)

			var del_btn := Button.new()
			del_btn.text = "Delete"
			del_btn.custom_minimum_size = Vector2(74, 34)
			del_btn.pressed.connect(func():
				SoundManager.play("ui_click", -4.0, 0.78)
				SaveManager.delete_slot(slot_id)
				refresh_slots()
			)
			row.add_child(del_btn)
		else:
			title.add_theme_color_override("font_color", Color(0.56, 0.58, 0.64))
			title.text = "Slot %s  —  Empty" % roman[slot_id - 1]
			sub.text = "Forge a new risen soldier in this save slot."
			info_col.add_child(title)
			info_col.add_child(sub)

			var new_btn := Button.new()
			new_btn.text = "New Hero"
			new_btn.custom_minimum_size = Vector2(110, 34)
			new_btn.pressed.connect(func():
				SoundManager.play("ui_click", -4.0)
				visible = false
				new_slot_requested.emit(slot_id)
			)
			row.add_child(new_btn)

		slots_list.add_child(card)
