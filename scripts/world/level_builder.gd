class_name LevelBuilder
extends Node2D
## Builds the hand-inked 2D Salt & Sanctuary-style dark-gothic world:
## - 2-layer seamless ParallaxBackground (bg_far_citadel.jpg + bg_mid_cathedral.jpg)
## - Dedicated Boss Cathedral Nave backdrop (bg_boss_cathedral.jpg) with Grand Rose Window
## - Hand-inked repeating stone masonry platforms (stone_masonry_tile.jpg) with dark ink capstones
## - Soft radial PointLight2D warm amber & eerie violet torches + lightweight 2D ambient ember field!

const FAR_BG_TEX := preload("res://assets/art/bg_far_citadel.jpg")
const MID_BG_TEX := preload("res://assets/art/bg_mid_cathedral.jpg")
const BOSS_BG_TEX := preload("res://assets/art/bg_boss_cathedral.jpg")
const STONE_TEX := preload("res://assets/art/stone_masonry_tile.jpg")
const LIGHT_TEX := preload("res://assets/art/light_radial.png")


class AmbientEmbers2D extends Node2D:
	var motes: Array[Dictionary] = []
	var time: float = 0.0

	func _ready() -> void:
		z_index = 18
		for _i in range(55):
			motes.append({
				"x": randf_range(-720.0, 3720.0),
				"y": randf_range(-560.0, -10.0),
				"vx": randf_range(-18.0, -5.0),
				"vy": randf_range(-24.0, -8.0),
				"r": randf_range(1.6, 3.6),
				"ph": randf_range(0.0, TAU),
			})

	func _process(delta: float) -> void:
		if SettingsManager.get_vfx_scale() <= 0.01:
			visible = false
			return
		visible = true
		time += delta
		for m in motes:
			m["x"] = float(m["x"]) + (float(m["vx"]) + sin(time * 1.4 + float(m["ph"])) * 8.0) * delta
			m["y"] = float(m["y"]) + float(m["vy"]) * delta
			if float(m["y"]) < -590.0:
				m["y"] = -6.0
				m["x"] = randf_range(-720.0, 3720.0)
		queue_redraw()

	func _draw() -> void:
		for m in motes:
			var x := float(m["x"])
			var y := float(m["y"])
			var r := float(m["r"])
			var a := 0.35 + 0.45 * sin(time * 3.5 + float(m["ph"]))
			var col := Color(0.66, 0.48, 1.0, a) if x >= 2235.0 else Color(1.0, 0.68, 0.30, a)
			draw_circle(Vector2(x, y), r * 2.0, Color(col.r, col.g, col.b, col.a * 0.25))
			draw_circle(Vector2(x, y), r, col)


var _canvas_mod: CanvasModulate = null
var _torch_lights: Array[PointLight2D] = []
var _torch_flames: Array[Polygon2D] = []
var _time: float = 0.0


func _ready() -> void:
	_build_lighting_mood()
	_build_parallax_backdrops()
	_build_boss_cathedral_backdrop()
	_build_gameplay_geometry()
	_build_torches()
	add_child(AmbientEmbers2D.new())
	SettingsManager.settings_changed.connect(_apply_graphics_settings)
	_apply_graphics_settings()


func _process(delta: float) -> void:
	_time += delta
	for i in range(_torch_lights.size()):
		var l := _torch_lights[i]
		l.energy = 1.25 + sin(_time * 7.2 + float(i) * 1.9) * 0.14 + cos(_time * 11.1 + float(i)) * 0.06
	for i in range(_torch_flames.size()):
		var f := _torch_flames[i]
		var s := 0.90 + sin(_time * 12.0 + float(i) * 2.1) * 0.16
		f.scale = Vector2(1.0, s)


func _build_lighting_mood() -> void:
	_canvas_mod = CanvasModulate.new()
	_canvas_mod.color = Color(0.76, 0.78, 0.85, 1.0)
	add_child(_canvas_mod)


func _apply_graphics_settings() -> void:
	if _canvas_mod != null:
		var b := clampf(SettingsManager.brightness, 0.75, 1.35)
		_canvas_mod.color = Color(0.76 * b, 0.78 * b, 0.85 * b, 1.0)


func _build_parallax_backdrops() -> void:
	var pbg := ParallaxBackground.new()
	pbg.layer = -10
	pbg.scroll_ignore_camera_zoom = false
	add_child(pbg)

	# Far ruined gothic citadel skyline & moon (tall vertical coverage for upper battlements)
	var far_layer := ParallaxLayer.new()
	far_layer.motion_scale = Vector2(0.14, 0.05)
	far_layer.motion_mirroring = Vector2(1280.0, 0.0)
	var far_sp := Sprite2D.new()
	far_sp.texture = FAR_BG_TEX
	far_sp.centered = false
	far_sp.position = Vector2(0.0, -780.0)
	far_sp.scale = Vector2(1.0, 1.42)
	far_sp.modulate = Color(0.84, 0.88, 0.96, 1.0)
	far_layer.add_child(far_sp)
	pbg.add_child(far_layer)

	# Midground gothic cathedral arches, pillars & crimson banners with atmospheric depth
	var mid_layer := ParallaxLayer.new()
	mid_layer.motion_scale = Vector2(0.45, 0.12)
	mid_layer.motion_mirroring = Vector2(1280.0, 0.0)
	var mid_sp := Sprite2D.new()
	mid_sp.texture = MID_BG_TEX
	mid_sp.centered = false
	mid_sp.position = Vector2(0.0, -700.0)
	mid_sp.scale = Vector2(1.0, 1.25)
	mid_sp.modulate = Color(0.82, 0.80, 0.85, 0.74)
	mid_layer.add_child(mid_sp)
	pbg.add_child(mid_layer)


func _build_boss_cathedral_backdrop() -> void:
	# Dedicated Boss Arena Cathedral Nave with Grand Rose Window spanning X = 2235..3720
	var sp := Sprite2D.new()
	sp.texture = BOSS_BG_TEX
	sp.centered = false
	sp.z_index = -4
	var arena_w := 1520.0
	var arena_h := 840.0
	sp.position = Vector2(2220.0, -760.0)
	sp.scale = Vector2(arena_w / float(BOSS_BG_TEX.get_width()), arena_h / float(BOSS_BG_TEX.get_height()))
	sp.modulate = Color(0.84, 0.82, 0.94, 1.0)
	add_child(sp)

	# Soft moonlight glow over the Grand Rose Window center
	var moon_light := PointLight2D.new()
	moon_light.texture = LIGHT_TEX
	moon_light.position = Vector2(2980.0, -340.0)
	moon_light.texture_scale = 7.5
	moon_light.color = Color(0.62, 0.56, 1.0)
	moon_light.energy = 0.85
	add_child(moon_light)


func _add_stone_block(rect: Rect2, is_wall: bool = false) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = rect.position + rect.size * 0.5

	var shape := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = rect.size
	shape.shape = rs
	body.add_child(shape)

	# Hand-inked repeating stone masonry visual polygon
	var poly := Polygon2D.new()
	var hw := rect.size.x * 0.5
	var hh := rect.size.y * 0.5
	poly.polygon = PackedVector2Array([
		Vector2(-hw, -hh),
		Vector2(hw, -hh),
		Vector2(hw, hh),
		Vector2(-hw, hh),
	])
	poly.texture = STONE_TEX
	poly.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	poly.texture_scale = Vector2(1.8, 1.8)
	poly.uv = PackedVector2Array([
		Vector2(0.0, 0.0),
		Vector2(rect.size.x, 0.0),
		Vector2(rect.size.x, rect.size.y),
		Vector2(0.0, rect.size.y),
	])
	poly.color = Color(0.68, 0.70, 0.76, 1.0) if is_wall else Color(0.84, 0.84, 0.88, 1.0)
	body.add_child(poly)

	# Crisp hand-inked dark charcoal outline + beveled top stone lip
	var outline := Line2D.new()
	outline.points = PackedVector2Array([
		Vector2(-hw, -hh),
		Vector2(hw, -hh),
		Vector2(hw, hh),
		Vector2(-hw, hh),
		Vector2(-hw, -hh),
	])
	outline.width = 4.0
	outline.default_color = Color(0.04, 0.04, 0.06, 0.96)
	body.add_child(outline)

	if not is_wall:
		var lip := Polygon2D.new()
		lip.polygon = PackedVector2Array([
			Vector2(-hw - 4.0, -hh - 2.0),
			Vector2(hw + 4.0, -hh - 2.0),
			Vector2(hw + 2.0, -hh + 10.0),
			Vector2(-hw - 2.0, -hh + 10.0),
		])
		lip.color = Color(0.32, 0.33, 0.37, 0.92)
		body.add_child(lip)

		var lip_ink := Line2D.new()
		lip_ink.points = PackedVector2Array([
			Vector2(-hw - 4.0, -hh - 2.0),
			Vector2(hw + 4.0, -hh - 2.0),
			Vector2(hw + 2.0, -hh + 10.0),
			Vector2(-hw - 2.0, -hh + 10.0),
			Vector2(-hw - 4.0, -hh - 2.0),
		])
		lip_ink.width = 3.0
		lip_ink.default_color = Color(0.03, 0.03, 0.05, 0.98)
		body.add_child(lip_ink)

	add_child(body)


func _build_gameplay_geometry() -> void:
	# 1. Continuous Ground Floor (top surface at Y = 0.0, X from -780 to 3860)
	_add_stone_block(Rect2(-780.0, 0.0, 4640.0, 260.0), false)

	# 2. Left & Right Fortress Boundary Walls
	_add_stone_block(Rect2(-820.0, -960.0, 120.0, 1220.0), true)
	_add_stone_block(Rect2(3720.0, -960.0, 160.0, 1220.0), true)

	# 3. Left Ascent Stairs (walk left past Watch-Holdout -> climb to Upper Ramparts!)
	_add_stone_block(Rect2(-670.0, -115.0, 200.0, 115.0), false)
	_add_stone_block(Rect2(-435.0, -215.0, 210.0, 38.0), false)

	# 4. Upper Rampart Walkway (X = -130..1760, top at Y = -305)
	_add_stone_block(Rect2(-130.0, -305.0, 1890.0, 42.0), false)

	# 5. Archer Tower Stepping Stone & Elevated Parapet
	_add_stone_block(Rect2(1170.0, -372.0, 165.0, 67.0), false)
	_add_stone_block(Rect2(1410.0, -440.0, 310.0, 135.0), false)

	# 6. Siege Entry Arch Wall above the Necromantic Mist (X = 2195..2275, Y = -960..-320)
	_add_stone_block(Rect2(2195.0, -960.0, 80.0, 640.0), true)


func _build_torches() -> void:
	var torch_positions: Array[Vector2] = [
		Vector2(-440.0, -170.0),
		Vector2(440.0, -165.0),
		Vector2(420.0, -430.0),
		Vector2(1120.0, -430.0),
		Vector2(1150.0, -165.0),
		Vector2(1900.0, -165.0),
		Vector2(2560.0, -210.0),
		Vector2(3000.0, -210.0),
		Vector2(3440.0, -210.0),
	]

	for pos in torch_positions:
		var is_boss := pos.x >= 2235.0
		var sconce := Node2D.new()
		sconce.position = pos
		sconce.z_index = -1

		# Hand-inked iron bracket
		var pole := Polygon2D.new()
		pole.polygon = PackedVector2Array([Vector2(-5, 0), Vector2(5, 0), Vector2(3, 42), Vector2(-3, 42)])
		pole.color = Color(0.14, 0.14, 0.17)
		sconce.add_child(pole)

		var bowl := Polygon2D.new()
		bowl.polygon = PackedVector2Array([Vector2(-12, -2), Vector2(12, -2), Vector2(7, 10), Vector2(-7, 10)])
		bowl.color = Color(0.18, 0.17, 0.20)
		sconce.add_child(bowl)

		# Glowing animated flame polygon
		var flame := Polygon2D.new()
		flame.polygon = PackedVector2Array([Vector2(-7, -2), Vector2(0, -28), Vector2(7, -2)])
		flame.color = Color(0.68, 0.44, 1.0, 0.95) if is_boss else Color(1.0, 0.68, 0.24, 0.95)
		sconce.add_child(flame)
		_torch_flames.append(flame)

		# Soft 2D radial PointLight2D halo (zero stutter!)
		var light := PointLight2D.new()
		light.texture = LIGHT_TEX
		light.position = Vector2(0.0, -14.0)
		light.texture_scale = 3.8 if is_boss else 3.4
		light.color = Color(0.66, 0.46, 1.0) if is_boss else Color(1.0, 0.66, 0.30)
		light.energy = 1.25
		sconce.add_child(light)
		_torch_lights.append(light)

		add_child(sconce)
