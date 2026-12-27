extends Node
## Global singleton (Autoload: SoundManager) managing a polyphonic SFX pool
## AND seamless crossfading gothic wind ambience, title/intro drone, and boss battle music.

const AUDIO_DIR := "res://assets/audio/"
const POOL_SIZE := 14
const UI_SOUNDS: Array[String] = ["ui_click", "level_up", "save_chime", "skill_unlock"]

const SOUND_NAMES: Array[String] = [
	"sword_swing",
	"sword_heavy",
	"hit_flesh",
	"block_clang",
	"parry_clang",
	"dodge_roll",
	"jump",
	"heal_flask",
	"player_hurt",
	"enemy_death",
	"player_death",
	"sanctuary_rest",
	"gate_open",
	"bolt_fire",
	"boss_roar",
	"ui_click",
	"level_up",
	"footstep_stone",
	"land_stone",
	"telegraph_glint",
	"save_chime",
	"chest_open",
	"stance_shift",
	"riposte_crit",
	"skill_unlock",
]

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next_index: int = 0

var _ambience_player: AudioStreamPlayer = null
var _intro_player: AudioStreamPlayer = null
var _boss_player: AudioStreamPlayer = null
var _boss_music_active: bool = false
var _intro_music_active: bool = false
var _music_blend: float = 0.0   # 0.0 = ambience wind, 1.0 = boss music
var _intro_blend: float = 0.0   # 0.0 = off, 1.0 = title/intro orchestral drone
var _web_audio_unlocked: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	for i in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		p.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(p)
		_players.append(p)

	for sfx_name in SOUND_NAMES:
		var path := "%s%s.wav" % [AUDIO_DIR, sfx_name]
		if ResourceLoader.exists(path):
			var stream := load(path)
			if stream is AudioStream:
				_streams[sfx_name] = stream

	_ambience_player = _make_loop_player(AUDIO_DIR + "ambience_wind.wav", -12.0)
	_intro_player = _make_loop_player(AUDIO_DIR + "intro_drone.wav", -80.0)
	_boss_player = _make_loop_player(AUDIO_DIR + "music_boss.wav", -80.0)

	GameState.boss_started.connect(func(_n, _m): _boss_music_active = true)
	GameState.boss_defeated.connect(func(_n): _boss_music_active = false)
	GameState.sanctuary_rested.connect(func(): _boss_music_active = false)
	SettingsManager.settings_changed.connect(_update_music_volumes)

	if _ambience_player.stream != null:
		_ambience_player.play()
	_update_music_volumes()


func set_intro_music(active: bool) -> void:
	_intro_music_active = active
	if active:
		_boss_music_active = false
		if _intro_player != null and _intro_player.stream != null and not _intro_player.playing:
			_intro_player.play()


func _input(event: InputEvent) -> void:
	# Browsers suspend WebAudio until the first user interaction; resume loops reliably!
	if _web_audio_unlocked:
		return
	var triggered := (
		(event is InputEventMouseButton and (event as InputEventMouseButton).pressed)
		or (event is InputEventKey and (event as InputEventKey).pressed)
		or (event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed)
	)
	if triggered:
		_web_audio_unlocked = true
		if _ambience_player != null and _ambience_player.stream != null and not _ambience_player.playing:
			_ambience_player.play()
		if _intro_music_active and _intro_player != null and _intro_player.stream != null and not _intro_player.playing:
			_intro_player.play()
		_update_music_volumes()


func _process(delta: float) -> void:
	var dirty := false
	var target_boss := 1.0 if _boss_music_active else 0.0
	if absf(_music_blend - target_boss) > 0.005:
		_music_blend = move_toward(_music_blend, target_boss, delta * 0.9)
		if _boss_music_active and _boss_player != null and _boss_player.stream != null and not _boss_player.playing:
			_boss_player.play()
		if not _boss_music_active and _music_blend <= 0.01 and _boss_player != null and _boss_player.playing:
			_boss_player.stop()
		dirty = true

	var target_intro := 1.0 if _intro_music_active else 0.0
	if absf(_intro_blend - target_intro) > 0.005:
		_intro_blend = move_toward(_intro_blend, target_intro, delta * 0.7)
		if _intro_music_active and _intro_player != null and _intro_player.stream != null and not _intro_player.playing:
			_intro_player.play()
		if not _intro_music_active and _intro_blend <= 0.01 and _intro_player != null and _intro_player.playing:
			_intro_player.stop()
		dirty = true

	if dirty:
		_update_music_volumes()


func _make_loop_player(path: String, initial_db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = "Master"
	p.volume_db = initial_db
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(p)
	if ResourceLoader.exists(path):
		var s := load(path)
		if s is AudioStreamWAV:
			var wav := (s as AudioStreamWAV).duplicate() as AudioStreamWAV
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_begin = 0
			var bytes_per_sample := 2 if wav.format == AudioStreamWAV.FORMAT_16_BITS else 1
			var channels := 2 if wav.stereo else 1
			wav.loop_end = int(wav.data.size() / max(1, bytes_per_sample * channels))
			p.stream = wav
		elif s is AudioStream:
			p.stream = s
	return p


func _update_music_volumes() -> void:
	var music_vol: float = SettingsManager.music_volume
	if music_vol <= 0.001:
		for p in [_ambience_player, _intro_player, _boss_player]:
			if p != null:
				p.volume_db = -80.0
		return

	var base_db := linear_to_db(music_vol)
	var amb_gain := clampf(1.0 - _music_blend * 0.75 - _intro_blend * 0.45, 0.08, 1.0)
	if _ambience_player != null:
		_ambience_player.volume_db = base_db - 11.0 + linear_to_db(amb_gain)
	if _intro_player != null:
		_intro_player.volume_db = (base_db - 9.0 + linear_to_db(max(0.001, _intro_blend))) if _intro_blend > 0.01 else -80.0
	if _boss_player != null:
		_boss_player.volume_db = (base_db - 6.5 + linear_to_db(max(0.001, _music_blend))) if _music_blend > 0.01 else -80.0


func play(sfx_name: String, volume_db: float = -3.0, pitch_scale: float = 1.0, pitch_jitter: float = 0.06) -> void:
	if not _streams.has(sfx_name) or _players.is_empty():
		return

	var is_ui := sfx_name in UI_SOUNDS
	var category_db := SettingsManager.get_category_db_offset(is_ui)
	if category_db <= -79.0:
		return

	var player := _get_available_player()
	player.stream = _streams[sfx_name]
	player.volume_db = volume_db + category_db
	var jitter := randf_range(-pitch_jitter, pitch_jitter) if pitch_jitter > 0.0 else 0.0
	player.pitch_scale = max(0.35, pitch_scale + jitter)
	player.play()


func _get_available_player() -> AudioStreamPlayer:
	for p in _players:
		if not p.playing:
			return p
	var p := _players[_next_index]
	_next_index = (_next_index + 1) % _players.size()
	return p
