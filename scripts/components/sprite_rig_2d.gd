class_name SpriteRig2D
extends Node2D
## Hand-inked 2D character renderer with squash-and-stretch 60 FPS combat animation,
## multi-variant idle motion, live Hero weapon-sprite swapping, contact shadow, and instant modulate flashes.

@export_enum("hero", "soldier", "archer", "boss") var archetype: String = "hero"
@export var target_height_px: float = 136.0

var _sprite: Sprite2D = null
var _shadow: Polygon2D = null
var _current_anim: String = "Idle"
var _anim_time: float = 0.0
var _anim_speed: float = 1.0
var _flash_timer: float = 0.0
var _base_tint: Color = Color.WHITE
var _idle_variant: String = ""
var _idle_variant_timer: float = 4.5
var _idle_variant_elapsed: float = 0.0
var _base_scale: Vector2 = Vector2.ONE
var _facing: int = 1

const HERO_TEXTURES: Dictionary = {
	"broadsword": "res://assets/art/hero_broadsword.png",
	"greatsword": "res://assets/art/hero_greatsword.png",
	"halberd": "res://assets/art/hero_halberd.png",
	"warhammer": "res://assets/art/hero_warhammer.png",
}

const ARCHETYPE_TEXTURES: Dictionary = {
	"soldier": "res://assets/art/hollow_soldier.png",
	"archer": "res://assets/art/cultist_archer.png",
	"boss": "res://assets/art/siege_warden.png",
}


func _ready() -> void:
	_build_visuals()
	if archetype == "hero":
		apply_character_profile(GameState.character_profile)
		apply_equipment_visuals()
		GameState.equipment_changed.connect(apply_equipment_visuals)
	_idle_variant_timer = randf_range(3.2, 6.0)


func _build_visuals() -> void:
	# Grounded dark ink elliptical contact shadow beneath feet
	_shadow = Polygon2D.new()
	var pts := PackedVector2Array()
	var rx := target_height_px * (0.42 if archetype == "boss" else 0.30)
	var ry := target_height_px * 0.075
	for i in range(16):
		var a := float(i) / 16.0 * TAU
		pts.append(Vector2(cos(a) * rx, sin(a) * ry))
	_shadow.polygon = pts
	_shadow.color = Color(0.02, 0.02, 0.03, 0.56)
	_shadow.position = Vector2(0.0, 2.0)
	add_child(_shadow)

	_sprite = Sprite2D.new()
	_sprite.centered = true
	add_child(_sprite)

	if archetype != "hero" and ARCHETYPE_TEXTURES.has(archetype):
		_load_texture(String(ARCHETYPE_TEXTURES[archetype]))


func _load_texture(path: String) -> void:
	if _sprite == null or not ResourceLoader.exists(path):
		return
	var tex := load(path) as Texture2D
	if tex == null:
		return
	_sprite.texture = tex
	var tex_h := maxf(1.0, float(tex.get_height()))
	var s := target_height_px / tex_h
	_base_scale = Vector2(s, s)
	_sprite.scale = _base_scale
	# Pivot at bottom-center (feet at Y = 0!)
	_sprite.offset = Vector2(0.0, -tex_h * 0.5)
	_sprite.position = Vector2.ZERO


func set_facing(dir: int) -> void:
	if dir == 0:
		return
	_facing = 1 if dir > 0 else -1
	scale.x = float(_facing)


func apply_character_profile(profile: Dictionary) -> void:
	if archetype != "hero":
		return
	# Subtle painterly armor tint while preserving hand-inked detail
	var armor_idx := clampi(int(profile.get("armor_idx", 0)), 0, GameState.ARMOR_FINISHES.size() - 1)
	var finish := GameState.ARMOR_FINISHES[armor_idx]["color"] as Color
	# Blend lightly toward white so inked highlights stay crisp
	_base_tint = Color.WHITE.lerp(finish.lightened(0.45), 0.28)
	if _sprite != null and _flash_timer <= 0.0:
		_sprite.modulate = _base_tint


func apply_equipment_visuals(override_weapon_id: String = "") -> void:
	if archetype != "hero":
		return
	var wid := override_weapon_id if override_weapon_id != "" else GameState.equipped_weapon_id
	var path := String(HERO_TEXTURES.get(wid, HERO_TEXTURES["broadsword"]))
	_load_texture(path)


func play_anim(anim_name: String, speed: float = 1.0, force_restart: bool = false) -> void:
	if _current_anim == anim_name and not force_restart:
		_anim_speed = speed
		return
	_current_anim = anim_name
	_anim_speed = speed
	_anim_time = 0.0
	_idle_variant = ""


func flash_hit(color: Color = Color(1.0, 0.35, 0.25), duration: float = 0.12) -> void:
	_flash_timer = duration
	if _sprite != null:
		_sprite.modulate = Color(color.r * 1.45, color.g * 1.45, color.b * 1.45, 1.0)


func get_sprite_texture() -> Texture2D:
	return _sprite.texture if _sprite != null else null


func _process(delta: float) -> void:
	if _sprite == null:
		return
	_anim_time += delta * _anim_speed

	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0:
			_sprite.modulate = _base_tint

	# Multi-variant idle animation scheduler
	var is_idle := (_current_anim == "Idle" or _current_anim == "Idle_TwoHand")
	if is_idle and SettingsManager.idle_variants_enabled:
		if _idle_variant != "":
			_idle_variant_elapsed += delta
			if _idle_variant_elapsed >= 1.65:
				_idle_variant = ""
				_idle_variant_timer = randf_range(3.8, 6.8)
		else:
			_idle_variant_timer -= delta
			if _idle_variant_timer <= 0.0:
				_idle_variant_elapsed = 0.0
				var pool := ["look", "flourish", "heave"] if archetype == "hero" else (["roar", "heft"] if archetype == "boss" else ["shiver", "shift"])
				_idle_variant = pool[randi() % pool.size()]
	else:
		_idle_variant = ""

	_apply_procedural_pose(delta)


func _apply_procedural_pose(delta: float) -> void:
	var target_pos := Vector2.ZERO
	var target_rot_deg := 0.0
	var sx := 1.0
	var sy := 1.0
	var shadow_scale := 1.0

	match _current_anim:
		"Idle":
			var breath := sin(_anim_time * 2.5)
			sx = 1.0 + breath * 0.018
			sy = 1.0 - breath * 0.022
			target_rot_deg = breath * 1.1
			if _idle_variant == "look":
				var p := sin(_idle_variant_elapsed * PI / 1.65)
				target_rot_deg = sin(_idle_variant_elapsed * 4.2) * 5.0 * p
				sx = 1.0 - p * 0.03
			elif _idle_variant == "flourish":
				var p := sin(_idle_variant_elapsed * PI / 1.65)
				target_pos.y = -p * 7.0
				target_rot_deg = -7.5 * p
				sy = 1.0 + p * 0.045
			elif _idle_variant == "heave":
				var p := sin(_idle_variant_elapsed * PI / 1.65)
				sy = 1.0 - p * 0.055
				sx = 1.0 + p * 0.045
				target_rot_deg = 4.0 * p
			elif _idle_variant == "shiver":
				target_pos.x = sin(_idle_variant_elapsed * 32.0) * 3.5
				target_rot_deg = sin(_idle_variant_elapsed * 26.0) * 4.5
			elif _idle_variant == "shift" or _idle_variant == "heft":
				var p := sin(_idle_variant_elapsed * PI / 1.65)
				target_rot_deg = -6.0 * p
				target_pos.x = -5.0 * p
			elif _idle_variant == "roar":
				var p := sin(_idle_variant_elapsed * PI / 1.65)
				sy = 1.0 + p * 0.075
				sx = 1.0 + p * 0.05
				target_rot_deg = -9.0 * p
		"Idle_TwoHand":
			var breath := sin(_anim_time * 2.8)
			sx = 1.04 + breath * 0.02
			sy = 0.96 - breath * 0.02
			target_rot_deg = 4.5 + breath * 1.5
		"Idle_Roar":
			var pulse := sin(_anim_time * 6.5)
			sx = 1.08 + pulse * 0.03
			sy = 1.08 - pulse * 0.03
			target_rot_deg = -11.0 + pulse * 2.5
			target_pos.y = -6.0
		"Run":
			var stride := absf(sin(_anim_time * 11.5))
			target_pos.y = -stride * 10.0
			target_rot_deg = 9.0 + sin(_anim_time * 11.5) * 4.0
			sx = 1.03 - stride * 0.03
			sy = 0.97 + stride * 0.04
			shadow_scale = 1.0 - stride * 0.14
		"Jump":
			target_rot_deg = 6.0
			sx = 0.92
			sy = 1.08
			shadow_scale = 0.55
		"Roll":
			# Crisp tucked forward combat somersault
			target_pos.y = -target_height_px * 0.26
			target_rot_deg = _anim_time * 1020.0
			sx = 0.88
			sy = 0.82
			shadow_scale = 0.72
		"Windup":
			target_pos.x = -16.0
			target_pos.y = -3.0
			target_rot_deg = -15.0
			sx = 0.94
			sy = 1.05
		"AttackLight1":
			target_pos.x = 22.0
			target_rot_deg = 16.0
			sx = 1.12
			sy = 0.93
		"AttackLight2":
			target_pos.x = 20.0
			target_pos.y = -5.0
			target_rot_deg = -9.0
			sx = 1.10
			sy = 0.96
		"AttackHeavy":
			target_pos.x = 30.0
			target_pos.y = 4.0
			target_rot_deg = 24.0
			sx = 1.18
			sy = 0.88
		"AttackPlunge":
			target_pos.y = -6.0
			target_rot_deg = 28.0
			sx = 0.92
			sy = 1.14
			shadow_scale = 0.60
		"AttackRiposte":
			target_pos.x = 36.0
			target_rot_deg = 20.0
			sx = 1.22
			sy = 0.92
		"Block":
			target_pos.x = -7.0
			target_rot_deg = -7.0
			sx = 1.04
			sy = 0.94
		"Parry":
			target_pos.x = 14.0
			target_pos.y = -5.0
			target_rot_deg = -14.0
			sx = 1.06
			sy = 1.04
		"Heal":
			var glow := sin(_anim_time * 8.0)
			target_pos.y = -4.0 + glow * 2.5
			sx = 0.96
			sy = 1.04
		"Hurt":
			target_pos.x = -18.0
			target_rot_deg = -18.0
			sx = 0.92
			sy = 1.06
		"Staggered":
			var sway := sin(_anim_time * 5.0)
			target_pos.x = -10.0 + sway * 4.0
			target_pos.y = 6.0
			target_rot_deg = -14.0 + sway * 4.0
			sx = 1.04
			sy = 0.92
		"Death":
			var t := clampf(_anim_time * 2.2, 0.0, 1.0)
			target_pos.y = t * target_height_px * 0.22
			target_rot_deg = -84.0 * t
			sx = 1.0
			sy = 1.0
			shadow_scale = 1.25

	var blend := clampf(delta * 18.0, 0.0, 1.0)
	_sprite.position = _sprite.position.lerp(target_pos, blend)
	if _current_anim == "Roll":
		_sprite.rotation_degrees = target_rot_deg
	else:
		_sprite.rotation_degrees = lerpf(_sprite.rotation_degrees, target_rot_deg, blend)
	var target_scale := Vector2(_base_scale.x * sx, _base_scale.y * sy)
	_sprite.scale = _sprite.scale.lerp(target_scale, blend)
	if _shadow != null:
		_shadow.scale.x = lerpf(_shadow.scale.x, shadow_scale, blend)
