extends Node
## Global singleton (Autoload: SoundManager) managing a polyphonic pool of AudioStreamPlayers
## for combat, world, boss, and UI sound effects. Routed to the Master bus so SettingsManager
## controls volume automatically.

const AUDIO_DIR := "res://assets/audio/"
const POOL_SIZE := 10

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
]

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next_index: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	# Build polyphonic AudioStreamPlayer pool
	for i in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		p.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(p)
		_players.append(p)

	# Load all WAV files from res://assets/audio/
	for sfx_name in SOUND_NAMES:
		var path := "%s%s.wav" % [AUDIO_DIR, sfx_name]
		if ResourceLoader.exists(path):
			var stream := load(path)
			if stream is AudioStream:
				_streams[sfx_name] = stream


const UI_SOUNDS: Array[String] = ["ui_click", "level_up"]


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
