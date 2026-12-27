extends Node
## Global singleton (Autoload: SaveManager) persisting up to 3 Save Slots as JSON
## under user://save_slot_1..3.json (works on Desktop AND Vercel Web via IndexedDB!).

signal game_saved(slot_id: int)

const MAX_SLOTS := 3

var active_slot: int = 1
var in_active_game: bool = false
var playtime_sec: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameState.sanctuary_rested.connect(_on_auto_save_event)
	GameState.stats_changed.connect(_on_auto_save_event)
	GameState.boss_defeated.connect(func(_n): _on_auto_save_event())


func _process(delta: float) -> void:
	if in_active_game and not get_tree().paused:
		playtime_sec += delta


func _on_auto_save_event() -> void:
	if in_active_game:
		save_current_slot()


func _slot_path(slot_id: int) -> String:
	return "user://save_slot_%d.json" % clampi(slot_id, 1, MAX_SLOTS)


func slot_exists(slot_id: int) -> bool:
	return FileAccess.file_exists(_slot_path(slot_id))


func has_any_save() -> bool:
	for s in range(1, MAX_SLOTS + 1):
		if slot_exists(s):
			return true
	return false


func get_first_empty_slot() -> int:
	for s in range(1, MAX_SLOTS + 1):
		if not slot_exists(s):
			return s
	return 1


func get_most_recent_slot() -> int:
	var best_slot := -1
	var best_unix := -1
	for s in range(1, MAX_SLOTS + 1):
		var data := _read_slot_raw(s)
		if data.is_empty():
			continue
		var ts := int(data.get("saved_unix", 0))
		if ts >= best_unix:
			best_unix = ts
			best_slot = s
	return best_slot


func get_slot_summary(slot_id: int) -> Dictionary:
	var data := _read_slot_raw(slot_id)
	if data.is_empty():
		return {"exists": false, "slot_id": slot_id}

	var profile: Dictionary = data.get("character_profile", {})
	var origin_idx := clampi(int(profile.get("origin_idx", 0)), 0, GameState.ORIGINS.size() - 1)
	return {
		"exists": true,
		"slot_id": slot_id,
		"name": String(profile.get("name", "Unbound")),
		"regiment": String(GameState.ORIGINS[origin_idx]["name"]),
		"level": int(data.get("level", 1)),
		"salt": int(data.get("salt", 0)),
		"shortcut_unlocked": bool(data.get("shortcut_unlocked", false)),
		"boss_is_dead": bool(data.get("boss_is_dead", false)),
		"playtime_sec": float(data.get("playtime_sec", 0.0)),
		"saved_at": String(data.get("saved_at", "")),
	}


func format_playtime(seconds: float) -> String:
	var total := int(max(0.0, seconds))
	var mins := total / 60
	var secs := total % 60
	return "%02d:%02d" % [mins, secs]


func save_current_slot(play_chime: bool = false) -> void:
	if active_slot < 1 or active_slot > MAX_SLOTS:
		active_slot = 1

	var now_dict := Time.get_datetime_dict_from_system()
	var saved_label := "%04d-%02d-%02d %02d:%02d" % [
		int(now_dict.get("year", 2026)),
		int(now_dict.get("month", 1)),
		int(now_dict.get("day", 1)),
		int(now_dict.get("hour", 0)),
		int(now_dict.get("minute", 0)),
	]

	var payload := {
		"version": 1,
		"slot_id": active_slot,
		"saved_unix": int(Time.get_unix_time_from_system()),
		"saved_at": saved_label,
		"playtime_sec": playtime_sec,
		"character_profile": GameState.character_profile.duplicate(true),
		"level": GameState.level,
		"salt": GameState.salt,
		"vitality": GameState.vitality,
		"endurance": GameState.endurance,
		"strength": GameState.strength,
		"max_flasks": GameState.max_flasks,
		"current_flasks": GameState.current_flasks,
		"salt_gain_multiplier": GameState.salt_gain_multiplier,
		"spawn_x": GameState.spawn_position.x,
		"spawn_y": GameState.spawn_position.y,
		"shortcut_unlocked": GameState.shortcut_unlocked,
		"boss_is_dead": GameState.boss_is_dead,
	}

	var f := FileAccess.open(_slot_path(active_slot), FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(payload, "\t"))
		f.close()
		if play_chime:
			SoundManager.play("save_chime", -4.0, 1.0, 0.0)
		game_saved.emit(active_slot)


func start_new_in_slot(slot_id: int) -> void:
	active_slot = clampi(slot_id, 1, MAX_SLOTS)
	in_active_game = false
	playtime_sec = 0.0
	GameState.reset_run()
	in_active_game = true
	save_current_slot(false)


func load_slot(slot_id: int) -> bool:
	var data := _read_slot_raw(slot_id)
	if data.is_empty():
		return false

	in_active_game = false
	active_slot = clampi(slot_id, 1, MAX_SLOTS)
	playtime_sec = float(data.get("playtime_sec", 0.0))

	var loaded_profile = data.get("character_profile", {})
	if loaded_profile is Dictionary:
		for k in loaded_profile.keys():
			GameState.character_profile[k] = loaded_profile[k]

	GameState.level = maxi(1, int(data.get("level", 1)))
	GameState.salt = maxi(0, int(data.get("salt", 0)))
	GameState.vitality = maxi(1, int(data.get("vitality", 1)))
	GameState.endurance = maxi(1, int(data.get("endurance", 1)))
	GameState.strength = maxi(1, int(data.get("strength", 1)))
	GameState.max_flasks = maxi(1, int(data.get("max_flasks", 4)))
	GameState.current_flasks = clampi(int(data.get("current_flasks", GameState.max_flasks)), 0, GameState.max_flasks)
	GameState.salt_gain_multiplier = float(data.get("salt_gain_multiplier", 1.0))
	GameState.spawn_position = Vector3(float(data.get("spawn_x", 0.0)), float(data.get("spawn_y", 0.2)), 0.0)
	GameState.shortcut_unlocked = bool(data.get("shortcut_unlocked", false))
	GameState.boss_is_dead = bool(data.get("boss_is_dead", false))
	GameState.active_salt_echo = null

	GameState.salt_changed.emit(GameState.salt)
	GameState.flasks_changed.emit(GameState.current_flasks, GameState.max_flasks)
	GameState.stats_changed.emit()

	in_active_game = true
	return true


func delete_slot(slot_id: int) -> void:
	var path := _slot_path(slot_id)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _read_slot_raw(slot_id: int) -> Dictionary:
	var path := _slot_path(slot_id)
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var text := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(text)
	return parsed if parsed is Dictionary else {}
