extends Node
## Global singleton (Autoload: VFXManager) spawning ZERO-STUTTER pure 2D dark-gothic VFX:
## hand-inked double crescent slash arcs, directional sparks, stone dust puffs, parry rings,
## stagger halos, ground shockwaves, heal swirls, death ash, roll ghosts, and damage numbers.
## Uses CanvasItem _draw() and lightweight Node2D nodes — ZERO runtime shader compilation!


class SlashArc2D extends Node2D:
	var radius: float = 82.0
	var facing: int = 1
	var is_heavy: bool = false
	var arc_color: Color = Color(0.95, 0.88, 0.72)
	var alpha: float = 1.0
	var sweep: float = 0.0

	func _draw() -> void:
		var start_a := -1.25 if facing > 0 else (PI + 1.25)
		var end_a := 0.85 if facing > 0 else (PI - 0.85)
		var segs := 18
		var outer_pts := PackedVector2Array()
		var inner_pts := PackedVector2Array()
		var thick := (32.0 if is_heavy else 20.0) * (0.65 + 0.35 * alpha)
		for i in range(segs + 1):
			var t := float(i) / float(segs)
			var a := lerpf(start_a, end_a, t)
			var taper := sin(t * PI)
			var r_out := radius + thick * 0.5 * taper
			var r_in := maxf(8.0, radius - thick * 0.7 * taper)
			outer_pts.append(Vector2(cos(a) * r_out, sin(a) * r_out * 0.78))
			inner_pts.append(Vector2(cos(a) * r_in, sin(a) * r_in * 0.78))
		inner_pts.reverse()
		var poly := PackedVector2Array()
		poly.append_array(outer_pts)
		poly.append_array(inner_pts)
		# Dark ink under-stroke
		draw_colored_polygon(poly, Color(0.05, 0.04, 0.06, alpha * 0.55))
		# Main glowing crescent blade trail
		draw_colored_polygon(poly, Color(arc_color.r, arc_color.g, arc_color.b, alpha * 0.86))
		# Crisp white-hot leading edge line
		draw_polyline(outer_pts, Color(1.0, 0.98, 0.92, alpha * 0.95), 3.0 if is_heavy else 2.2, true)


class RingPulse2D extends Node2D:
	var radius: float = 24.0
	var thickness: float = 4.0
	var ring_color: Color = Color(1.0, 0.88, 0.38)
	var y_squash: float = 1.0
	var alpha: float = 1.0

	func _draw() -> void:
		var pts := PackedVector2Array()
		for i in range(29):
			var a := float(i) / 28.0 * TAU
			pts.append(Vector2(cos(a) * radius, sin(a) * radius * y_squash))
		draw_polyline(pts, Color(ring_color.r, ring_color.g, ring_color.b, alpha), thickness, true)


class ParticleBurst2D extends Node2D:
	var particles: Array[Dictionary] = []
	var gravity_y: float = 420.0
	var is_streak: bool = false
	var life: float = 0.0
	var max_life: float = 0.45

	func _process(delta: float) -> void:
		life += delta
		if life >= max_life:
			queue_free()
			return
		for p in particles:
			var vel: Vector2 = p["vel"]
			vel.y += gravity_y * delta
			p["vel"] = vel
			p["pos"] = (p["pos"] as Vector2) + vel * delta
		queue_redraw()

	func _draw() -> void:
		var a := clampf(1.0 - (life / max_life), 0.0, 1.0)
		for p in particles:
			var pos: Vector2 = p["pos"]
			var col: Color = p["col"]
			var sz: float = float(p["sz"])
			var c := Color(col.r, col.g, col.b, col.a * a)
			if is_streak:
				var vel: Vector2 = p["vel"]
				var tail := pos - vel.normalized() * sz * 2.6
				draw_line(tail, pos, c, maxf(1.6, sz * 0.45), true)
			else:
				draw_circle(pos, sz * (0.45 + 0.55 * a), c)


func _get_world_root() -> Node:
	var scene := get_tree().current_scene
	return scene if scene != null else get_tree().root


func _p_count(base: int) -> int:
	return maxi(4, int(round(float(base) * SettingsManager.get_vfx_scale())))


func spawn_slash_arc(pos: Vector2, facing: int, is_heavy: bool = false, color: Color = Color(0.95, 0.88, 0.72), reach_scale: float = 1.0) -> void:
	var root := _get_world_root()
	if root == null:
		return
	var arc := SlashArc2D.new()
	arc.facing = facing
	arc.is_heavy = is_heavy
	arc.arc_color = color
	arc.radius = (86.0 if is_heavy else 62.0) * clampf(reach_scale, 0.85, 1.65)
	arc.z_index = 25
	root.add_child(arc)
	arc.global_position = pos + Vector2(float(facing) * 26.0 * reach_scale, -74.0)

	var dur := 0.19 if is_heavy else 0.14
	var tw := arc.create_tween().set_parallel(true)
	tw.tween_property(arc, "scale", Vector2(1.22, 1.12), dur)
	tw.tween_property(arc, "alpha", 0.0, dur)
	tw.tween_method(func(_v): arc.queue_redraw(), 0.0, 1.0, dur)
	tw.chain().tween_callback(arc.queue_free)


func spawn_directional_sparks(pos: Vector2, dir_x: float, color: Color = Color(1.0, 0.82, 0.38), heavy: bool = false) -> void:
	var root := _get_world_root()
	if root == null:
		return
	var b := ParticleBurst2D.new()
	b.is_streak = true
	b.gravity_y = 640.0
	b.max_life = 0.34 if heavy else 0.25
	b.z_index = 26
	var d := 1.0 if dir_x >= 0.0 else -1.0
	for _i in range(_p_count(18 if heavy else 10)):
		var spd := randf_range(220.0, 560.0 if heavy else 380.0)
		var ang := randf_range(-0.65, 0.35) if d > 0.0 else randf_range(PI - 0.35, PI + 0.65)
		b.particles.append({
			"pos": Vector2.ZERO,
			"vel": Vector2(cos(ang), sin(ang)) * spd,
			"sz": randf_range(4.5, 8.5 if heavy else 6.5),
			"col": color,
		})
	root.add_child(b)
	b.global_position = pos


func spawn_hit_burst(pos: Vector2, color: Color = Color(1.0, 0.65, 0.30), base_amount: int = 12, speed: float = 280.0) -> void:
	var root := _get_world_root()
	if root == null:
		return
	var b := ParticleBurst2D.new()
	b.gravity_y = 520.0
	b.max_life = 0.36
	b.z_index = 25
	for _i in range(_p_count(base_amount)):
		var ang := randf_range(0.0, TAU)
		var spd := randf_range(speed * 0.45, speed)
		b.particles.append({
			"pos": Vector2.ZERO,
			"vel": Vector2(cos(ang), sin(ang) - 0.25) * spd,
			"sz": randf_range(3.0, 6.5),
			"col": color,
		})
	root.add_child(b)
	b.global_position = pos


func spawn_dust_puff(pos: Vector2, dir_x: float = 0.0, puff_scale: float = 1.0) -> void:
	var root := _get_world_root()
	if root == null:
		return
	var b := ParticleBurst2D.new()
	b.gravity_y = -45.0
	b.max_life = 0.40
	b.z_index = 20
	for _i in range(_p_count(int(round(8.0 * puff_scale)))):
		b.particles.append({
			"pos": Vector2(randf_range(-14.0, 14.0), randf_range(-6.0, 2.0)),
			"vel": Vector2(-dir_x * randf_range(25.0, 90.0) + randf_range(-40.0, 40.0), randf_range(-65.0, -18.0)) * puff_scale,
			"sz": randf_range(6.0, 12.0) * puff_scale,
			"col": Color(0.55, 0.53, 0.50, 0.34),
		})
	root.add_child(b)
	b.global_position = pos


func spawn_parry_ring(pos: Vector2) -> void:
	spawn_hit_burst(pos, Color(1.0, 0.92, 0.44), 18, 360.0)
	_spawn_ring(pos, 18.0, 118.0, 5.5, Color(1.0, 0.90, 0.40), 1.0, 0.26)


func spawn_stagger_halo(pos: Vector2) -> void:
	_spawn_ring(pos + Vector2(0.0, -76.0), 92.0, 26.0, 4.5, Color(1.0, 0.86, 0.34), 1.0, 0.38)


func spawn_telegraph_glint(pos: Vector2, color: Color = Color(1.0, 0.36, 0.24)) -> void:
	_spawn_ring(pos, 8.0, 56.0, 4.5, color, 0.55, 0.24)
	spawn_hit_burst(pos, color, 6, 160.0)


func spawn_shockwave(pos: Vector2, radius_px: float = 210.0, color: Color = Color(1.0, 0.48, 0.18)) -> void:
	spawn_hit_burst(pos + Vector2(0.0, -18.0), color, 22, 420.0)
	_spawn_ring(pos + Vector2(0.0, -6.0), 22.0, radius_px, 6.5, color, 0.24, 0.34)


func _spawn_ring(pos: Vector2, r_start: float, r_end: float, thick: float, col: Color, y_squash: float, dur: float) -> void:
	var root := _get_world_root()
	if root == null:
		return
	var ring := RingPulse2D.new()
	ring.radius = r_start
	ring.thickness = thick
	ring.ring_color = col
	ring.y_squash = y_squash
	ring.z_index = 26
	root.add_child(ring)
	ring.global_position = pos

	var tw := ring.create_tween().set_parallel(true)
	tw.tween_property(ring, "radius", r_end, dur)
	tw.tween_property(ring, "alpha", 0.0, dur)
	tw.tween_method(func(_v): ring.queue_redraw(), 0.0, 1.0, dur)
	tw.chain().tween_callback(ring.queue_free)


func spawn_heal_swirl(pos: Vector2) -> void:
	var root := _get_world_root()
	if root == null:
		return
	var b := ParticleBurst2D.new()
	b.gravity_y = -180.0
	b.max_life = 0.65
	b.z_index = 25
	for _i in range(_p_count(18)):
		b.particles.append({
			"pos": Vector2(randf_range(-34.0, 34.0), randf_range(-10.0, 0.0)),
			"vel": Vector2(randf_range(-28.0, 28.0), randf_range(-170.0, -70.0)),
			"sz": randf_range(3.5, 6.5),
			"col": Color(1.0, 0.82, 0.32, 0.92),
		})
	root.add_child(b)
	b.global_position = pos


func spawn_death_burst(pos: Vector2, is_boss: bool = false) -> void:
	var root := _get_world_root()
	if root == null:
		return
	var b := ParticleBurst2D.new()
	b.gravity_y = -110.0
	b.max_life = 1.05 if is_boss else 0.72
	b.z_index = 25
	var col := Color(0.96, 0.78, 0.36, 0.92) if is_boss else Color(0.72, 0.56, 0.96, 0.88)
	var spread_x := 64.0 if is_boss else 30.0
	var spread_y := 180.0 if is_boss else 100.0
	for _i in range(_p_count(36 if is_boss else 18)):
		b.particles.append({
			"pos": Vector2(randf_range(-spread_x, spread_x), randf_range(-spread_y, 0.0)),
			"vel": Vector2(randf_range(-90.0, 90.0), randf_range(-220.0, -55.0)),
			"sz": randf_range(4.5, 10.0 if is_boss else 7.0),
			"col": col,
		})
	root.add_child(b)
	b.global_position = pos


func spawn_roll_ghost(pos: Vector2, tex: Texture2D, target_h: float, facing: int) -> void:
	if tex == null:
		return
	var root := _get_world_root()
	if root == null:
		return
	var sp := Sprite2D.new()
	sp.texture = tex
	sp.centered = true
	var th := maxf(1.0, float(tex.get_height()))
	var s := target_h / th
	sp.scale = Vector2(s * float(facing), s)
	sp.offset = Vector2(0.0, -th * 0.5)
	sp.modulate = Color(0.72, 0.76, 0.88, 0.38)
	sp.z_index = 9
	root.add_child(sp)
	sp.global_position = pos
	var tw := sp.create_tween()
	tw.tween_property(sp, "modulate:a", 0.0, 0.22)
	tw.tween_callback(sp.queue_free)


func spawn_damage_number(pos: Vector2, text: String, color: Color = Color(0.96, 0.92, 0.85), is_crit: bool = false) -> void:
	if not SettingsManager.show_damage_numbers:
		return
	var root := _get_world_root()
	if root == null:
		return

	var lbl := Label.new()
	lbl.text = text
	lbl.z_index = 40
	lbl.add_theme_font_size_override("font_size", 24 if is_crit else 17)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.06, 0.95))
	lbl.add_theme_constant_override("outline_size", 5)
	root.add_child(lbl)
	lbl.global_position = pos + Vector2(randf_range(-24.0, 24.0) - 20.0, -135.0)

	var tw := lbl.create_tween().set_parallel(true)
	tw.tween_property(lbl, "global_position:y", lbl.global_position.y - (68.0 if is_crit else 48.0), 0.72)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.72)
	tw.chain().tween_callback(lbl.queue_free)
