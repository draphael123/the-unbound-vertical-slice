extends Node
## Global singleton (Autoload: VFXManager) spawning lightweight WebGL2-safe 3D combat VFX:
## slash arcs, hit/block/parry bursts, heal swirls, death ash bursts, boss shockwave rings,
## and floating 3D damage numbers. Scales cleanly with SettingsManager.vfx_quality.


func _get_world_root() -> Node:
	var scene := get_tree().current_scene
	return scene if scene != null else get_tree().root


func _particle_count(base: int) -> int:
	return maxi(3, int(round(float(base) * SettingsManager.get_vfx_scale())))


func spawn_slash_arc(pos: Vector3, facing: int, is_heavy: bool = false, color: Color = Color(0.95, 0.88, 0.72)) -> void:
	var root := _get_world_root()
	if root == null:
		return

	var arc := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.78 if is_heavy else 0.52
	torus.outer_radius = 1.12 if is_heavy else 0.76
	torus.rings = 10
	torus.ring_segments = 6

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(color.r, color.g, color.b, 0.85)
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 2.6 if is_heavy else 1.8
	torus.surface_set_material(0, mat)

	arc.mesh = torus
	arc.rotation_degrees = Vector3(90.0, 0.0, -25.0 if facing > 0 else 25.0)
	arc.scale = Vector3(1.15, 0.35, 0.85)
	root.add_child(arc)
	arc.global_position = Vector3(pos.x + float(facing) * (0.95 if is_heavy else 0.75), pos.y + 1.0, 0.05)

	var tw := arc.create_tween()
	tw.set_parallel(true)
	tw.tween_property(arc, "scale", Vector3(1.55, 0.20, 1.25), 0.16)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.16)
	tw.chain().tween_callback(arc.queue_free)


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
	## Bright brief star-flash during an enemy's parryable attack windup!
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
