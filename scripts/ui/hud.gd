class_name GameHUD
extends CanvasLayer
## Dark gothic Soulslike HUD: HP/Stamina/Flasks, Salt counter, Boss HP bar,
## contextual interact prompts, Souls banners, Sanctuary Level-Up modal,
## and Esc Pause Menu with live Settings.

const INTRO_SCENE_PATH := "res://scenes/ui/intro_screen.tscn"

@onready var hp_bar: ProgressBar = $MarginTopLeft/VBox/HPBar
@onready var stamina_bar: ProgressBar = $MarginTopLeft/VBox/StaminaBar
@onready var flask_label: Label = $MarginTopLeft/VBox/FlaskLabel
@onready var controls_hint: Label = $MarginTopLeft/VBox/ControlsHint
@onready var salt_label: Label = $MarginTopRight/VBox/SaltLabel
@onready var level_label: Label = $MarginTopRight/VBox/LevelLabel
@onready var fps_label: Label = $MarginTopRight/VBox/FpsLabel
@onready var prompt_label: Label = $PromptLabel

@onready var boss_container: VBoxContainer = $BossBarContainer
@onready var boss_name_label: Label = $BossBarContainer/BossNameLabel
@onready var boss_hp_bar: ProgressBar = $BossBarContainer/BossHPBar

@onready var banner_panel: PanelContainer = $BannerPanel
@onready var banner_title: Label = $BannerPanel/VBox/BannerTitle
@onready var banner_subtitle: Label = $BannerPanel/VBox/BannerSubtitle

@onready var sanctuary_modal: PanelContainer = $SanctuaryModal
@onready var modal_info: Label = $SanctuaryModal/VBox/InfoLabel
@onready var vit_btn: Button = $SanctuaryModal/VBox/VitButton
@onready var end_btn: Button = $SanctuaryModal/VBox/EndButton
@onready var str_btn: Button = $SanctuaryModal/VBox/StrButton
@onready var close_btn: Button = $SanctuaryModal/VBox/CloseButton

@onready var pause_modal: PanelContainer = $PauseModal
@onready var resume_btn: Button = $PauseModal/VBox/ResumeButton
@onready var pause_settings_btn: Button = $PauseModal/VBox/SettingsButton
@onready var title_btn: Button = $PauseModal/VBox/TitleButton
@onready var pause_quit_btn: Button = $PauseModal/VBox/QuitButton
@onready var settings_menu: SettingsMenu = $SettingsMenu

var _banner_timer: float = 0.0
var _active_player: Player = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	boss_container.visible = false
	banner_panel.visible = false
	sanctuary_modal.visible = false
	pause_modal.visible = false
	settings_menu.visible = false
	prompt_label.text = ""

	# Wire GameState & SettingsManager signals
	GameState.salt_changed.connect(_on_salt_changed)
	GameState.stats_changed.connect(_refresh_modal)
	GameState.flasks_changed.connect(_on_flasks_changed)
	GameState.prompt_changed.connect(_on_prompt_changed)
	GameState.banner_requested.connect(_on_banner_requested)
	GameState.boss_started.connect(_on_boss_started)
	GameState.boss_health_changed.connect(_on_boss_health_changed)
	GameState.boss_defeated.connect(_on_boss_defeated)
	GameState.sanctuary_rested.connect(_on_sanctuary_rested)
	SettingsManager.settings_changed.connect(_apply_hud_settings)

	# Wire Sanctuary Level-Up buttons
	vit_btn.pressed.connect(func(): GameState.try_level_up("vitality"))
	end_btn.pressed.connect(func(): GameState.try_level_up("endurance"))
	str_btn.pressed.connect(func(): GameState.try_level_up("strength"))
	close_btn.pressed.connect(_close_sanctuary_modal)

	# Wire Pause Menu & Settings buttons
	resume_btn.pressed.connect(_close_pause_menu)
	pause_settings_btn.pressed.connect(_open_pause_settings)
	title_btn.pressed.connect(_return_to_title)
	pause_quit_btn.pressed.connect(func(): get_tree().quit())
	if OS.has_feature("web"):
		pause_quit_btn.visible = false
	settings_menu.closed.connect(_on_pause_settings_closed)

	_on_salt_changed(GameState.salt)
	_on_flasks_changed(GameState.current_flasks, GameState.max_flasks)
	_apply_hud_settings()

	# Defer player & sanctuary signal wiring until scene tree is ready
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


func _process(delta: float) -> void:
	if fps_label.visible:
		fps_label.text = "%d FPS" % Engine.get_frames_per_second()

	if _banner_timer > 0.0 and not get_tree().paused:
		_banner_timer -= delta
		if _banner_timer <= 0.0:
			banner_panel.visible = false

	if Input.is_action_just_pressed("ui_cancel"):
		if settings_menu.visible:
			if settings_menu.is_listening_for_key():
				return
			settings_menu.visible = false
			_on_pause_settings_closed()
		elif sanctuary_modal.visible:
			_close_sanctuary_modal()
		elif pause_modal.visible:
			_close_pause_menu()
		else:
			_open_pause_menu()


func _apply_hud_settings() -> void:
	controls_hint.visible = SettingsManager.show_controls_hint
	fps_label.visible = SettingsManager.show_fps_counter
	controls_hint.text = "%s/%s Move | %s Jump | %s Roll | %s Light | %s Heavy | %s Block/Parry | %s Heal | %s Interact | Esc Pause" % [
		SettingsManager.get_primary_binding_label("move_left"),
		SettingsManager.get_primary_binding_label("move_right"),
		SettingsManager.get_primary_binding_label("jump"),
		SettingsManager.get_primary_binding_label("dodge"),
		SettingsManager.get_primary_binding_label("attack_light"),
		SettingsManager.get_primary_binding_label("attack_heavy"),
		SettingsManager.get_primary_binding_label("block"),
		SettingsManager.get_primary_binding_label("heal"),
		SettingsManager.get_primary_binding_label("interact"),
	]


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


func _open_pause_settings() -> void:
	SoundManager.play("ui_click", -5.0)
	pause_modal.visible = false
	settings_menu.sync_from_manager()
	settings_menu.visible = true


func _on_pause_settings_closed() -> void:
	pause_modal.visible = true
	pause_settings_btn.grab_focus()


func _return_to_title() -> void:
	get_tree().paused = false
	GameState.reset_run()
	get_tree().change_scene_to_file(INTRO_SCENE_PATH)


func _on_player_hp_changed(current: float, maximum: float) -> void:
	hp_bar.max_value = maximum
	hp_bar.value = current


func _on_player_stamina_changed(current: float, maximum: float) -> void:
	stamina_bar.max_value = maximum
	stamina_bar.value = current


func _on_flasks_changed(current: int, maximum: int) -> void:
	flask_label.text = "FLASKS [R/Q]: %d / %d" % [current, maximum]


func _on_salt_changed(new_salt: int) -> void:
	salt_label.text = "SOUL-ASH: %d" % new_salt
	level_label.text = "%s  •  LEVEL %d" % [GameState.get_character_name().to_upper(), GameState.level]
	_refresh_modal()


func _on_prompt_changed(text: String) -> void:
	prompt_label.text = text


func _on_parry_succeeded() -> void:
	_on_banner_requested("PARRIED!", "Enemy staggered — strike now for Riposte damage!", Color(1.0, 0.90, 0.42))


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
	player.is_in_menu = true
	sanctuary_modal.visible = true
	_refresh_modal()


func _close_sanctuary_modal() -> void:
	sanctuary_modal.visible = false
	if _active_player != null:
		_active_player.is_in_menu = false


func _refresh_modal() -> void:
	if not is_node_ready():
		return
	var cost := GameState.get_level_up_cost()
	var can_afford := GameState.salt >= cost
	modal_info.text = "Carried Soul-Ash: %d   |   Next Level Cost: %d Ash" % [GameState.salt, cost]
	vit_btn.text = "Vitality (Lv %d) — +20 Max HP" % GameState.vitality
	end_btn.text = "Endurance (Lv %d) — +15 Max Stamina" % GameState.endurance
	str_btn.text = "Strength (Lv %d) — +15%% Attack Damage" % GameState.strength
	vit_btn.disabled = not can_afford
	end_btn.disabled = not can_afford
	str_btn.disabled = not can_afford
