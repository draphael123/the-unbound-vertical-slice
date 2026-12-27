extends Node
## Global singleton (Autoload: VFXManager) spawning lightweight WebGL2-safe 3D combat VFX:
## double-ribbon weapon trails, directional hit sparks, dust puffs, parry/stagger halos,
## heal swirls, death ash bursts, boss shockwave rings, and floating 3D damage numbers.


func _get_world_root() -> Node:
	var scene := get_tree().current_scene
	return scene if scene != null else get_tree().root


func _particle_count(base: int) -> int:
	return maxi(3, int(round(float(base) * SettingsManager.get_vfx_scale())))


func spawn_slash_arc(pos: Vector3, facing: int, is_heavy: bool = false, color: Color = Color(0.95, 0.88, 0.72), reach_scale: float = 1.0) -> void:
	## Double-ribbon crescent weapon swing trail scaled to the active weapon's reach!
	var root := _get_world_root()
	if root == null:
		return

	var r_scale := clampf(reach_scale, 0.8, 1.75)
	var pivot := Node3D.new()
	root.add_child(pivot)
	pivot.global_position = Vector3(pos.x + float(facing) * (0.85 if is_heavy else 0.68) * r_scale, pos.y + 1.02, 0.06)

	# Outer tinted energy sweep
	var outer := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = (0.76 if is_heavy else 0.50) * r_scale
	torus.outer_radius = (1.16 if is_heavy else 0.78) * r_scale
	torus.rings = 14
	torus.ring_segments = 6

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = Color(color.r, color.g, color.b, 0.88)
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 2.8 if is_heavy else 2.0
	torus.surface_set_material(0, mat)

	outer.mesh = torus
	outer.rotation_degrees = Vector3(90.0, 0.0, -28.0 if facing > 0 else 28.0)
	outer.scale = Vector3(1.15, 0.34, 0.82)
	pivot.add_child(outer)

	# Crisp bright hot-steel inner core ribbon
	var inner := MeshInstance3D.new()
	var inner_torus := TorusMesh.new()
	inner_torus.inner_radius = (0.86 if is_heavy else 0.58) * r_scale
	inner_torus.outer_radius = (0.98 if is_heavy else 0.67) * r_scale
	inner_torus.rings = 12
	inner_torus.ring_segments = 5

	var core_mat := StandardMaterial3D.new()
	core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	core_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	core_mat.albedo_color = Color(1.0, 0.98, 0.92, 0.95)
	core_mat.emission_enabled = true
	core_mat.emission = Color(1.0, 0.96, 0.88)
	core_mat.emission_energy_multiplier = 3.6
	inner_torus.surface_set_material(0, core_mat)

	inner.mesh = inner_torus
	inner.rotation_degrees = outer.rotation_degrees
	inner.scale = Vector3(1.18, 0.28, 0.84)
	pivot.add_child(inner)

	var dur := 0.20 if is_heavy else 0.15
	var tw := pivot.create_tween()
	tw.set_parallel(true)
	tw.tween_property(outer, "scale", Vector3(1.58, 0.18, 1.28), dur)
	tw.tween_property(inner, "scale", Vector3(1.64, 0.14, 1.32), dur)
	tw.tween_property(mat, "albedo_color:a", 0.0, dur)
	tw.tween_property(core_mat, "albedo_color:a", 0.0, dur * 0.85)
	tw.chain().tween_callback(pivot.queue_free)


func spawn_directional_sparks(pos: Vector3, dir_x: float, color: Color = Color(1.0, 0.82, 0.38), heavy: bool = false) -> void:
	## Directional shower of glowing steel/ember sparks spraying along the strike vector.
	var root := _get_world_root()
	if root == null:
		return

	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = _particle_count(20 if heavy else 11)
	p.lifetime = 0.34 if heavy else 0.26
	var d := 1.0 if dir_x >= 0.0 else -1.0
	p.direction = Vector3(d * 0.95, 0.42, 0.0).normalized()
	p.spread = 38.0
	p.initial_velocity_min = 5.5 if heavy else 4.0
	p.initial_velocity_max = 11.5 if heavy else 8.0
	p.gravity = Vector3(0.0, -14.0, 0.0)

	var streak := BoxMesh.new()
	streak.size = Vector3(0.24 if heavy else 0.17, 0.045, 0.045)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 3.4
	streak.surface_set_material(0, mat)
	p.mesh = streak

	root.add_child(p)
	p.global_position = Vector3(pos.x, pos.y, 0.16)
	p.emitting = true

	var tw := p.create_tween()
	tw.tween_interval(0.50)
	tw.tween_callback(p.queue_free)


func spawn_dust_puff(pos: Vector3, dir_x: float = 0.0, puff_scale: float = 1.0) -> void:
	## Subtle stone dust cloud kicked up on jumps, dodge rolls, and heavy landings.
	var root := _get_world_root()
	if root == null:
		return

	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.88
	p.amount = _particle_count(int(round(9.0 * puff_scale)))
	p.lifetime = 0.42
	p.direction = Vector3(-dir_x * 0.65, 0.55, 0.0).normalized()
	p.spread = 58.0
	p.initial_velocity_min = 0.8 * puff_scale
	p.initial_velocity_max = 2.4 * puff_scale
	p.gravity = Vector3(0.0, 0.4, 0.0)

	var puff := SphereMesh.new()
	puff.radius = 0.11 * puff_scale
	puff.height = 0.22 * puff_scale
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.58, 0.56, 0.54, 0.36)
	puff.surface_set_material(0, mat)
	p.mesh = puff

	root.add_child(p)
	p.global_position = Vector3(pos.x, pos.y + 0.10, 0.12)
	p.emitting = true

	var tw := p.create_tween()
	tw.tween_interval(0.58)
	tw.tween_callback(p.queue_free)


func spawn_stagger_halo(pos: Vector3) -> void:
	## Pulsing golden ring around a staggered enemy signaling a Riposte Execution opening!
	var root := _get_world_root()
	if root == null:
		return

	var halo := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.55
	torus.outer_radius = 0.64
	torus.rings = 16
	torus.ring_segments = 6

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = Color(1.0, 0.88, 0.36, 0.90)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.82, 0.28)
	mat.emission_energy_multiplier = 3.2
	torus.surface_set_material(0, mat)

	halo.mesh = torus
	halo.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	halo.scale = Vector3(1.5, 1.5, 1.5)
	root.add_child(halo)
	halo.global_position = Vector3(pos.x, pos.y + 1.15, 0.28)

	var tw := halo.create_tween()
	tw.set_parallel(true)
	tw.tween_property(halo, "scale", Vector3(0.55, 0.55, 0.55), 0.38)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.42)
	tw.chain().tween_callback(halo.queue_free)


func spawn_hit_burst(pos: Vector3, color: Color = Color(1.0, 0.65, 0.30), base_amount: int = 12, speed: float = 5.5) -> void:
	var root := _get_world_root()
	if root == null:
		return

	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.92
	p.amount = _particle_count(base_amount)
	p.lifetime = 0.36
	p.direction = Vector3(0.0, 0.5, 0.0)
	p.spread = 150.0
	p.initial_velocity_min = speed * 0.55
	p.initial_velocity_max = speed
	p.gravity = Vector3(0.0, -11.0, 0.0)

	var box := BoxMesh.new()
	box.size = Vector3(0.09, 0.09, 0.09)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 2.6
	box.surface_set_material(0, mat)
	p.mesh = box

	root.add_child(p)
	p.global_position = Vector3(pos.x, pos.y, 0.1)
	p.emitting = true

	var tw := p.create_tween()
	tw.tween_interval(0.55)
	tw.tween_callback(p.queue_free)


func spawn_parry_ring(pos: Vector3) -> void:
	spawn_hit_burst(pos, Color(1.0, 0.92, 0.42), 20, 7.5)
	var root := _get_world_root()
	if root == null:
		return

	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.35
	torus.outer_radius = 0.46
	torus.rings = 14
	torus.ring_segments = 6

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1.0, 0.92, 0.48, 0.95)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.88, 0.38)
	mat.emission_energy_multiplier = 3.2
	torus.surface_set_material(0, mat)

	ring.mesh = torus
	ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	ring.scale = Vector3(0.45, 0.45, 0.45)
	root.add_child(ring)
	ring.global_position = Vector3(pos.x, pos.y, 0.25)

	var tw := ring.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(3.1, 3.1, 3.1), 0.26)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.26)
	tw.chain().tween_callback(ring.queue_free)


func spawn_telegraph_glint(pos: Vector3, color: Color = Color(1.0, 0.36, 0.24)) -> void:
	var root := _get_world_root()
	if root == null:
		return

	var glint := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.22
	sphere.height = 0.44
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(color.r, color.g, color.b, 0.92)
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 3.6
	sphere.surface_set_material(0, mat)
	glint.mesh = sphere
	glint.scale = Vector3(0.3, 0.3, 0.3)
	root.add_child(glint)
	glint.global_position = Vector3(pos.x, pos.y, 0.35)

	var tw := glint.create_tween()
	tw.set_parallel(true)
	tw.tween_property(glint, "scale", Vector3(2.2, 0.55, 0.55), 0.24)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.24)
	tw.chain().tween_callback(glint.queue_free)


func spawn_shockwave(pos: Vector3, radius: float = 3.2, color: Color = Color(1.0, 0.45, 0.16)) -> void:
	spawn_hit_burst(pos + Vector3(0.0, 0.4, 0.0), color, 26, 8.5)
	var root := _get_world_root()
	if root == null:
		return

	var ring := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.0
	cyl.bottom_radius = 1.1
	cyl.height = 0.16
	cyl.radial_segments = 18

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(color.r, color.g, color.b, 0.88)
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 3.0
	cyl.surface_set_material(0, mat)

	ring.mesh = cyl
	ring.scale = Vector3(0.4, 1.0, 0.4)
	root.add_child(ring)
	ring.global_position = Vector3(pos.x, pos.y + 0.12, 0.0)

	var tw := ring.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(radius, 0.35, radius * 0.55), 0.34)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.34)
	tw.chain().tween_callback(ring.queue_free)


func spawn_heal_swirl(pos: Vector3) -> void:
	var root := _get_world_root()
	if root == null:
		return

	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.45
	p.amount = _particle_count(18)
	p.lifetime = 0.65
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.45, 0.2, 0.35)
	p.direction = Vector3(0.0, 1.0, 0.0)
	p.spread = 22.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 3.6
	p.gravity = Vector3(0.0, 0.5, 0.0)

	var mesh := SphereMesh.new()
	mesh.radius = 0.06
	mesh.height = 0.12
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.84, 0.35)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.72, 0.22)
	mat.emission_energy_multiplier = 2.6
	mesh.surface_set_material(0, mat)
	p.mesh = mesh

	root.add_child(p)
	p.global_position = Vector3(pos.x, pos.y + 0.3, 0.1)
	p.emitting = true

	var tw := p.create_tween()
	tw.tween_interval(0.9)
	tw.tween_callback(p.queue_free)


func spawn_death_burst(pos: Vector3, is_boss: bool = false) -> void:
	var root := _get_world_root()
	if root == null:
		return

	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.65
	p.amount = _particle_count(36 if is_boss else 20)
	p.lifetime = 1.1 if is_boss else 0.75
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.85 if is_boss else 0.4, 1.2 if is_boss else 0.7, 0.4)
	p.direction = Vector3(0.0, 1.0, 0.0)
	p.spread = 40.0
	p.initial_velocity_min = 1.8
	p.initial_velocity_max = 4.5 if is_boss else 3.2
	p.gravity = Vector3(0.0, 1.2, 0.0)

	var box := BoxMesh.new()
	box.size = Vector3(0.14, 0.14, 0.14) if is_boss else Vector3(0.09, 0.09, 0.09)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var col := Color(0.95, 0.72, 0.32) if is_boss else Color(0.72, 0.56, 0.96)
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 2.8
	box.surface_set_material(0, mat)
	p.mesh = box

	root.add_child(p)
	p.global_position = Vector3(pos.x, pos.y + 1.0, 0.15)
	p.emitting = true

	var tw := p.create_tween()
	tw.tween_interval(1.4)
	tw.tween_callback(p.queue_free)


func spawn_damage_number(pos: Vector3, text: String, color: Color = Color(0.96, 0.92, 0.85), is_crit: bool = false) -> void:
	if not SettingsManager.show_damage_numbers:
		return
	var root := _get_world_root()
	if root == null:
		return

	var lbl := Label3D.new()
	lbl.text = text
	lbl.font_size = 54 if is_crit else 38
	lbl.outline_size = 10
	lbl.modulate = color
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	root.add_child(lbl)
	lbl.global_position = Vector3(pos.x + randf_range(-0.25, 0.25), pos.y + 1.55, 0.35)

	var tw := lbl.create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "global_position:y", lbl.global_position.y + (1.25 if is_crit else 0.9), 0.75)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.75)
	tw.chain().tween_callback(lbl.queue_free)
