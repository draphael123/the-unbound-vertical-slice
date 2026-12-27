class_name IntroBackdrop
extends Control
## Procedural 60 FPS dark-gothic title & intro canvas:
## pale blood-moon, drifting fog shafts, ruined fortress battlements skyline,
## rising glowing battlefield embers, and optional cinematic letterbox bars.

var ember_color: Color = Color(1.0, 0.52, 0.22, 0.85)
var moon_tint: Color = Color(0.84, 0.86, 0.96, 0.26)
var letterbox_amount: float = 0.0
var _target_letterbox: float = 0.0
var _time: float = 0.0
var _embers: Array[Dictionary] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in range(65):
		_embers.append({
			"x": randf(),
			"y": randf(),
			"speed": randf_range(0.035, 0.115),
			"drift": randf_range(-0.025, 0.035),
			"phase": randf_range(0.0, TAU),
			"size": randf_range(1.4, 3.8),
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
		e["x"] = float(e["x"]) + (float(e["drift"]) + sin(_time * 1.4 + float(e["phase"])) * 0.014) * delta
		if float(e["y"]) < -0.05:
			e["y"] = 1.06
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

	# Deep gothic night sky gradient bands
	draw_rect(Rect2(0, 0, w, h), Color(0.035, 0.04, 0.06, 1.0))
	draw_rect(Rect2(0, h * 0.45, w, h * 0.55), Color(0.055, 0.05, 0.075, 0.48))

	# Pale moon + layered atmospheric halo
	var moon_pos := Vector2(w * 0.78, h * 0.22 + sin(_time * 0.35) * 4.0)
	draw_circle(moon_pos, 155.0, Color(moon_tint.r, moon_tint.g, moon_tint.b, 0.05))
	draw_circle(moon_pos, 96.0, Color(moon_tint.r, moon_tint.g, moon_tint.b, 0.09))
	draw_circle(moon_pos, 46.0, Color(moon_tint.r, moon_tint.g, moon_tint.b, 0.24))

	# Drifting lunar fog bands
	for i in range(3):
		var fog_y := h * (0.58 + float(i) * 0.11) + sin(_time * (0.4 + float(i) * 0.15) + float(i)) * 8.0
		draw_rect(Rect2(0, fog_y, w, 46.0), Color(0.14, 0.16, 0.22, 0.09))

	# Ruined Gothic Fortress Battlement Silhouette along bottom edge
	var sil_col := Color(0.022, 0.024, 0.036, 0.96)
	var base_y := h * 0.80
	draw_rect(Rect2(0, base_y, w, h - base_y), sil_col)
	var step := 68.0
	var count := int(ceil(w / step)) + 1
	for i in range(count):
		var bx := float(i) * step
		var tower_h := 32.0 + float((i * 37) % 52)
		if i % 5 == 1:
			# Tall cathedral spire
			draw_rect(Rect2(bx + 8.0, base_y - tower_h - 68.0, 38.0, tower_h + 68.0), sil_col)
			var spire := PackedVector2Array([
				Vector2(bx + 4.0, base_y - tower_h - 68.0),
				Vector2(bx + 27.0, base_y - tower_h - 134.0),
				Vector2(bx + 50.0, base_y - tower_h - 68.0),
			])
			draw_colored_polygon(spire, sil_col)
		else:
			draw_rect(Rect2(bx, base_y - tower_h, 46.0, tower_h), sil_col)

	# Rising glowing embers & ash motes
	for e in _embers:
		var pos := Vector2(float(e["x"]) * w, float(e["y"]) * h)
		var pulse := 0.55 + 0.45 * sin(_time * 4.0 + float(e["phase"]))
		var r := float(e["size"])
		var col := Color(ember_color.r, ember_color.g, ember_color.b, ember_color.a * pulse)
		draw_circle(pos, r * 2.1, Color(col.r, col.g, col.b, col.a * 0.22))
		draw_circle(pos, r, col)

	# Cinematic letterbox bars during Lore Prologue
	if letterbox_amount > 0.01:
		var bar_h := 68.0 * letterbox_amount
		draw_rect(Rect2(0, 0, w, bar_h), Color(0.01, 0.01, 0.015, 0.98))
		draw_rect(Rect2(0, h - bar_h, w, bar_h), Color(0.01, 0.01, 0.015, 0.98))
