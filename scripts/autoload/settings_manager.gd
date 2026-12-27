extends Node
## Global singleton (Autoload: SettingsManager) managing Display/Graphics, Audio,
## Gameplay/Camera/Gamepad, Dynamic Input Prompts (KB+M / Xbox / PlayStation), and Custom Keybinds.

signal settings_changed()
signal input_device_changed(using_gamepad: bool)

const CONFIG_PATH := "user://settings.cfg"

const RESOLUTIONS: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1600, 900),
	Vector2i(1920, 1080),
	Vector2i(2560, 1440),
]

const FPS_LIMITS: Array[int] = [0, 30, 60, 120, 144]
const DIFFICULTY_SCALES: Array[float] = [0.65, 1.0, 1.35]
const VFX_SCALES: Array[float] = [0.40, 0.75, 1.0]
const PARRY_WINDOWS: Array[float] = [0.16, 0.20, 0.28]

const REMAPPABLE_ACTIONS: Array[Dictionary] = [
	{"action": "move_left", "label": "Move Left"},
	{"action": "move_right", "label": "Move Right"},
	{"action": "jump", "label": "Jump"},
	{"action": "dodge", "label": "Dodge Roll"},
	{"action": "attack_light", "label": "Light Attack / Riposte"},
	{"action": "attack_heavy", "label": "Heavy Attack"},
	{"action": "block", "label": "Block / Timed Parry"},
	{"action": "toggle_two_hand", "label": "Two-Hand Stance Toggle"},
	{"action": "heal", "label": "Healing Flask"},
	{"action": "interact", "label": "Interact"},
	{"action": "inventory", "label": "Armory / Inventory"},
]

const XBOX_PROMPTS: Dictionary = {
	"move_left": "LS←",
	"move_right": "LS→",
	"jump": "A",
	"dodge": "B",
	"attack_light": "RB/X",
	"attack_heavy": "RT/Y",
	"block": "LB/LT",
	"toggle_two_hand": "L3",
	"heal": "D-Down",
	"interact": "D-Up",
	"inventory": "View",
}

const PS_PROMPTS: Dictionary = {
	"move_left": "L←",
	"move_right": "L→",
	"jump": "✕",
	"dodge": "◯",
	"attack_light": "R1/□",
	"attack_heavy": "R2/△",
	"block": "L1/L2",
	"toggle_two_hand": "L3",
	"heal": "D-Down",
	"interact": "D-Up",
	"inventory": "Touch/Share",
}

# --- Display & Graphics ---
var display_mode: int = 0
var resolution_idx: int = 0
var vsync_enabled: bool = true
var fps_limit_idx: int = 0
var msaa_level: int = 1
var shadow_quality: int = 2
var vfx_quality: int = 2
var glow_enabled: bool = true
var fog_enabled: bool = true
var brightness: float = 1.0
var contrast: float = 1.0

# --- Audio ---
var master_volume: float = 0.85
var music_volume: float = 0.75
var sfx_volume: float = 1.0
var ui_volume: float = 0.90
var footstep_volume: float = 0.85
var mute_unfocused: bool = false

# --- Gameplay, Combat & Gamepad ---
var difficulty_idx: int = 1
var parry_window_idx: int = 1
var screen_shake_scale: float = 1.0
var hitstop_enabled: bool = true
var hitstop_scale: float = 1.0        # 0.25 .. 1.5
var show_damage_numbers: bool = true
var auto_face_target: bool = true
var idle_variants_enabled: bool = true
var show_equip_load_hud: bool = true
var prompt_style_idx: int = 0         # 0 = Auto, 1 = KB+M, 2 = Xbox, 3 = PlayStation
var rumble_enabled: bool = true
var rumble_strength: float = 0.80     # 0.0 .. 1.0
var camera_fov: float = 48.0
var camera_lookahead_scale: float = 1.0
var show_controls_hint: bool = true
var show_fps_counter: bool = false
var skip_intro_slides: bool = false

var last_used_gamepad: bool = false
var _window_focused: bool = true
var _default_bindings: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_snapshot_default_bindings()
	load_settings()
	apply_settings()
	get_tree().node_added.connect(_on_tree_node_added)


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.35):
		if not last_used_gamepad:
			last_used_gamepad = true
			input_device_changed.emit(true)
			settings_changed.emit()
	elif event is InputEventKey or event is InputEventMouseButton:
		if last_used_gamepad:
			last_used_gamepad = false
			input_device_changed.emit(false)
			settings_changed.emit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_window_focused = false
		_apply_audio_settings()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_window_focused = true
		_apply_audio_settings()


func _snapshot_default_bindings() -> void:
	_default_bindings.clear()
	for entry in REMAPPABLE_ACTIONS:
		var act := String(entry["action"])
		var copies: Array[InputEvent] = []
		for ev in InputMap.action_get_events(act):
			copies.append(ev.duplicate())
		_default_bindings[act] = copies


func get_incoming_damage_scale() -> float:
	return DIFFICULTY_SCALES[clampi(difficulty_idx, 0, DIFFICULTY_SCALES.size() - 1)]


func get_vfx_scale() -> float:
	return VFX_SCALES[clampi(vfx_quality, 0, VFX_SCALES.size() - 1)]


func get_parry_window() -> float:
	var base := PARRY_WINDOWS[clampi(parry_window_idx, 0, PARRY_WINDOWS.size() - 1)]
	if GameState.has_skill("ash_reaper"):
		base += 0.05
	return base


func get_category_db_offset(is_ui: bool) -> float:
	var vol := ui_volume if is_ui else sfx_volume
	if vol <= 0.001:
		return -80.0
	return linear_to_db(vol)


func trigger_rumble(weak: float, strong: float, duration: float = 0.14) -> void:
	if not rumble_enabled or rumble_strength <= 0.01:
		return
	var pads := Input.get_connected_joypads()
	if pads.is_empty():
		return
	Input.start_joy_vibration(
		pads[0],
		clampf(weak * rumble_strength, 0.0, 1.0),
		clampf(strong * rumble_strength, 0.0, 1.0),
		duration
	)


func is_showing_gamepad_prompts() -> bool:
	match prompt_style_idx:
		1:
			return false
		2, 3:
			return true
		_:
			return last_used_gamepad


func get_prompt_label(action_name: String) -> String:
	if is_showing_gamepad_prompts():
		if prompt_style_idx == 3:
			return String(PS_PROMPTS.get(action_name, get_primary_binding_label(action_name)))
		return String(XBOX_PROMPTS.get(action_name, get_primary_binding_label(action_name)))
	return get_primary_binding_label(action_name)


func get_primary_binding_label(action_name: String) -> String:
	for ev in InputMap.action_get_events(action_name):
		if ev is InputEventKey:
			var key_ev := ev as InputEventKey
			var code := key_ev.physical_keycode if key_ev.physical_keycode != 0 else key_ev.keycode
			return OS.get_keycode_string(code)
		if ev is InputEventMouseButton:
			var mb := ev as InputEventMouseButton
			match mb.button_index:
				MOUSE_BUTTON_LEFT:
					return "Left Click"
				MOUSE_BUTTON_RIGHT:
					return "Right Click"
				MOUSE_BUTTON_MIDDLE:
					return "Middle Click"
				_:
					return "Mouse %d" % mb.button_index
	return "Unbound"


func rebind_action(action_name: String, new_event: InputEvent) -> void:
	var kept_joypad: Array[InputEvent] = []
	for ev in InputMap.action_get_events(action_name):
		if ev is InputEventJoypadButton or ev is InputEventJoypadMotion:
			kept_joypad.append(ev)

	InputMap.action_erase_events(action_name)
	InputMap.action_add_event(action_name, new_event)
	for jp in kept_joypad:
		InputMap.action_add_event(action_name, jp)

	save_settings()
	settings_changed.emit()


func reset_controls_to_defaults() -> void:
	for act in _default_bindings.keys():
		InputMap.action_erase_events(act)
		for ev in _default_bindings[act]:
			InputMap.action_add_event(act, ev.duplicate())
	save_settings()
	settings_changed.emit()


func reset_defaults() -> void:
	display_mode = 0
	resolution_idx = 0
	vsync_enabled = true
	fps_limit_idx = 0
	msaa_level = 1
	shadow_quality = 2
	vfx_quality = 2
	glow_enabled = true
	fog_enabled = true
	brightness = 1.0
	contrast = 1.0

	master_volume = 0.85
	music_volume = 0.75
	sfx_volume = 1.0
	ui_volume = 0.90
	footstep_volume = 0.85
	mute_unfocused = false

	difficulty_idx = 1
	parry_window_idx = 1
	screen_shake_scale = 1.0
	hitstop_enabled = true
	hitstop_scale = 1.0
	show_damage_numbers = true
	auto_face_target = true
	idle_variants_enabled = true
	show_equip_load_hud = true
	prompt_style_idx = 0
	rumble_enabled = true
	rumble_strength = 0.80
	camera_fov = 48.0
	camera_lookahead_scale = 1.0
	show_controls_hint = true
	show_fps_counter = false
	skip_intro_slides = false

	reset_controls_to_defaults()
	apply_settings()
	save_settings()


func apply_settings() -> void:
	if not OS.has_feature("web"):
		match display_mode:
			0:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
				var res := RESOLUTIONS[clampi(resolution_idx, 0, RESOLUTIONS.size() - 1)]
				DisplayServer.window_set_size(res)
			1:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
			2:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)

		DisplayServer.window_set_vsync_mode(
			DisplayServer.VSYNC_ENABLED if vsync_enabled else DisplayServer.VSYNC_DISABLED
		)
		Engine.max_fps = FPS_LIMITS[clampi(fps_limit_idx, 0, FPS_LIMITS.size() - 1)]
	elif display_mode > 0:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)

	var vp := get_viewport()
	if vp != null:
		match clampi(msaa_level, 0, 2):
			0:
				vp.msaa_3d = Viewport.MSAA_DISABLED
			1:
				vp.msaa_3d = Viewport.MSAA_2X
			2:
				vp.msaa_3d = Viewport.MSAA_4X

	var shadow_size := 2048 if shadow_quality == 1 else 4096
	RenderingServer.directional_shadow_atlas_set_size(shadow_size, true)
	_apply_scene_graphics(get_tree().current_scene)
	_apply_audio_settings()
	settings_changed.emit()


func _apply_audio_settings() -> void:
	var master_idx := AudioServer.get_bus_index("Master")
	if master_idx >= 0:
		var should_mute := (master_volume <= 0.001) or (mute_unfocused and not _window_focused)
		AudioServer.set_bus_mute(master_idx, should_mute)
		AudioServer.set_bus_volume_db(master_idx, linear_to_db(max(0.001, master_volume)))


func _on_tree_node_added(node: Node) -> void:
	if node is WorldEnvironment:
		_apply_world_environment(node as WorldEnvironment)
	elif node is DirectionalLight3D:
		(node as DirectionalLight3D).shadow_enabled = (shadow_quality > 0)


func _apply_scene_graphics(root: Node) -> void:
	if root == null:
		return
	if root is WorldEnvironment:
		_apply_world_environment(root as WorldEnvironment)
	elif root is DirectionalLight3D:
		(root as DirectionalLight3D).shadow_enabled = (shadow_quality > 0)
	for child in root.get_children():
		_apply_scene_graphics(child)


func _apply_world_environment(we: WorldEnvironment) -> void:
	if we.environment == null:
		return
	we.environment.glow_enabled = glow_enabled
	we.environment.fog_enabled = fog_enabled
	we.environment.adjustment_enabled = true
	we.environment.adjustment_brightness = brightness
	we.environment.adjustment_contrast = contrast


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("display", "mode", display_mode)
	cfg.set_value("display", "resolution_idx", resolution_idx)
	cfg.set_value("display", "vsync", vsync_enabled)
	cfg.set_value("display", "fps_limit_idx", fps_limit_idx)
	cfg.set_value("display", "msaa_level", msaa_level)
	cfg.set_value("display", "shadow_quality", shadow_quality)
	cfg.set_value("display", "vfx_quality", vfx_quality)
	cfg.set_value("display", "glow_enabled", glow_enabled)
	cfg.set_value("display", "fog_enabled", fog_enabled)
	cfg.set_value("display", "brightness", brightness)
	cfg.set_value("display", "contrast", contrast)

	cfg.set_value("audio", "master_volume", master_volume)
	cfg.set_value("audio", "music_volume", music_volume)
	cfg.set_value("audio", "sfx_volume", sfx_volume)
	cfg.set_value("audio", "ui_volume", ui_volume)
	cfg.set_value("audio", "footstep_volume", footstep_volume)
	cfg.set_value("audio", "mute_unfocused", mute_unfocused)

	cfg.set_value("gameplay", "difficulty_idx", difficulty_idx)
	cfg.set_value("gameplay", "parry_window_idx", parry_window_idx)
	cfg.set_value("gameplay", "screen_shake_scale", screen_shake_scale)
	cfg.set_value("gameplay", "hitstop_enabled", hitstop_enabled)
	cfg.set_value("gameplay", "hitstop_scale", hitstop_scale)
	cfg.set_value("gameplay", "show_damage_numbers", show_damage_numbers)
	cfg.set_value("gameplay", "auto_face_target", auto_face_target)
	cfg.set_value("gameplay", "idle_variants_enabled", idle_variants_enabled)
	cfg.set_value("gameplay", "show_equip_load_hud", show_equip_load_hud)
	cfg.set_value("gameplay", "prompt_style_idx", prompt_style_idx)
	cfg.set_value("gameplay", "rumble_enabled", rumble_enabled)
	cfg.set_value("gameplay", "rumble_strength", rumble_strength)
	cfg.set_value("gameplay", "camera_fov", camera_fov)
	cfg.set_value("gameplay", "camera_lookahead_scale", camera_lookahead_scale)
	cfg.set_value("gameplay", "show_controls_hint", show_controls_hint)
	cfg.set_value("gameplay", "show_fps_counter", show_fps_counter)
	cfg.set_value("gameplay", "skip_intro_slides", skip_intro_slides)

	for entry in REMAPPABLE_ACTIONS:
		var act := String(entry["action"])
		for ev in InputMap.action_get_events(act):
			if ev is InputEventKey:
				var ke := ev as InputEventKey
				var code := ke.physical_keycode if ke.physical_keycode != 0 else ke.keycode
				cfg.set_value("controls", act, {"type": "key", "code": int(code)})
				break
			elif ev is InputEventMouseButton:
				var mb := ev as InputEventMouseButton
				cfg.set_value("controls", act, {"type": "mouse", "button": int(mb.button_index)})
				break

	cfg.save(CONFIG_PATH)


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(CONFIG_PATH) != OK:
		return

	display_mode = clampi(int(cfg.get_value("display", "mode", display_mode)), 0, 2)
	resolution_idx = clampi(int(cfg.get_value("display", "resolution_idx", resolution_idx)), 0, RESOLUTIONS.size() - 1)
	vsync_enabled = bool(cfg.get_value("display", "vsync", vsync_enabled))
	fps_limit_idx = clampi(int(cfg.get_value("display", "fps_limit_idx", fps_limit_idx)), 0, FPS_LIMITS.size() - 1)
	msaa_level = clampi(int(cfg.get_value("display", "msaa_level", msaa_level)), 0, 2)
	shadow_quality = clampi(int(cfg.get_value("display", "shadow_quality", shadow_quality)), 0, 2)
	vfx_quality = clampi(int(cfg.get_value("display", "vfx_quality", vfx_quality)), 0, 2)
	glow_enabled = bool(cfg.get_value("display", "glow_enabled", glow_enabled))
	fog_enabled = bool(cfg.get_value("display", "fog_enabled", fog_enabled))
	brightness = clampf(float(cfg.get_value("display", "brightness", brightness)), 0.75, 1.35)
	contrast = clampf(float(cfg.get_value("display", "contrast", contrast)), 0.80, 1.30)

	master_volume = clampf(float(cfg.get_value("audio", "master_volume", master_volume)), 0.0, 1.0)
	music_volume = clampf(float(cfg.get_value("audio", "music_volume", music_volume)), 0.0, 1.0)
	sfx_volume = clampf(float(cfg.get_value("audio", "sfx_volume", sfx_volume)), 0.0, 1.0)
	ui_volume = clampf(float(cfg.get_value("audio", "ui_volume", ui_volume)), 0.0, 1.0)
	footstep_volume = clampf(float(cfg.get_value("audio", "footstep_volume", footstep_volume)), 0.0, 1.0)
	mute_unfocused = bool(cfg.get_value("audio", "mute_unfocused", mute_unfocused))

	difficulty_idx = clampi(int(cfg.get_value("gameplay", "difficulty_idx", difficulty_idx)), 0, DIFFICULTY_SCALES.size() - 1)
	parry_window_idx = clampi(int(cfg.get_value("gameplay", "parry_window_idx", parry_window_idx)), 0, PARRY_WINDOWS.size() - 1)
	screen_shake_scale = clampf(float(cfg.get_value("gameplay", "screen_shake_scale", screen_shake_scale)), 0.0, 1.5)
	hitstop_enabled = bool(cfg.get_value("gameplay", "hitstop_enabled", hitstop_enabled))
	hitstop_scale = clampf(float(cfg.get_value("gameplay", "hitstop_scale", hitstop_scale)), 0.25, 1.5)
	show_damage_numbers = bool(cfg.get_value("gameplay", "show_damage_numbers", show_damage_numbers))
	auto_face_target = bool(cfg.get_value("gameplay", "auto_face_target", auto_face_target))
	idle_variants_enabled = bool(cfg.get_value("gameplay", "idle_variants_enabled", idle_variants_enabled))
	show_equip_load_hud = bool(cfg.get_value("gameplay", "show_equip_load_hud", show_equip_load_hud))
	prompt_style_idx = clampi(int(cfg.get_value("gameplay", "prompt_style_idx", prompt_style_idx)), 0, 3)
	rumble_enabled = bool(cfg.get_value("gameplay", "rumble_enabled", rumble_enabled))
	rumble_strength = clampf(float(cfg.get_value("gameplay", "rumble_strength", rumble_strength)), 0.0, 1.0)
	camera_fov = clampf(float(cfg.get_value("gameplay", "camera_fov", camera_fov)), 42.0, 58.0)
	camera_lookahead_scale = clampf(float(cfg.get_value("gameplay", "camera_lookahead_scale", camera_lookahead_scale)), 0.0, 1.5)
	show_controls_hint = bool(cfg.get_value("gameplay", "show_controls_hint", show_controls_hint))
	show_fps_counter = bool(cfg.get_value("gameplay", "show_fps_counter", show_fps_counter))
	skip_intro_slides = bool(cfg.get_value("gameplay", "skip_intro_slides", skip_intro_slides))

	if cfg.has_section("controls"):
		for entry in REMAPPABLE_ACTIONS:
			var act := String(entry["action"])
			if not cfg.has_section_key("controls", act):
				continue
			var data = cfg.get_value("controls", act)
			if not (data is Dictionary):
				continue
			var ev: InputEvent = null
			if data.get("type") == "key":
				var ke := InputEventKey.new()
				ke.physical_keycode = int(data.get("code", 0))
				ev = ke
			elif data.get("type") == "mouse":
				var mb := InputEventMouseButton.new()
				mb.button_index = int(data.get("button", 1))
				ev = mb
			if ev != null:
				var kept_joypad: Array[InputEvent] = []
				for existing in InputMap.action_get_events(act):
					if existing is InputEventJoypadButton or existing is InputEventJoypadMotion:
						kept_joypad.append(existing)
				InputMap.action_erase_events(act)
				InputMap.action_add_event(act, ev)
				for jp in kept_joypad:
					InputMap.action_add_event(act, jp)
