class_name SettingsMenu
extends PanelContainer
## Reusable 4-tab dark-gothic Settings panel (Display, Audio, Gameplay, Controls).
## Manages 34 live settings across Display, Audio, Combat/Gamepad, and Custom Keybinds.

signal closed()

# --- Display Tab ---
@onready var display_option: OptionButton = $VBox/Tabs/Display/Scroll/List/DisplayRow/DisplayOption
@onready var resolution_option: OptionButton = $VBox/Tabs/Display/Scroll/List/ResolutionRow/ResolutionOption
@onready var vsync_check: CheckButton = $VBox/Tabs/Display/Scroll/List/VSyncRow/VSyncCheck
@onready var fps_option: OptionButton = $VBox/Tabs/Display/Scroll/List/FpsRow/FpsOption
@onready var msaa_option: OptionButton = $VBox/Tabs/Display/Scroll/List/MsaaRow/MsaaOption
@onready var shadow_option: OptionButton = $VBox/Tabs/Display/Scroll/List/ShadowRow/ShadowOption
@onready var vfx_option: OptionButton = $VBox/Tabs/Display/Scroll/List/VfxRow/VfxOption
@onready var glow_check: CheckButton = $VBox/Tabs/Display/Scroll/List/GlowRow/GlowCheck
@onready var fog_check: CheckButton = $VBox/Tabs/Display/Scroll/List/FogRow/FogCheck
@onready var brightness_slider: HSlider = $VBox/Tabs/Display/Scroll/List/BrightnessRow/BrightnessSlider
@onready var brightness_value: Label = $VBox/Tabs/Display/Scroll/List/BrightnessRow/BrightnessValue
@onready var contrast_slider: HSlider = $VBox/Tabs/Display/Scroll/List/ContrastRow/ContrastSlider
@onready var contrast_value: Label = $VBox/Tabs/Display/Scroll/List/ContrastRow/ContrastValue

# --- Audio Tab ---
@onready var master_slider: HSlider = $VBox/Tabs/Audio/MasterRow/MasterSlider
@onready var master_value: Label = $VBox/Tabs/Audio/MasterRow/MasterValue
@onready var music_slider: HSlider = $VBox/Tabs/Audio/MusicRow/MusicSlider
@onready var music_value: Label = $VBox/Tabs/Audio/MusicRow/MusicValue
@onready var sfx_slider: HSlider = $VBox/Tabs/Audio/SfxRow/SfxSlider
@onready var sfx_value: Label = $VBox/Tabs/Audio/SfxRow/SfxValue
@onready var ui_slider: HSlider = $VBox/Tabs/Audio/UiRow/UiSlider
@onready var ui_value: Label = $VBox/Tabs/Audio/UiRow/UiValue
@onready var footstep_slider: HSlider = $VBox/Tabs/Audio/FootstepRow/FootstepSlider
@onready var footstep_value: Label = $VBox/Tabs/Audio/FootstepRow/FootstepValue
@onready var mute_unfocused_check: CheckButton = $VBox/Tabs/Audio/MuteUnfocusedRow/MuteCheck
@onready var test_audio_btn: Button = $VBox/Tabs/Audio/TestAudioButton

# --- Gameplay & Gamepad Tab ---
@onready var difficulty_option: OptionButton = $VBox/Tabs/Gameplay/Scroll/List/DifficultyRow/DifficultyOption
@onready var parry_option: OptionButton = $VBox/Tabs/Gameplay/Scroll/List/ParryRow/ParryOption
@onready var shake_slider: HSlider = $VBox/Tabs/Gameplay/Scroll/List/ShakeRow/ShakeSlider
@onready var shake_value: Label = $VBox/Tabs/Gameplay/Scroll/List/ShakeRow/ShakeValue
@onready var hitstop_check: CheckButton = $VBox/Tabs/Gameplay/Scroll/List/HitstopRow/HitstopCheck
@onready var hitstop_scale_slider: HSlider = $VBox/Tabs/Gameplay/Scroll/List/HitstopScaleRow/HitstopScaleSlider
@onready var hitstop_scale_value: Label = $VBox/Tabs/Gameplay/Scroll/List/HitstopScaleRow/HitstopScaleValue
@onready var dmg_num_check: CheckButton = $VBox/Tabs/Gameplay/Scroll/List/DmgNumRow/DmgNumCheck
@onready var fov_slider: HSlider = $VBox/Tabs/Gameplay/Scroll/List/FovRow/FovSlider
@onready var fov_value: Label = $VBox/Tabs/Gameplay/Scroll/List/FovRow/FovValue
@onready var lookahead_slider: HSlider = $VBox/Tabs/Gameplay/Scroll/List/LookaheadRow/LookaheadSlider
@onready var lookahead_value: Label = $VBox/Tabs/Gameplay/Scroll/List/LookaheadRow/LookaheadValue
@onready var hint_check: CheckButton = $VBox/Tabs/Gameplay/Scroll/List/HintRow/HintCheck
@onready var fps_counter_check: CheckButton = $VBox/Tabs/Gameplay/Scroll/List/FpsCounterRow/FpsCounterCheck
@onready var skip_intro_check: CheckButton = $VBox/Tabs/Gameplay/Scroll/List/SkipIntroRow/SkipIntroCheck
@onready var prompt_style_option: OptionButton = $VBox/Tabs/Gameplay/Scroll/List/PromptStyleRow/PromptStyleOption
@onready var rumble_check: CheckButton = $VBox/Tabs/Gameplay/Scroll/List/RumbleRow/RumbleCheck
@onready var rumble_str_slider: HSlider = $VBox/Tabs/Gameplay/Scroll/List/RumbleStrRow/RumbleStrSlider
@onready var rumble_str_value: Label = $VBox/Tabs/Gameplay/Scroll/List/RumbleStrRow/RumbleStrValue
@onready var auto_face_check: CheckButton = $VBox/Tabs/Gameplay/Scroll/List/AutoFaceRow/AutoFaceCheck
@onready var idle_var_check: CheckButton = $VBox/Tabs/Gameplay/Scroll/List/IdleVarRow/IdleVarCheck
@onready var equip_hud_check: CheckButton = $VBox/Tabs/Gameplay/Scroll/List/EquipHudRow/EquipHudCheck

# --- Controls Tab ---
@onready var rebind_status: Label = $VBox/Tabs/Controls/RebindStatus
@onready var keybind_list: VBoxContainer = $VBox/Tabs/Controls/Scroll/KeybindList
@onready var reset_controls_btn: Button = $VBox/Tabs/Controls/ResetControlsButton

# --- Footer ---
@onready var reset_btn: Button = $VBox/ButtonRow/ResetButton
@onready var back_btn: Button = $VBox/ButtonRow/BackButton

var _syncing: bool = false
var _listening_action: String = ""
var _keybind_buttons: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_populate_dropdowns()
	_build_keybind_rows()
	_wire_signals()
	sync_from_manager()


func is_listening_for_key() -> bool:
	return _listening_action != ""


func _input(event: InputEvent) -> void:
	if not visible or _listening_action == "":
		return

	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		var ke := event as InputEventKey
		get_viewport().set_input_as_handled()
		if ke.keycode == KEY_ESCAPE or ke.physical_keycode == KEY_ESCAPE:
			_cancel_rebind()
			return
		var new_key := InputEventKey.new()
		new_key.physical_keycode = ke.physical_keycode if ke.physical_keycode != 0 else ke.keycode
		SettingsManager.rebind_action(_listening_action, new_key)
		SoundManager.play("level_up", -6.0, 1.25, 0.0)
		_cancel_rebind()
		_refresh_keybind_labels()
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		var mb := event as InputEventMouseButton
		get_viewport().set_input_as_handled()
		var new_mb := InputEventMouseButton.new()
		new_mb.button_index = mb.button_index
		SettingsManager.rebind_action(_listening_action, new_mb)
		SoundManager.play("level_up", -6.0, 1.25, 0.0)
		_cancel_rebind()
		_refresh_keybind_labels()


func _populate_dropdowns() -> void:
	display_option.clear()
	display_option.add_item("Windowed", 0)
	display_option.add_item("Borderless Fullscreen", 1)
	display_option.add_item("Exclusive Fullscreen", 2)

	resolution_option.clear()
	for i in range(SettingsManager.RESOLUTIONS.size()):
		var r := SettingsManager.RESOLUTIONS[i]
		resolution_option.add_item("%d × %d" % [r.x, r.y], i)

	fps_option.clear()
	for i in range(SettingsManager.FPS_LIMITS.size()):
		var cap := SettingsManager.FPS_LIMITS[i]
		fps_option.add_item("Unlimited" if cap == 0 else "%d FPS" % cap, i)

	msaa_option.clear()
	msaa_option.add_item("Off", 0)
	msaa_option.add_item("2× MSAA", 1)
	msaa_option.add_item("4× MSAA", 2)

	shadow_option.clear()
	shadow_option.add_item("Off", 0)
	shadow_option.add_item("Low (2048)", 1)
	shadow_option.add_item("High (4096)", 2)

	vfx_option.clear()
	vfx_option.add_item("Low (Fastest Web)", 0)
	vfx_option.add_item("Medium", 1)
	vfx_option.add_item("High", 2)

	difficulty_option.clear()
	difficulty_option.add_item("Story (0.65× Enemy Damage)", 0)
	difficulty_option.add_item("Standard (1.0× Soulslike)", 1)
	difficulty_option.add_item("Brutal (1.35× Enemy Damage)", 2)

	parry_option.clear()
	parry_option.add_item("Tight (0.16s)", 0)
	parry_option.add_item("Standard (0.20s)", 1)
	parry_option.add_item("Forgiving (0.28s)", 2)

	prompt_style_option.clear()
	prompt_style_option.add_item("Auto-Detect Device", 0)
	prompt_style_option.add_item("Keyboard & Mouse", 1)
	prompt_style_option.add_item("Xbox Controller", 2)
	prompt_style_option.add_item("PlayStation Controller", 3)


func _build_keybind_rows() -> void:
	for child in keybind_list.get_children():
		child.queue_free()
	_keybind_buttons.clear()

	for entry in SettingsManager.REMAPPABLE_ACTIONS:
		var act := String(entry["action"])
		var label_text := String(entry["label"])

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)

		var lbl := Label.new()
		lbl.text = label_text
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(lbl)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(165, 28)
		btn.pressed.connect(func(): _start_rebind(act))
		row.add_child(btn)

		keybind_list.add_child(row)
		_keybind_buttons[act] = btn


func _wire_signals() -> void:
	# Display
	display_option.item_selected.connect(func(idx: int):
		if _syncing: return
		SoundManager.play("ui_click", -5.0)
		SettingsManager.display_mode = idx
		resolution_option.disabled = (idx != 0)
		_commit()
	)
	resolution_option.item_selected.connect(func(idx: int):
		if _syncing: return
		SoundManager.play("ui_click", -5.0)
		SettingsManager.resolution_idx = idx
		_commit()
	)
	vsync_check.toggled.connect(func(on: bool):
		if _syncing: return
		SoundManager.play("ui_click", -5.0)
		SettingsManager.vsync_enabled = on
		_commit()
	)
	fps_option.item_selected.connect(func(idx: int):
		if _syncing: return
		SoundManager.play("ui_click", -5.0)
		SettingsManager.fps_limit_idx = idx
		_commit()
	)
	msaa_option.item_selected.connect(func(idx: int):
		if _syncing: return
		SoundManager.play("ui_click", -5.0)
		SettingsManager.msaa_level = idx
		_commit()
	)
	shadow_option.item_selected.connect(func(idx: int):
		if _syncing: return
		SoundManager.play("ui_click", -5.0)
		SettingsManager.shadow_quality = idx
		_commit()
	)
	vfx_option.item_selected.connect(func(idx: int):
		if _syncing: return
		SoundManager.play("ui_click", -5.0)
		SettingsManager.vfx_quality = idx
		_commit()
	)
	glow_check.toggled.connect(func(on: bool):
		if _syncing: return
		SoundManager.play("ui_click", -5.0)
		SettingsManager.glow_enabled = on
		_commit()
	)
	fog_check.toggled.connect(func(on: bool):
		if _syncing: return
		SoundManager.play("ui_click", -5.0)
		SettingsManager.fog_enabled = on
		_commit()
	)
	brightness_slider.value_changed.connect(func(val: float):
		_update_value_labels()
		if _syncing: return
		SettingsManager.brightness = val / 100.0
		_commit()
	)
	contrast_slider.value_changed.connect(func(val: float):
		_update_value_labels()
		if _syncing: return
		SettingsManager.contrast = val / 100.0
		_commit()
	)

	# Audio
	master_slider.value_changed.connect(func(val: float):
		_update_value_labels()
		if _syncing: return
		SettingsManager.master_volume = val / 100.0
		_commit()
	)
	music_slider.value_changed.connect(func(val: float):
		_update_value_labels()
		if _syncing: return
		SettingsManager.music_volume = val / 100.0
		_commit()
	)
	sfx_slider.value_changed.connect(func(val: float):
		_update_value_labels()
		if _syncing: return
		SettingsManager.sfx_volume = val / 100.0
		_commit()
	)
	ui_slider.value_changed.connect(func(val: float):
		_update_value_labels()
		if _syncing: return
		SettingsManager.ui_volume = val / 100.0
		_commit()
	)
	footstep_slider.value_changed.connect(func(val: float):
		_update_value_labels()
		if _syncing: return
		SettingsManager.footstep_volume = val / 100.0
		_commit()
	)
	mute_unfocused_check.toggled.connect(func(on: bool):
		if _syncing: return
		SoundManager.play("ui_click", -5.0)
		SettingsManager.mute_unfocused = on
		_commit()
	)
	test_audio_btn.pressed.connect(func():
		SoundManager.play("parry_clang", -2.0, 1.0, 0.0)
		SettingsManager.trigger_rumble(0.5, 0.7, 0.16)
	)

	# Gameplay & Gamepad
	difficulty_option.item_selected.connect(func(idx: int):
		if _syncing: return
		SoundManager.play("ui_click", -5.0)
		SettingsManager.difficulty_idx = idx
		_commit()
	)
	parry_option.item_selected.connect(func(idx: int):
		if _syncing: return
		SoundManager.play("ui_click", -5.0)
		SettingsManager.parry_window_idx = idx
		_commit()
	)
	shake_slider.value_changed.connect(func(val: float):
		_update_value_labels()
		if _syncing: return
		SettingsManager.screen_shake_scale = val / 100.0
		_commit()
	)
	hitstop_check.toggled.connect(func(on: bool):
		if _syncing: return
		SoundManager.play("ui_click", -5.0)
		SettingsManager.hitstop_enabled = on
		_commit()
	)
	hitstop_scale_slider.value_changed.connect(func(val: float):
		_update_value_labels()
		if _syncing: return
		SettingsManager.hitstop_scale = val / 100.0
		_commit()
	)
	dmg_num_check.toggled.connect(func(on: bool):
		if _syncing: return
		SoundManager.play("ui_click", -5.0)
		SettingsManager.show_damage_numbers = on
		_commit()
	)
	fov_slider.value_changed.connect(func(val: float):
		_update_value_labels()
		if _syncing: return
		SettingsManager.camera_fov = val
		_commit()
	)
	lookahead_slider.value_changed.connect(func(val: float):
		_update_value_labels()
		if _syncing: return
		SettingsManager.camera_lookahead_scale = val / 100.0
		_commit()
	)
	hint_check.toggled.connect(func(on: bool):
		if _syncing: return
		SoundManager.play("ui_click", -5.0)
		SettingsManager.show_controls_hint = on
		_commit()
	)
	fps_counter_check.toggled.connect(func(on: bool):
		if _syncing: return
		SoundManager.play("ui_click", -5.0)
		SettingsManager.show_fps_counter = on
		_commit()
	)
	skip_intro_check.toggled.connect(func(on: bool):
		if _syncing: return
		SoundManager.play("ui_click", -5.0)
		SettingsManager.skip_intro_slides = on
		_commit()
	)
	prompt_style_option.item_selected.connect(func(idx: int):
		if _syncing: return
		SoundManager.play("ui_click", -5.0)
		SettingsManager.prompt_style_idx = idx
		_commit()
	)
	rumble_check.toggled.connect(func(on: bool):
		if _syncing: return
		SoundManager.play("ui_click", -5.0)
		SettingsManager.rumble_enabled = on
		_commit()
		if on:
			SettingsManager.trigger_rumble(0.4, 0.5, 0.14)
	)
	rumble_str_slider.value_changed.connect(func(val: float):
		_update_value_labels()
		if _syncing: return
		SettingsManager.rumble_strength = val / 100.0
		_commit()
	)
	auto_face_check.toggled.connect(func(on: bool):
		if _syncing: return
		SoundManager.play("ui_click", -5.0)
		SettingsManager.auto_face_target = on
		_commit()
	)
	idle_var_check.toggled.connect(func(on: bool):
		if _syncing: return
		SoundManager.play("ui_click", -5.0)
		SettingsManager.idle_variants_enabled = on
		_commit()
	)
	equip_hud_check.toggled.connect(func(on: bool):
		if _syncing: return
		SoundManager.play("ui_click", -5.0)
		SettingsManager.show_equip_load_hud = on
		_commit()
	)

	# Controls & Footer
	reset_controls_btn.pressed.connect(func():
		SoundManager.play("ui_click", -4.0)
		_cancel_rebind()
		SettingsManager.reset_controls_to_defaults()
		_refresh_keybind_labels()
	)
	reset_btn.pressed.connect(func():
		SoundManager.play("ui_click", -4.0)
		_cancel_rebind()
		SettingsManager.reset_defaults()
		sync_from_manager()
	)
	back_btn.pressed.connect(func():
		_cancel_rebind()
		SoundManager.play("ui_click", -5.0, 0.92)
		visible = false
		closed.emit()
	)


func _commit() -> void:
	SettingsManager.apply_settings()
	SettingsManager.save_settings()


func sync_from_manager() -> void:
	_syncing = true
	display_option.select(clampi(SettingsManager.display_mode, 0, 2))
	resolution_option.select(clampi(SettingsManager.resolution_idx, 0, SettingsManager.RESOLUTIONS.size() - 1))
	resolution_option.disabled = (SettingsManager.display_mode != 0)
	vsync_check.button_pressed = SettingsManager.vsync_enabled
	fps_option.select(clampi(SettingsManager.fps_limit_idx, 0, SettingsManager.FPS_LIMITS.size() - 1))
	msaa_option.select(clampi(SettingsManager.msaa_level, 0, 2))
	shadow_option.select(clampi(SettingsManager.shadow_quality, 0, 2))
	vfx_option.select(clampi(SettingsManager.vfx_quality, 0, 2))
	glow_check.button_pressed = SettingsManager.glow_enabled
	fog_check.button_pressed = SettingsManager.fog_enabled
	brightness_slider.value = SettingsManager.brightness * 100.0
	contrast_slider.value = SettingsManager.contrast * 100.0

	master_slider.value = SettingsManager.master_volume * 100.0
	music_slider.value = SettingsManager.music_volume * 100.0
	sfx_slider.value = SettingsManager.sfx_volume * 100.0
	ui_slider.value = SettingsManager.ui_volume * 100.0
	footstep_slider.value = SettingsManager.footstep_volume * 100.0
	mute_unfocused_check.button_pressed = SettingsManager.mute_unfocused

	difficulty_option.select(clampi(SettingsManager.difficulty_idx, 0, 2))
	parry_option.select(clampi(SettingsManager.parry_window_idx, 0, 2))
	shake_slider.value = SettingsManager.screen_shake_scale * 100.0
	hitstop_check.button_pressed = SettingsManager.hitstop_enabled
	hitstop_scale_slider.value = SettingsManager.hitstop_scale * 100.0
	dmg_num_check.button_pressed = SettingsManager.show_damage_numbers
	fov_slider.value = SettingsManager.camera_fov
	lookahead_slider.value = SettingsManager.camera_lookahead_scale * 100.0
	hint_check.button_pressed = SettingsManager.show_controls_hint
	fps_counter_check.button_pressed = SettingsManager.show_fps_counter
	skip_intro_check.button_pressed = SettingsManager.skip_intro_slides
	prompt_style_option.select(clampi(SettingsManager.prompt_style_idx, 0, 3))
	rumble_check.button_pressed = SettingsManager.rumble_enabled
	rumble_str_slider.value = SettingsManager.rumble_strength * 100.0
	auto_face_check.button_pressed = SettingsManager.auto_face_target
	idle_var_check.button_pressed = SettingsManager.idle_variants_enabled
	equip_hud_check.button_pressed = SettingsManager.show_equip_load_hud

	_update_value_labels()
	_refresh_keybind_labels()
	_syncing = false


func _update_value_labels() -> void:
	brightness_value.text = "%d%%" % int(round(brightness_slider.value))
	contrast_value.text = "%d%%" % int(round(contrast_slider.value))
	master_value.text = "%d%%" % int(round(master_slider.value))
	music_value.text = "%d%%" % int(round(music_slider.value))
	sfx_value.text = "%d%%" % int(round(sfx_slider.value))
	ui_value.text = "%d%%" % int(round(ui_slider.value))
	footstep_value.text = "%d%%" % int(round(footstep_slider.value))
	shake_value.text = "%d%%" % int(round(shake_slider.value))
	hitstop_scale_value.text = "%d%%" % int(round(hitstop_scale_slider.value))
	fov_value.text = "%d°" % int(round(fov_slider.value))
	lookahead_value.text = "%d%%" % int(round(lookahead_slider.value))
	rumble_str_value.text = "%d%%" % int(round(rumble_str_slider.value))


func _start_rebind(action_name: String) -> void:
	SoundManager.play("ui_click", -5.0)
	_listening_action = action_name
	rebind_status.text = "Press any key or mouse button for '%s'... (Esc to cancel)" % action_name
	_refresh_keybind_labels()


func _cancel_rebind() -> void:
	_listening_action = ""
	rebind_status.text = "Click any action to rebind its keyboard or mouse input (gamepad kept intact)."
	_refresh_keybind_labels()


func _refresh_keybind_labels() -> void:
	for act in _keybind_buttons.keys():
		var btn: Button = _keybind_buttons[act]
		if _listening_action == act:
			btn.text = "[ Press Key... ]"
		else:
			btn.text = SettingsManager.get_primary_binding_label(act)
