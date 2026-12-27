class_name GameHUD
extends CanvasLayer
## Dark gothic Soulslike HUD: HP/Stamina/Flasks, Weapon/Stance/Roll Tier readout,
## Soul-Ash counter, Boss HP bar, low-HP danger pulse, save badge, Armory/Inventory,
## Watch-Holdout Attributes + Branching Skill Tree, and Pause/Settings menus.

const INTRO_SCENE_PATH := "res://scenes/ui/intro_screen.tscn"

@onready var low_hp_overlay: ColorRect = $LowHpOverlay
@onready var hp_bar: ProgressBar = $MarginTopLeft/VBox/HPBar
@onready var stamina_bar: ProgressBar = $MarginTopLeft/VBox/StaminaBar
@onready var flask_label: Label = $MarginTopLeft/VBox/FlaskLabel
@onready var loadout_label: Label = $MarginTopLeft/VBox/LoadoutLabel
@onready var controls_hint: Label = $MarginTopLeft/VBox/ControlsHint
@onready var salt_label: Label = $MarginTopRight/VBox/SaltLabel
@onready var level_label: Label = $MarginTopRight/VBox/LevelLabel
@onready var fps_label: Label = $MarginTopRight/VBox/FpsLabel
@onready var save_badge: Label = $SaveBadge
@onready var prompt_label: Label = $PromptLabel

@onready var boss_container: VBoxContainer = $BossBarContainer
@onready var boss_name_label: Label = $BossBarContainer/BossNameLabel
@onready var boss_hp_bar: ProgressBar = $BossBarContainer/BossHPBar

@onready var banner_panel: PanelContainer = $BannerPanel
@onready var banner_title: Label = $BannerPanel/VBox/BannerTitle
@onready var banner_subtitle: Label = $BannerPanel/VBox/BannerSubtitle

@onready var sanctuary_modal: PanelContainer = $SanctuaryModal
@onready var sanctuary_tabs: TabContainer = $SanctuaryModal/VBox/Tabs
@onready var modal_info: Label = $SanctuaryModal/VBox/Tabs/Attributes/InfoLabel
@onready var vit_btn: Button = $SanctuaryModal/VBox/Tabs/Attributes/VitButton
@onready var end_btn: Button = $SanctuaryModal/VBox/Tabs/Attributes/EndButton
@onready var str_btn: Button = $SanctuaryModal/VBox/Tabs/Attributes/StrButton
@onready var skill_tree_panel: SkillTreePanel = $"SanctuaryModal/VBox/Tabs/Skill Tree"
@onready var hearth_armory_btn: Button = $SanctuaryModal/VBox/FooterRow/ArmoryFromHearthBtn
@onready var close_btn: Button = $SanctuaryModal/VBox/FooterRow/CloseButton

@onready var inventory_menu: InventoryMenu = $InventoryMenu

@onready var pause_modal: PanelContainer = $PauseModal
@onready var resume_btn: Button = $PauseModal/VBox/ResumeButton
@onready var pause_armory_btn: Button = $PauseModal/VBox/ArmoryButton
@onready var save_now_btn: Button = $PauseModal/VBox/SaveNowButton
@onready var pause_settings_btn: Button = $PauseModal/VBox/SettingsButton
@onready var title_btn: Button = $PauseModal/VBox/TitleButton
@onready var pause_quit_btn: Button = $PauseModal/VBox/QuitButton
@onready var settings_menu: SettingsMenu = $SettingsMenu

var _banner_timer: float = 0.0
var _save_badge_timer: float = 0.0
var _low_hp_ratio: float = 1.0
var _pulse_time: float = 0.0
var _active_player: Player = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	SaveManager.in_active_game = true
	SoundManager.set_intro_music(false)
	boss_container.visible = false
	banner_panel.visible = false
	sanctuary_modal.visible = false
	inventory_menu.visible = false
	pause_modal.visible = false
	settings_menu.visible = false
	save_badge.visible = false
	low_hp_overlay.color = Color(0.55, 0.04, 0.04, 0.0)
	prompt_label.text = ""

	# Wire GameState, SaveManager & SettingsManager signals
	GameState.salt_changed.connect(_on_salt_changed)
	GameState.stats_changed.connect(_refresh_modal)
	GameState.equipment_changed.connect(_refresh_loadout_label)
	GameState.skills_changed.connect(_refresh_modal)
	GameState.flasks_changed.connect(_on_flasks_changed)
	GameState.prompt_changed.connect(_on_prompt_changed)
	GameState.banner_requested.connect(_on_banner_requested)
	GameState.boss_started.connect(_on_boss_started)
	GameState.boss_health_changed.connect(_on_boss_health_changed)
	GameState.boss_defeated.connect(_on_boss_defeated)
	GameState.sanctuary_rested.connect(_on_sanctuary_rested)
	SaveManager.game_saved.connect(_on_game_saved)
	SettingsManager.settings_changed.connect(_apply_hud_settings)

	# Wire Watch-Holdout Level-Up & Skill Tree buttons
	vit_btn.pressed.connect(func(): GameState.try_level_up("vitality"))
	end_btn.pressed.connect(func(): GameState.try_level_up("endurance"))
	str_btn.pressed.connect(func(): GameState.try_level_up("strength"))
	hearth_armory_btn.pressed.connect(func():
		sanctuary_modal.visible = false
		_open_inventory()
	)
	close_btn.pressed.connect(_close_sanctuary_modal)
	inventory_menu.closed.connect(_on_inventory_closed)

	# Wire Pause Menu & Settings buttons
	resume_btn.pressed.connect(_close_pause_menu)
	pause_armory_btn.pressed.connect(func():
		pause_modal.visible = false
		get_tree().paused = false
		_open_inventory()
	)
	save_now_btn.pressed.connect(func(): SaveManager.save_current_slot(true))
	pause_settings_btn.pressed.connect(_open_pause_settings)
	title_btn.pressed.connect(_return_to_title)
	pause_quit_btn.pressed.connect(func():
		SaveManager.save_current_slot(false)
		get_tree().quit()
	)
	if OS.has_feature("web"):
		pause_quit_btn.visible = false
	settings_menu.closed.connect(_on_pause_settings_closed)

	_on_salt_changed(GameState.salt)
	_on_flasks_changed(GameState.current_flasks, GameState.max_flasks)
	_apply_hud_settings()

	call_deferred("_bind_scene_nodes")


func _bind_scene_nodes() -> void:
	var player := get_tree().get_first_node_in_group("player") as Player
	if player != null:
		_active_player = player
		player.health.health_changed.connect(_on_player_hp_changed)
		player.stamina_changed.connect(_on_player_stamina_changed)
		player.parry_succeeded.connect(_on_parry_succeeded)
		_on_player_hp_changed(player.health.current_hp, player.health.max_hp)
		_on_player_stamina_changed(player.current_stamina, player.max_stamina)

	for node in get_tree().get_nodes_in_group("sanctuaries"):
		if node is Sanctuary:
			(node as Sanctuary).sanctuary_menu_requested.connect(_open_sanctuary_modal)


func _unhandled_input(event: InputEvent) -> void:
	# Support Gamepad Start button to open/close Pause menu
	if event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed:
		if (event as InputEventJoypadButton).button_index == JOY_BUTTON_START:
			_handle_cancel_or_pause()
			get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_pulse_time += delta
	if fps_label.visible:
		fps_label.text = "%d FPS" % Engine.get_frames_per_second()

	if _low_hp_ratio > 0.0 and _low_hp_ratio < 0.30 and not get_tree().paused:
		var pulse := 0.11 + 0.08 * sin(_pulse_time * 5.2)
		low_hp_overlay.color.a = pulse
	else:
		low_hp_overlay.color.a = move_toward(low_hp_overlay.color.a, 0.0, delta * 0.8)

	if _save_badge_timer > 0.0:
		_save_badge_timer -= delta
		if _save_badge_timer <= 0.0:
			save_badge.visible = false

	if _banner_timer > 0.0 and not get_tree().paused:
		_banner_timer -= delta
		if _banner_timer <= 0.0:
			banner_panel.visible = false

	if Input.is_action_just_pressed("inventory") and not settings_menu.visible and not pause_modal.visible:
		if inventory_menu.visible:
			inventory_menu.visible = false
			_on_inventory_closed()
		elif not sanctuary_modal.visible:
			_open_inventory()

	if Input.is_action_just_pressed("ui_cancel"):
		_handle_cancel_or_pause()


func _handle_cancel_or_pause() -> void:
	if settings_menu.visible:
		if settings_menu.is_listening_for_key():
			return
		settings_menu.visible = false
		_on_pause_settings_closed()
	elif inventory_menu.visible:
		inventory_menu.visible = false
		_on_inventory_closed()
	elif sanctuary_modal.visible:
		_close_sanctuary_modal()
	elif pause_modal.visible:
		_close_pause_menu()
	else:
		_open_pause_menu()


func _apply_hud_settings() -> void:
	controls_hint.visible = SettingsManager.show_controls_hint
	fps_label.visible = SettingsManager.show_fps_counter
	loadout_label.visible = SettingsManager.show_equip_load_hud
	_on_flasks_changed(GameState.current_flasks, GameState.max_flasks)
	_refresh_loadout_label()

	controls_hint.text = "%s/%s Move | %s Jump | %s Roll | %s Light/Riposte | %s Heavy | %s Guard/Parry | %s 2H | %s Armory | %s Interact" % [
		SettingsManager.get_prompt_label("move_left"),
		SettingsManager.get_prompt_label("move_right"),
		SettingsManager.get_prompt_label("jump"),
		SettingsManager.get_prompt_label("dodge"),
		SettingsManager.get_prompt_label("attack_light"),
		SettingsManager.get_prompt_label("attack_heavy"),
		SettingsManager.get_prompt_label("block"),
		SettingsManager.get_prompt_label("toggle_two_hand"),
		SettingsManager.get_prompt_label("inventory"),
		SettingsManager.get_prompt_label("interact"),
	]


func _refresh_loadout_label() -> void:
	if not is_node_ready():
		return
	var w := GameState.get_weapon_data()
	var stance := "2H" if GameState.two_handing else ("1H+Shield" if GameState.shield_equipped else "1H")
	var tier := GameState.get_roll_tier()
	var sp_str := ("  •  %d SP Ready!" % GameState.skill_points) if GameState.skill_points > 0 else ""
	loadout_label.text = "%s [%s]  •  %s ROLL  •  [%s] Armory%s" % [
		w["name"],
		stance,
		tier,
		SettingsManager.get_prompt_label("inventory"),
		sp_str,
	]


func _open_inventory() -> void:
	SoundManager.play("ui_click", -5.0)
	if _active_player != null:
		_active_player.set_in_menu(true)
	inventory_menu.open_menu()


func _on_inventory_closed() -> void:
	if _active_player != null:
		_active_player.set_in_menu(false)


func _on_game_saved(slot_id: int) -> void:
	var roman := ["I", "II", "III"]
	save_badge.text = "SAVED  •  SLOT %s" % roman[clampi(slot_id - 1, 0, 2)]
	save_badge.visible = true
	_save_badge_timer = 2.0


func _open_pause_menu() -> void:
	SoundManager.play("ui_click", -5.0)
	get_tree().paused = true
	pause_modal.visible = true
	resume_btn.grab_focus()


func _close_pause_menu() -> void:
	SoundManager.play("ui_click", -5.5, 0.92)
	pause_modal.visible = false
	settings_menu.visible = false
	get_tree().paused = false
	if _active_player != null:
		_active_player.set_in_menu(false)


func _open_pause_settings() -> void:
	SoundManager.play("ui_click", -5.0)
	pause_modal.visible = false
	settings_menu.sync_from_manager()
	settings_menu.visible = true


func _on_pause_settings_closed() -> void:
	pause_modal.visible = true
	pause_settings_btn.grab_focus()


func _return_to_title() -> void:
	SaveManager.save_current_slot(true)
	SaveManager.in_active_game = false
	get_tree().paused = false
	get_tree().change_scene_to_file(INTRO_SCENE_PATH)


func _on_player_hp_changed(current: float, maximum: float) -> void:
	hp_bar.max_value = maximum
	hp_bar.value = current
	_low_hp_ratio = current / max(1.0, maximum)


func _on_player_stamina_changed(current: float, maximum: float) -> void:
	stamina_bar.max_value = maximum
	stamina_bar.value = current


func _on_flasks_changed(current: int, maximum: int) -> void:
	flask_label.text = "FLASKS [%s]: %d / %d" % [SettingsManager.get_prompt_label("heal"), current, maximum]


func _on_salt_changed(new_salt: int) -> void:
	salt_label.text = "SOUL-ASH: %d" % new_salt
	level_label.text = "%s  •  LV.%d %s" % [
		GameState.get_character_name().to_upper(),
		GameState.level,
		String(GameState.character_profile.get("class_name", "Knight")),
	]
	_refresh_modal()


func _on_prompt_changed(text: String) -> void:
	prompt_label.text = text


func _on_parry_succeeded() -> void:
	_on_banner_requested(
		"PARRIED!",
		"Press [%s] in front of your foe for a Riposte Execution!" % SettingsManager.get_prompt_label("attack_light"),
		Color(1.0, 0.90, 0.42)
	)


func _on_banner_requested(title: String, subtitle: String, color: Color) -> void:
	banner_title.text = title
	banner_title.add_theme_color_override("font_color", color)
	banner_subtitle.text = subtitle
	banner_panel.visible = true
	_banner_timer = 2.6


func _on_boss_started(boss_name: String, max_hp: float) -> void:
	boss_name_label.text = boss_name
	boss_hp_bar.max_value = max_hp
	boss_hp_bar.value = max_hp
	boss_container.visible = true


func _on_boss_health_changed(current_hp: float, max_hp: float) -> void:
	boss_hp_bar.max_value = max_hp
	boss_hp_bar.value = current_hp


func _on_boss_defeated(_boss_name: String) -> void:
	boss_container.visible = false


func _on_sanctuary_rested() -> void:
	if not GameState.boss_is_dead:
		boss_container.visible = false


func _open_sanctuary_modal(player: Player) -> void:
	_active_player = player
	player.set_in_menu(true)
	sanctuary_modal.visible = true
	sanctuary_tabs.current_tab = 0
	_refresh_modal()


func _close_sanctuary_modal() -> void:
	sanctuary_modal.visible = false
	if _active_player != null:
		_active_player.set_in_menu(false)


func _refresh_modal() -> void:
	if not is_node_ready():
		return
	var cost := GameState.get_level_up_cost()
	var can_afford := GameState.salt >= cost
	modal_info.text = "Soul-Ash: %d  |  Next Level: %d Ash (+1 Skill Point)  |  Skill Points: %d" % [
		GameState.salt, cost, GameState.skill_points
	]
	vit_btn.text = "Vitality (Lv %d) — +20 Max HP" % GameState.vitality
	end_btn.text = "Endurance (Lv %d) — +15 Max Stamina & +3 kg Equip Load" % GameState.endurance
	str_btn.text = "Strength (Lv %d) — +14%% Attack Damage" % GameState.strength
	vit_btn.disabled = not can_afford
	end_btn.disabled = not can_afford
	str_btn.disabled = not can_afford
	if skill_tree_panel != null:
		skill_tree_panel.refresh_tree()
	_refresh_loadout_label()
