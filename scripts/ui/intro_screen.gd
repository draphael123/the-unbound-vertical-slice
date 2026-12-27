class_name IntroScreen
extends Control
## Gothic Title Screen -> Continue / Save Slots / Character Creator -> 4-Chapter Cinematic Prologue.

const MAIN_SCENE_PATH := "res://scenes/main.tscn"

@onready var backdrop: IntroBackdrop = $Backdrop
@onready var emblem: TextureRect = $TitleContainer/Emblem
@onready var title_container: VBoxContainer = $TitleContainer
@onready var continue_btn: Button = $TitleContainer/ButtonList/ContinueButton
@onready var start_btn: Button = $TitleContainer/ButtonList/StartButton
@onready var saves_btn: Button = $TitleContainer/ButtonList/SaveSlotsButton
@onready var quick_play_btn: Button = $TitleContainer/ButtonList/QuickPlayButton
@onready var watch_intro_btn: Button = $TitleContainer/ButtonList/WatchIntroButton
@onready var settings_btn: Button = $TitleContainer/ButtonList/SettingsButton
@onready var quit_btn: Button = $TitleContainer/ButtonList/QuitButton

@onready var character_creator: CharacterCreator = $CharacterCreator
@onready var save_slots_menu: SaveSlotsMenu = $SaveSlotsMenu

@onready var lore_container: VBoxContainer = $LoreContainer
@onready var lore_chapter: Label = $LoreContainer/LoreChapter
@onready var lore_heading: Label = $LoreContainer/LoreHeading
@onready var lore_body: Label = $LoreContainer/LoreBody
@onready var lore_hint: Label = $LoreContainer/LoreHint

@onready var settings_menu: SettingsMenu = $SettingsMenu
@onready var fade_overlay: ColorRect = $FadeOverlay

var _lore_slides: Array[Dictionary] = []
var _in_lore_intro: bool = false
var _prologue_return_to_title: bool = false
var _slide_index: int = 0
var _is_transitioning: bool = false
var _pending_new_slot: int = 1
var _time: float = 0.0
var _auto_advance_timer: float = 0.0


func _ready() -> void:
	get_tree().paused = false
	SaveManager.in_active_game = false
	SoundManager.set_intro_music(true)

	character_creator.visible = false
	save_slots_menu.visible = false
	lore_container.visible = false
	settings_menu.visible = false
	fade_overlay.color = Color(0.02, 0.02, 0.03, 1.0)
	backdrop.set_cinematic_mood(Color(1.0, 0.52, 0.22, 0.85), Color(0.84, 0.86, 0.96, 0.26), false)

	continue_btn.pressed.connect(_on_continue_pressed)
	start_btn.pressed.connect(_on_start_pressed)
	saves_btn.pressed.connect(_on_save_slots_pressed)
	quick_play_btn.pressed.connect(_on_quick_play_pressed)
	watch_intro_btn.pressed.connect(_on_watch_intro_pressed)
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

	var tw := create_tween()
	tw.tween_property(fade_overlay, "color:a", 0.0, 0.95)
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

	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("dodge"):
		get_viewport().set_input_as_handled()
		_finish_lore_intro()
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


func _on_watch_intro_pressed() -> void:
	if _is_transitioning:
		return
	SoundManager.play("ui_click", -4.0)
	title_container.visible = false
	_start_lore_sequence(true)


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
	backdrop.set_cinematic_mood(Color(1.0, 0.52, 0.22, 0.85), Color(0.84, 0.86, 0.96, 0.26), false)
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
	_start_lore_sequence(false)


func _start_lore_sequence(return_to_title: bool) -> void:
	_prologue_return_to_title = return_to_title
	_is_transitioning = true
	_in_lore_intro = true
	_slide_index = 0
	_build_personalized_lore()

	lore_container.visible = true
	lore_container.modulate.a = 0.0
	_show_current_slide()


func _build_personalized_lore() -> void:
	var hero_name := GameState.get_character_name()
	var cls := GameState.get_class_data()
	var weapon_name := String(GameState.get_weapon_data(String(cls["weapon"]))["name"])
	var origin_idx := clampi(int(GameState.character_profile.get("origin_idx", 0)), 0, GameState.ORIGINS.size() - 1)
	var origin_name := String(GameState.ORIGINS[origin_idx]["name"])

	_lore_slides = [
		{
			"chapter": "PROLOGUE  •  CHAPTER I OF IV",
			"heading": "THE DECADE OF ASH",
			"body": "Ten brutal winters of war bled the kingdom to its final breath.\nIts walls stood cracked, its treasuries empty, and its fields choked with fresh graves.",
			"ember": Color(1.0, 0.48, 0.18, 0.90),
			"moon": Color(0.95, 0.62, 0.52, 0.30),
		},
		{
			"chapter": "PROLOGUE  •  CHAPTER II OF IV",
			"heading": "THE NECROMANCER'S MARCH",
			"body": "Into the ruin stepped an opportunistic necromancer.\nWhere the living had no strength left to bury their dead, he raised them into an army of raw conquest.",
			"ember": Color(0.68, 0.36, 1.0, 0.92),
			"moon": Color(0.68, 0.54, 0.96, 0.34),
		},
		{
			"chapter": "PROLOGUE  •  CHAPTER III OF IV",
			"heading": "THE BROKEN CHAIN",
			"body": "%s — %s of the %s.\nHe dragged your bones back from the siege trench to kneel, yet your will shattered his binding.",
			"ember": Color(1.0, 0.78, 0.34, 0.94),
			"moon": Color(0.92, 0.86, 0.70, 0.30),
			"format": [hero_name, String(cls["name"]), origin_name],
		},
		{
			"chapter": "PROLOGUE  •  CHAPTER IV OF IV",
			"heading": "THE UNBOUND",
			"body": "Grip your %s, kindle the Watch-Holdout hearth,\nunbar the iron portcullis, and fell the risen Siege-Warden holding the gate.",
			"ember": Color(1.0, 0.84, 0.42, 0.95),
			"moon": Color(0.84, 0.90, 1.0, 0.28),
			"format": [weapon_name],
		},
	]


func _show_current_slide() -> void:
	var slide := _lore_slides[_slide_index]
	lore_chapter.text = String(slide["chapter"])
	lore_heading.text = String(slide["heading"])
	var body_txt := String(slide["body"])
	if slide.has("format"):
		body_txt = body_txt % slide["format"]
	lore_body.text = body_txt
	lore_hint.text = "[Space / Click / A] Continue (%d/%d)   |   [Esc / B] %s" % [
		_slide_index + 1,
		_lore_slides.size(),
		"Return to Title" if _prologue_return_to_title else "Skip Intro",
	]
	backdrop.set_cinematic_mood(slide["ember"], slide["moon"], true)
	_auto_advance_timer = 6.2

	var tw := create_tween()
	tw.tween_property(lore_container, "modulate:a", 1.0, 0.72)
	await tw.finished
	_is_transitioning = false


func _advance_lore_slide() -> void:
	if _is_transitioning:
		return
	SoundManager.play("ui_click", -6.0, 0.9)
	_is_transitioning = true

	var tw := create_tween()
	tw.tween_property(lore_container, "modulate:a", 0.0, 0.42)
	await tw.finished

	_slide_index += 1
	if _slide_index >= _lore_slides.size():
		_finish_lore_intro()
	else:
		_show_current_slide()


func _finish_lore_intro() -> void:
	_in_lore_intro = false
	lore_container.visible = false
	if _prologue_return_to_title:
		_is_transitioning = false
		_on_subpanel_back()
	else:
		_transition_to_main()


func _transition_to_main() -> void:
	SoundManager.play("sanctuary_rest", -4.0, 0.9, 0.0)
	SoundManager.set_intro_music(false)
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
