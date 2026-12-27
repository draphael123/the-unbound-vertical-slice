class_name CharacterCreator
extends Control
## Salt and Sanctuary-inspired Character Creator with 4 Starting Classes,
## live 3D weapon/shield & headgear swapping, and multi-variant idle preview.

signal embark_requested()
signal back_requested()

@onready var class_badge: Label = $MainPanel/HBox/LeftColumn/ClassBadge
@onready var name_input: LineEdit = $MainPanel/HBox/RightColumn/NameRow/NameInput
@onready var class_val: Label = $MainPanel/HBox/RightColumn/ClassRow/Value
@onready var origin_val: Label = $MainPanel/HBox/RightColumn/OriginRow/Value
@onready var keepsake_val: Label = $MainPanel/HBox/RightColumn/KeepsakeRow/Value
@onready var hair_style_val: Label = $MainPanel/HBox/RightColumn/HairStyleRow/Value
@onready var skin_val: Label = $MainPanel/HBox/RightColumn/SkinRow/Value
@onready var skin_swatch: ColorRect = $MainPanel/HBox/RightColumn/SkinRow/Swatch
@onready var hair_color_val: Label = $MainPanel/HBox/RightColumn/HairColorRow/Value
@onready var hair_color_swatch: ColorRect = $MainPanel/HBox/RightColumn/HairColorRow/Swatch
@onready var cloak_val: Label = $MainPanel/HBox/RightColumn/CloakRow/Value
@onready var cloak_swatch: ColorRect = $MainPanel/HBox/RightColumn/CloakRow/Swatch
@onready var armor_val: Label = $MainPanel/HBox/RightColumn/ArmorRow/Value
@onready var armor_swatch: ColorRect = $MainPanel/HBox/RightColumn/ArmorRow/Swatch
@onready var eye_val: Label = $MainPanel/HBox/RightColumn/EyeRow/Value
@onready var eye_swatch: ColorRect = $MainPanel/HBox/RightColumn/EyeRow/Swatch
@onready var voice_val: Label = $MainPanel/HBox/RightColumn/VoiceRow/Value

@onready var origin_desc: Label = $MainPanel/HBox/LeftColumn/InfoBox/OriginDesc
@onready var keepsake_desc: Label = $MainPanel/HBox/LeftColumn/InfoBox/KeepsakeDesc

@onready var preview_viewport: SubViewport = $MainPanel/HBox/LeftColumn/ViewportFrame/SubViewportContainer/SubViewport
@onready var preview_turn_table: Node3D = $MainPanel/HBox/LeftColumn/ViewportFrame/SubViewportContainer/SubViewport/StageRoot/Turntable
@onready var preview_rig: ModelRig = $MainPanel/HBox/LeftColumn/ViewportFrame/SubViewportContainer/SubViewport/StageRoot/Turntable/ModelRig
@onready var preview_torch: OmniLight3D = $MainPanel/HBox/LeftColumn/ViewportFrame/SubViewportContainer/SubViewport/StageRoot/TorchLight

var _auto_rotate: bool = true
var _time: float = 0.0
var _swing_timer: float = 0.0


func _ready() -> void:
	_build_preview_pedestal()
	_wire_buttons()
	sync_ui_from_profile()


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	if preview_torch != null:
		preview_torch.light_energy = 2.6 + sin(_time * 7.5) * 0.25
	if _auto_rotate and preview_turn_table != null:
		preview_turn_table.rotation.y += delta * 0.45
	if _swing_timer > 0.0:
		_swing_timer -= delta
		if _swing_timer <= 0.0 and preview_rig != null:
			var cls := GameState.get_class_data()
			preview_rig.play_anim("Idle" if bool(cls["shield"]) else "Idle_TwoHand")


func open_creator() -> void:
	visible = true
	sync_ui_from_profile()
	name_input.grab_focus()


func sync_ui_from_profile() -> void:
	var p := GameState.character_profile
	name_input.text = String(p.get("name", "Unbound"))

	var cls_i := clampi(int(p.get("class_idx", 0)), 0, GameState.CLASSES.size() - 1)
	var cls := GameState.CLASSES[cls_i]
	p["class_name"] = String(cls["name"])
	class_val.text = String(cls["name"])
	var wdata := GameState.get_weapon_data(String(cls["weapon"]))
	class_badge.text = "%s  •  %s  |  VIT %d • END %d • STR %d • %d Flasks" % [
		cls["name"],
		wdata["name"],
		int(cls["vit"]),
		int(cls["end"]),
		int(cls["str"]),
		int(cls["flasks"]),
	]

	var origin_i := clampi(int(p.get("origin_idx", 0)), 0, GameState.ORIGINS.size() - 1)
	origin_val.text = GameState.ORIGINS[origin_i]["name"]
	origin_desc.text = "%s — %s" % [cls["tagline"], GameState.ORIGINS[origin_i]["desc"]]

	var keep_i := clampi(int(p.get("keepsake_idx", 0)), 0, GameState.KEEPSAKES.size() - 1)
	keepsake_val.text = GameState.KEEPSAKES[keep_i]["name"]
	keepsake_desc.text = "Keepsake — %s: %s" % [GameState.KEEPSAKES[keep_i]["name"], GameState.KEEPSAKES[keep_i]["desc"]]

	var style_i := clampi(int(p.get("hair_style_idx", 0)), 0, GameState.HAIR_STYLES.size() - 1)
	hair_style_val.text = GameState.HAIR_STYLES[style_i]

	var skin_i := clampi(int(p.get("skin_idx", 1)), 0, GameState.SKIN_COLORS.size() - 1)
	skin_val.text = GameState.SKIN_COLORS[skin_i]["name"]
	skin_swatch.color = GameState.SKIN_COLORS[skin_i]["color"]

	var hcol_i := clampi(int(p.get("hair_color_idx", 0)), 0, GameState.HAIR_COLORS.size() - 1)
	hair_color_val.text = GameState.HAIR_COLORS[hcol_i]["name"]
	hair_color_swatch.color = GameState.HAIR_COLORS[hcol_i]["color"]

	var cloak_i := clampi(int(p.get("cloak_idx", 0)), 0, GameState.CLOAK_COLORS.size() - 1)
	cloak_val.text = GameState.CLOAK_COLORS[cloak_i]["name"]
	cloak_swatch.color = GameState.CLOAK_COLORS[cloak_i]["color"]

	var armor_i := clampi(int(p.get("armor_idx", 0)), 0, GameState.ARMOR_FINISHES.size() - 1)
	armor_val.text = GameState.ARMOR_FINISHES[armor_i]["name"]
	armor_swatch.color = GameState.ARMOR_FINISHES[armor_i]["color"]

	var eye_i := clampi(int(p.get("eye_idx", 0)), 0, GameState.EYE_COLORS.size() - 1)
	eye_val.text = GameState.EYE_COLORS[eye_i]["name"]
	eye_swatch.color = GameState.EYE_COLORS[eye_i]["color"]

	var voice_i := clampi(int(p.get("voice_idx", 1)), 0, GameState.VOICE_PITCHES.size() - 1)
	voice_val.text = GameState.VOICE_PITCHES[voice_i]["name"]

	if preview_rig != null:
		preview_rig.apply_character_profile(p)
		var has_shield := bool(cls["shield"])
		preview_rig.apply_equipment_visuals(String(cls["weapon"]), 1 if has_shield else 0, 0 if has_shield else 1)
		if _swing_timer <= 0.0:
			preview_rig.play_anim("Idle" if has_shield else "Idle_TwoHand")


func _wire_buttons() -> void:
	name_input.text_changed.connect(func(new_text: String): GameState.character_profile["name"] = new_text)

	var class_row := get_node("MainPanel/HBox/RightColumn/ClassRow")
	(class_row.get_node("PrevBtn") as Button).pressed.connect(func(): _step_class(-1))
	(class_row.get_node("NextBtn") as Button).pressed.connect(func(): _step_class(1))

	_bind_cycle("OriginRow", "origin_idx", GameState.ORIGINS.size())
	_bind_cycle("KeepsakeRow", "keepsake_idx", GameState.KEEPSAKES.size())
	_bind_cycle("HairStyleRow", "hair_style_idx", GameState.HAIR_STYLES.size())
	_bind_cycle("SkinRow", "skin_idx", GameState.SKIN_COLORS.size())
	_bind_cycle("HairColorRow", "hair_color_idx", GameState.HAIR_COLORS.size())
	_bind_cycle("CloakRow", "cloak_idx", GameState.CLOAK_COLORS.size())
	_bind_cycle("ArmorRow", "armor_idx", GameState.ARMOR_FINISHES.size())
	_bind_cycle("EyeRow", "eye_idx", GameState.EYE_COLORS.size())
	_bind_cycle("VoiceRow", "voice_idx", GameState.VOICE_PITCHES.size(), true)

	# 3D Preview controls
	$MainPanel/HBox/LeftColumn/PreviewControls/RotLeftBtn.pressed.connect(func():
		_auto_rotate = false
		preview_turn_table.rotation.y -= 0.45
		SoundManager.play("ui_click", -6.0)
	)
	$MainPanel/HBox/LeftColumn/PreviewControls/RotRightBtn.pressed.connect(func():
		_auto_rotate = false
		preview_turn_table.rotation.y += 0.45
		SoundManager.play("ui_click", -6.0)
	)
	$MainPanel/HBox/LeftColumn/PreviewControls/SwingBtn.pressed.connect(func():
		if preview_rig != null:
			preview_rig.play_anim("AttackHeavy", 1.0, true)
			_swing_timer = 0.60
			SoundManager.play("sword_heavy", -3.0, GameState.get_voice_pitch())
	)

	# Bottom bar actions
	$MainPanel/HBox/RightColumn/ActionRow/RandomizeButton.pressed.connect(_on_randomize_pressed)
	$MainPanel/HBox/RightColumn/ActionRow/BackButton.pressed.connect(_on_back_pressed)
	$MainPanel/HBox/RightColumn/ActionRow/EmbarkButton.pressed.connect(_on_embark_pressed)


func _step_class(delta_step: int) -> void:
	var p := GameState.character_profile
	var cur := int(p.get("class_idx", 0))
	var next_i := posmod(cur + delta_step, GameState.CLASSES.size())
	p["class_idx"] = next_i
	var cls := GameState.CLASSES[next_i]
	p["hair_style_idx"] = int(cls["default_head"])
	p["cloak_idx"] = int(cls["default_cloak"])
	p["armor_idx"] = int(cls["default_armor"])
	sync_ui_from_profile()
	SoundManager.play("stance_shift", -4.0)


func _bind_cycle(row_name: String, key: String, count: int, preview_voice: bool = false) -> void:
	var row := get_node("MainPanel/HBox/RightColumn/" + row_name)
	var prev_btn: Button = row.get_node("PrevBtn")
	var next_btn: Button = row.get_node("NextBtn")

	prev_btn.pressed.connect(func(): _step_option(key, -1, count, preview_voice))
	next_btn.pressed.connect(func(): _step_option(key, 1, count, preview_voice))


func _step_option(key: String, delta_step: int, count: int, preview_voice: bool) -> void:
	var cur := int(GameState.character_profile.get(key, 0))
	GameState.character_profile[key] = posmod(cur + delta_step, count)
	sync_ui_from_profile()
	if preview_voice:
		SoundManager.play("sword_swing", -4.0, GameState.get_voice_pitch(), 0.0)
	else:
		SoundManager.play("ui_click", -5.0)


func _on_randomize_pressed() -> void:
	var p := GameState.character_profile
	p["class_idx"] = randi() % GameState.CLASSES.size()
	p["origin_idx"] = randi() % GameState.ORIGINS.size()
	p["keepsake_idx"] = randi() % GameState.KEEPSAKES.size()
	p["hair_style_idx"] = randi() % GameState.HAIR_STYLES.size()
	p["skin_idx"] = randi() % GameState.SKIN_COLORS.size()
	p["hair_color_idx"] = randi() % GameState.HAIR_COLORS.size()
	p["cloak_idx"] = randi() % GameState.CLOAK_COLORS.size()
	p["armor_idx"] = randi() % GameState.ARMOR_FINISHES.size()
	p["eye_idx"] = randi() % GameState.EYE_COLORS.size()
	p["voice_idx"] = randi() % GameState.VOICE_PITCHES.size()
	sync_ui_from_profile()
	SoundManager.play("level_up", -6.0, 1.15, 0.04)


func _on_back_pressed() -> void:
	SoundManager.play("ui_click", -5.0, 0.92)
	visible = false
	back_requested.emit()


func _on_embark_pressed() -> void:
	var clean_name := name_input.text.strip_edges()
	GameState.character_profile["name"] = clean_name if clean_name != "" else "Unbound"
	SoundManager.play("sanctuary_rest", -3.0, 1.0, 0.0)
	visible = false
	embark_requested.emit()


func _build_preview_pedestal() -> void:
	var stage := preview_turn_table.get_parent() as Node3D
	if stage == null:
		return
	var pedestal := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.85
	mesh.bottom_radius = 1.05
	mesh.height = 0.28
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.16, 0.17, 0.21)
	mat.roughness = 0.92
	mesh.surface_set_material(0, mat)
	pedestal.mesh = mesh
	pedestal.position = Vector3(0.0, -0.14, 0.0)
	stage.add_child(pedestal)
