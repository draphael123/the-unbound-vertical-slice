class_name IntroScreen
extends Control
## Gothic Title Screen -> Continue / Save Slots / Character Creator -> Personalized Lore Intro.

const MAIN_SCENE_PATH := "res://scenes/main.tscn"

@onready var emblem: TextureRect = $TitleContainer/Emblem
@onready var title_container: VBoxContainer = $TitleContainer
@onready var continue_btn: Button = $TitleContainer/ButtonList/ContinueButton
@onready var start_btn: Button = $TitleContainer/ButtonList/StartButton
@onready var saves_btn: Button = $TitleContainer/ButtonList/SaveSlotsButton
@onready var quick_play_btn: Button = $TitleContainer/ButtonList/QuickPlayButton
@onready var settings_btn: Button = $TitleContainer/ButtonList/SettingsButton
@onready var quit_btn: Button = $TitleContainer/ButtonList/QuitButton

@onready var character_creator: CharacterCreator = $CharacterCreator
@onready var save_slots_menu: SaveSlotsMenu = $SaveSlotsMenu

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
var _pending_new_slot: int = 1
var _time: float = 0.0
var _auto_advance_timer: float = 0.0


func _ready() -> void:
	get_tree().paused = false
	SaveManager.in_active_game = false
	character_creator.visible = false
	save_slots_menu.visible = false
	lore_container.visible = false
	settings_menu.visible = false
	fade_overlay.color = Color(0.02, 0.02, 0.03, 1.0)

	continue_btn.pressed.connect(_on_continue_pressed)
	start_btn.pressed.connect(_on_start_pressed)
	saves_btn.pressed.connect(_on_save_slots_pressed)
	quick_play_btn.pressed.connect(_on_quick_play_pressed)
	settings_btn.pressed.connect(_on_settings_pressed)
	quit_btn.pressed.connect(func(): get_tree().quit())
	if OS.has_feature("web"):
		quit_btn.visible = false

	character_creator.embark_requested.connect(_on_creator_embark)
	character_creator.back_requested.connect(_on_subpanel_back)
	save_slots_menu.load_slot_requested.connect(_on_load_slot)
	save_slots_menu.new_slot_requested.connect(_on_new_hero_in_slot)
	save_slots_menu.closed.connect(_on_subpanel_back)
	settings_menu.closed.connect(_on_subpanel_back)

	_refresh_continue_button()

	# Fade in smoothly from darkness
	var tw := create_tween()
	tw.tween_property(fade_overlay, "color:a", 0.0, 0.85)
	if continue_btn.visible:
		continue_btn.grab_focus()
	else:
		start_btn.grab_focus()


func _refresh_continue_button() -> void:
	var recent := SaveManager.get_most_recent_slot()
	if recent > 0:
		var info := SaveManager.get_slot_summary(recent)
		continue_btn.text = "Continue  (%s • Lv.%d)" % [info["name"], int(info["level"])]
		continue_btn.visible = true
	else:
		continue_btn.visible = false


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
			_on_subpanel_back()
			get_viewport().set_input_as_handled()
		return

	if save_slots_menu.visible:
		if event.is_action_pressed("ui_cancel"):
			save_slots_menu.visible = false
			_on_subpanel_back()
			get_viewport().set_input_as_handled()
		return

	if character_creator.visible:
		if event.is_action_pressed("ui_cancel"):
			character_creator.visible = false
			_on_subpanel_back()
			get_viewport().set_input_as_handled()
		return

	if not _in_lore_intro or _is_transitioning:
		return

	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_transition_to_main()
		return

	var advance := (
		event.is_action_pressed("ui_accept")
		or event.is_action_pressed("jump")
		or (event is InputEventMouseButton and (event as InputEventMouseButton).pressed)
	)
	if advance:
		get_viewport().set_input_as_handled()
		_advance_lore_slide()


func _on_continue_pressed() -> void:
	if _is_transitioning:
		return
	var recent := SaveManager.get_most_recent_slot()
	if recent > 0:
		SoundManager.play("save_chime", -3.0, 1.0, 0.0)
		_on_load_slot(recent)


func _on_start_pressed() -> void:
	if _is_transitioning:
		return
	_pending_new_slot = SaveManager.get_first_empty_slot()
	SoundManager.play("ui_click", -4.0)
	title_container.visible = false
	character_creator.open_creator()


func _on_save_slots_pressed() -> void:
	if _is_transitioning:
		return
	SoundManager.play("ui_click", -4.0)
	title_container.visible = false
	save_slots_menu.open_menu()


func _on_new_hero_in_slot(slot_id: int) -> void:
	_pending_new_slot = slot_id
	title_container.visible = false
	character_creator.open_creator()


func _on_load_slot(slot_id: int) -> void:
	if _is_transitioning:
		return
	if SaveManager.load_slot(slot_id):
		_transition_to_main()


func _on_quick_play_pressed() -> void:
	if _is_transitioning:
		return
	SaveManager.start_new_in_slot(SaveManager.get_first_empty_slot())
	_transition_to_main()


func _on_subpanel_back() -> void:
	_refresh_continue_button()
	title_container.visible = true
	title_container.modulate.a = 1.0
	if continue_btn.visible:
		continue_btn.grab_focus()
	else:
		start_btn.grab_focus()


func _on_creator_embark() -> void:
	if _is_transitioning:
		return
	SaveManager.start_new_in_slot(_pending_new_slot)
	if SettingsManager.skip_intro_slides:
		_transition_to_main()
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
		_transition_to_main()
	else:
		_show_current_slide()


func _transition_to_main() -> void:
	SoundManager.play("sanctuary_rest", -4.0, 0.9, 0.0)
	_is_transitioning = true
	_in_lore_intro = false
	var tw := create_tween()
	tw.tween_property(fade_overlay, "color:a", 1.0, 0.55)
	await tw.finished
	get_tree().change_scene_to_file(MAIN_SCENE_PATH)


func _on_settings_pressed() -> void:
	SoundManager.play("ui_click", -4.5)
	title_container.visible = false
	settings_menu.sync_from_manager()
	settings_menu.visible = true
