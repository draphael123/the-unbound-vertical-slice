class_name IntroBackdrop
extends Control
## Renders the hand-inked Title Key Art (title_keyart.jpg) with atmospheric drifting embers,
## subtle dark vignette on the left for readable menu buttons, and smooth Prologue letterbox bars.

const KEYART_TEX := preload("res://assets/art/title_keyart.jpg")

var ember_color: Color = Color(1.0, 0.56, 0.24, 0.90)
var moon_tint: Color = Color(0.84, 0.86, 0.96, 0.26)
var letterbox_amount: float = 0.0
var _target_letterbox: float = 0.0
var _time: float = 0.0
var _embers: Array[Dictionary] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for _i in range(55):
		_embers.append({
			"x": randf(),
			"y": randf(),
			"speed": randf_range(0.03, 0.095),
			"drift": randf_range(-0.02, 0.03),
			"phase": randf_range(0.0, TAU),
			"size": randf_range(1.4, 3.6),
		})


func set_cinematic_mood(ember_col: Color, moon_col: Color, cinematic_bars: bool) -> void:
	ember_color = ember_col
	moon_tint = moon_col
	_target_letterbox = 1.0 if cinematic_bars else 0.0


func _process(delta: float) -> void:
	_time += delta
	letterbox_amount = move_toward(letterbox_amount, _target_letterbox, delta * 2.2)
	for e in _embers:
		e["y"] = float(e["y"]) - float(e["speed"]) * delta
		e["x"] = float(e["x"]) + (float(e["drift"]) + sin(_time * 1.4 + float(e["phase"])) * 0.012) * delta
		if float(e["y"]) < -0.05:
			e["y"] = 1.05
			e["x"] = randf()
		if float(e["x"]) < -0.04:
			e["x"] = 1.04
		elif float(e["x"]) > 1.04:
			e["x"] = -0.04
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w <= 1.0 or h <= 1.0:
		return

	# Full-bleed hand-inked key art with ultra-subtle breathing zoom
	var zoom_pad := 10.0 + sin(_time * 0.35) * 6.0
	var tint := Color(0.45, 0.44, 0.52, 1.0) if letterbox_amount > 0.3 else Color(0.86, 0.86, 0.90, 1.0)
	draw_texture_rect(KEYART_TEX, Rect2(-zoom_pad, -zoom_pad * 0.6, w + zoom_pad * 2.0, h + zoom_pad * 1.2), false, tint)

	# Dark atmospheric gradient wash on left/center so title typography pops cleanly
	draw_rect(Rect2(0, 0, w * 0.52, h), Color(0.02, 0.022, 0.035, 0.56))
	draw_rect(Rect2(0, 0, w, h), Color(0.02, 0.02, 0.035, 0.20 + 0.35 * letterbox_amount))

	# Rising glowing embers
	for e in _embers:
		var pos := Vector2(float(e["x"]) * w, float(e["y"]) * h)
		var pulse := 0.55 + 0.45 * sin(_time * 4.0 + float(e["phase"]))
		var r := float(e["size"])
		var col := Color(ember_color.r, ember_color.g, ember_color.b, ember_color.a * pulse)
		draw_circle(pos, r * 2.1, Color(col.r, col.g, col.b, col.a * 0.24))
		draw_circle(pos, r, col)

	# Cinematic letterbox bars during Lore Prologue
	if letterbox_amount > 0.01:
		var bar_h := 68.0 * letterbox_amount
		draw_rect(Rect2(0, 0, w, bar_h), Color(0.01, 0.01, 0.015, 0.98))
		draw_rect(Rect2(0, h - bar_h, w, bar_h), Color(0.01, 0.01, 0.015, 0.98))
		var gold := Color(0.76, 0.62, 0.34, 0.65 * letterbox_amount)
		draw_line(Vector2(0, bar_h), Vector2(w, bar_h), gold, 1.5)
		draw_line(Vector2(0, h - bar_h), Vector2(w, h - bar_h), gold, 1.5)
