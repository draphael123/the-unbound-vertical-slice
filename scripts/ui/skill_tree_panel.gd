class_name SkillTreePanel
extends VBoxContainer
## 3-Branch Salt-inspired Skill Tree ("Tree of the Unbound") shown inside the Watch-Holdout menu.

@onready var points_label: Label = $PointsLabel
@onready var columns: HBoxContainer = $Columns

const BRANCHES: Array[Dictionary] = [
	{"key": "Bastion", "title": "BASTION", "color": Color(0.54, 0.78, 0.96)},
	{"key": "Executioner", "title": "EXECUTIONER", "color": Color(0.96, 0.50, 0.34)},
	{"key": "Skirmisher", "title": "SKIRMISHER", "color": Color(0.55, 0.90, 0.56)},
]


func _ready() -> void:
	GameState.skills_changed.connect(refresh_tree)
	GameState.stats_changed.connect(refresh_tree)
	refresh_tree()


func refresh_tree() -> void:
	if not is_node_ready():
		return

	points_label.text = "Available Skill Points: %d   (Earn +1 Skill Point every Level-Up or from Boss/Cache)" % GameState.skill_points
	points_label.add_theme_color_override(
		"font_color",
		Color(0.98, 0.86, 0.45) if GameState.skill_points > 0 else Color(0.68, 0.70, 0.76)
	)

	for c in columns.get_children():
		c.queue_free()

	for b in BRANCHES:
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 6)

		var hdr := Label.new()
		hdr.text = String(b["title"])
		hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hdr.add_theme_font_size_override("font_size", 15)
		hdr.add_theme_color_override("font_color", b["color"])
		col.add_child(hdr)

		var branch_nodes: Array[Dictionary] = []
		for n in GameState.SKILL_NODES:
			if String(n["branch"]) == String(b["key"]):
				branch_nodes.append(n)

		for i in range(branch_nodes.size()):
			var nd := branch_nodes[i]
			var sid := String(nd["id"])
			var owned := GameState.has_skill(sid)
			var unlockable := GameState.can_unlock_skill(sid)

			if i > 0:
				var arrow := Label.new()
				arrow.text = "↓"
				arrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				arrow.add_theme_font_size_override("font_size", 14)
				arrow.add_theme_color_override("font_color", b["color"] if owned or unlockable else Color(0.36, 0.38, 0.44))
				col.add_child(arrow)

			var card := PanelContainer.new()
			var inner := VBoxContainer.new()
			inner.add_theme_constant_override("separation", 3)
			card.add_child(inner)

			var btn := Button.new()
			btn.custom_minimum_size = Vector2(0, 32)
			if owned:
				btn.text = "★ %s (UNLOCKED)" % nd["name"]
				btn.disabled = true
			elif unlockable:
				btn.text = "Unlock %s (1 SP)" % nd["name"]
				var sid_copy := sid
				btn.pressed.connect(func(): GameState.try_unlock_skill(sid_copy))
			else:
				btn.text = "🔒 %s" % nd["name"]
				btn.disabled = true
			inner.add_child(btn)

			var desc := Label.new()
			desc.text = String(nd["desc"])
			desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			desc.add_theme_font_size_override("font_size", 12)
			desc.add_theme_color_override(
				"font_color",
				Color(0.92, 0.93, 0.96) if (owned or unlockable) else Color(0.52, 0.54, 0.60)
			)
			inner.add_child(desc)

			col.add_child(card)

		columns.add_child(col)
