class_name HudVignette
extends Control
## Subtle dark-gothic corner/edge vignette + smooth cinematic Boss Intro letterbox bars.

var _letterbox: float = 0.0
var _target_letterbox: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_letterbox(active: bool) -> void:
	_target_letterbox = 1.0 if active else 0.0


func _process(delta: float) -> void:
	if absf(_letterbox - _target_letterbox) > 0.002:
		_letterbox = move_toward(_letterbox, _target_letterbox, delta * 2.8)
		queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w <= 1.0 or h <= 1.0:
		return

	# Soft dark atmospheric edge framing (non-intrusive gothic vignette)
	var edge := 58.0
	for i in range(4):
		var t := float(i + 1) / 4.0
		var thick := edge * (1.0 - t * 0.72)
		var alpha := 0.075 * t
		var col := Color(0.015, 0.018, 0.028, alpha)
		draw_rect(Rect2(0, 0, w, thick), col)
		draw_rect(Rect2(0, h - thick, w, thick), col)
		draw_rect(Rect2(0, 0, thick * 1.2, h), col)
		draw_rect(Rect2(w - thick * 1.2, 0, thick * 1.2, h), col)

	# Boss Intro cinematic letterbox bars
	if _letterbox > 0.005:
		var bar_h := 72.0 * _letterbox
		draw_rect(Rect2(0, 0, w, bar_h), Color(0.01, 0.01, 0.015, 0.96))
		draw_rect(Rect2(0, h - bar_h, w, bar_h), Color(0.01, 0.01, 0.015, 0.96))
		# Thin tarnished gold gothic rule line along letterbox edge
		var gold := Color(0.68, 0.56, 0.32, 0.65 * _letterbox)
		draw_line(Vector2(0, bar_h), Vector2(w, bar_h), gold, 1.5)
		draw_line(Vector2(0, h - bar_h), Vector2(w, h - bar_h), gold, 1.5)
