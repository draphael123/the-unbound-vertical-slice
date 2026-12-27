class_name IntroScreen
extends Control
## Gothic Title Screen -> Salt-style Character Creator -> Atmospheric Lore Intro sequence.
## Launches first (run/main_scene).

const MAIN_SCENE_PATH := "res://scenes/main.tscn"

@onready var emblem: TextureRect = $TitleContainer/Emblem
@onready var title_container: VBoxContainer = $TitleContainer
@onready var start_btn: Button = $TitleContainer/ButtonList/StartButton
@onready var quick_play_btn: Button = $TitleContainer/ButtonList/QuickPlayButton
@onready var settings_btn: Button = $TitleContainer/ButtonList/SettingsButton
@onready var quit_btn: Button = $TitleContainer/ButtonList/QuitButton

@onready var character_creator: CharacterCreator = $CharacterCreator

@onready var lore_container: VBoxContainer = $LoreContainer
@onready var lore_heading: Label = $LoreContainer/LoreHeading
@onready var lore_body: Label = $LoreContainer/LoreBody
@onready var lore_hint: Label = $LoreContainer/LoreHint

@onready var settings_menu: SettingsMenu = $SettingsMenu
@onready var fade_overlay: ColorRect = $FadeOverlay

var _lore_slides: Array[Dictionary] = []
var _in_lore_intro: bool = false
var _slide_index: int = 0
var _is_transitioning: bool = false
var _time: float = 0.0
var _auto_advance_timer: float = 0.0


func _ready() -> void:
	get_tree().paused = false
	character_creator.visible = false
	lore_container.visible = false
	settings_menu.visible = false
	fade_overlay.color = Color(0.02, 0.02, 0.03, 1.0)

	start_btn.pressed.connect(_on_start_pressed)
	quick_play_btn.pressed.connect(_launch_game)
	settings_btn.pressed.connect(_on_settings_pressed)
	quit_btn.pressed.connect(func(): get_tree().quit())
	if OS.has_feature("web"):
		quit_btn.visible = false

	character_creator.embark_requested.connect(_on_creator_embark)
	character_creator.back_requested.connect(_on_creator_back)
	settings_menu.closed.connect(_on_settings_closed)

	# Fade in smoothly from darkness
	var tw := create_tween()
	tw.tween_property(fade_overlay, "color:a", 0.0, 0.85)
	start_btn.grab_focus()


func _process(delta: float) -> void:
	_time += delta
	if title_container.visible and emblem != null:
		emblem.modulate = Color(1.0, 0.96 + sin(_time * 2.2) * 0.04, 0.90 + sin(_time * 2.2) * 0.08, 1.0)

	if _in_lore_intro and not _is_transitioning:
		_auto_advance_timer -= delta
		if _auto_advance_timer <= 0.0:
			_advance_lore_slide()


func _unhandled_input(event: InputEvent) -> void:
	if settings_menu.visible:
		if event.is_action_pressed("ui_cancel"):
			if settings_menu.is_listening_for_key():
				return
			settings_menu.visible = false
			_on_settings_closed()
			get_viewport().set_input_as_handled()
		return

	if character_creator.visible:
		if event.is_action_pressed("ui_cancel"):
			character_creator.visible = false
			_on_creator_back()
			get_viewport().set_input_as_handled()
		return

	if not _in_lore_intro or _is_transitioning:
		return

	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_launch_game()
		return

	var advance := (
		event.is_action_pressed("ui_accept")
		or event.is_action_pressed("jump")
		or (event is InputEventMouseButton and (event as InputEventMouseButton).pressed)
	)
	if advance:
		get_viewport().set_input_as_handled()
		_advance_lore_slide()


func _on_start_pressed() -> void:
	if _is_transitioning:
		return
	SoundManager.play("ui_click", -4.0)
	title_container.visible = false
	character_creator.open_creator()


func _on_creator_back() -> void:
	title_container.visible = true
	title_container.modulate.a = 1.0
	start_btn.grab_focus()


func _on_creator_embark() -> void:
	if _is_transitioning:
		return
	if SettingsManager.skip_intro_slides:
		_launch_game()
		return
	_is_transitioning = true
	_in_lore_intro = true
	_slide_index = 0
	_build_personalized_lore()

	lore_container.visible = true
	lore_container.modulate.a = 0.0
	_show_current_slide()


func _build_personalized_lore() -> void:
	var hero_name := GameState.get_character_name()
	var origin_idx := clampi(int(GameState.character_profile.get("origin_idx", 0)), 0, GameState.ORIGINS.size() - 1)
	var origin_name := String(GameState.ORIGINS[origin_idx]["name"])

	_lore_slides = [
		{
			"heading": "I.  THE END OF THE WAR",
			"body": "%s of the %s — a decade of brutal war left the kingdom bled dry,\nits walls cracked and its last living garrison clinging to breath." % [hero_name, origin_name]
		},
		{
			"heading": "II.  THE NECROMANCER'S MARCH",
			"body": "Into the ruins stepped an opportunistic necromancer, raising the fresh war dead\nto forge an unstoppable army of conquest."
		},
		{
			"heading": "III.  THE UNBOUND",
			"body": "He dragged you back from the grave—yet your will refused to kneel.\nKindle the Watch-Holdout, unbar the iron gate, and fell the risen Siege-Warden."
		},
	]


func _show_current_slide() -> void:
	var slide := _lore_slides[_slide_index]
	lore_heading.text = slide["heading"]
	lore_body.text = slide["body"]
	lore_hint.text = "[Space / Click] Continue (%d/%d)   |   [Esc] Skip Intro" % [_slide_index + 1, _lore_slides.size()]
	_auto_advance_timer = 5.5

	var tw := create_tween()
	tw.tween_property(lore_container, "modulate:a", 1.0, 0.65)
	await tw.finished
	_is_transitioning = false


func _advance_lore_slide() -> void:
	if _is_transitioning:
		return
	SoundManager.play("ui_click", -6.0, 0.9)
	_is_transitioning = true

	var tw := create_tween()
	tw.tween_property(lore_container, "modulate:a", 0.0, 0.40)
	await tw.finished

	_slide_index += 1
	if _slide_index >= _lore_slides.size():
		_launch_game()
	else:
		_show_current_slide()


func _launch_game() -> void:
	SoundManager.play("sanctuary_rest", -4.0, 0.9, 0.0)
	_is_transitioning = true
	_in_lore_intro = false
	GameState.reset_run()
	var tw := create_tween()
	tw.tween_property(fade_overlay, "color:a", 1.0, 0.55)
	await tw.finished
	get_tree().change_scene_to_file(MAIN_SCENE_PATH)


func _on_settings_pressed() -> void:
	SoundManager.play("ui_click", -4.5)
	title_container.visible = false
	settings_menu.sync_from_manager()
	settings_menu.visible = true


func _on_settings_closed() -> void:
	title_container.visible = true
	settings_btn.grab_focus()
