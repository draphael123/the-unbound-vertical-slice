class_name ShortcutGate
extends Node3D
## One-way Iron Portcullis shortcut connecting the Sanctuary side (left) to the Inner Courtyard (right).
## Approaching from the left shows "Locked from the other side".
## Approaching from the right lets you pull the lever and permanently open the gate!

var is_open: bool = false

@onready var gate_body: StaticBody3D = $GateBody
@onready var gate_visual: Node3D = $GateVisual
@onready var lever_handle: Node3D = $LeverVisual/HandlePivot

var _target_gate_y: float = 0.0


func _ready() -> void:
	_build_visuals()
	if GameState.shortcut_unlocked:
		is_open = true
		gate_body.set_collision_layer_value(1, false)
		_target_gate_y = 3.6
		gate_visual.position.y = 3.6
		if lever_handle != null:
			lever_handle.rotation_degrees.z = -42.0


func _process(delta: float) -> void:
	gate_visual.position.y = lerpf(gate_visual.position.y, _target_gate_y, clampf(delta * 4.5, 0.0, 1.0))


func get_prompt_text() -> String:
	if is_open:
		return ""
	var player := get_tree().get_first_node_in_group("player") as Player
	if player != null and player.global_position.x > global_position.x:
		return "[%s] Pull Lever — Open Shortcut Gate" % SettingsManager.get_prompt_label("interact")
	return "Iron Portcullis — Does not open from this side"


func interact(player: Player) -> void:
	if is_open:
		return
	if player.global_position.x <= global_position.x:
		SoundManager.play("block_clang", -5.0, 0.65, 0.03)
		GameState.banner_requested.emit("LOCKED", "Find a way around the upper ramparts to open this gate.", Color(0.75, 0.72, 0.68))
		return

	is_open = true
	GameState.shortcut_unlocked = true
	GameState.unlock_codex_entry("lore_iron_portcullis")
	gate_body.set_collision_layer_value(1, false)
	_target_gate_y = 3.6
	if lever_handle != null:
		lever_handle.rotation_degrees.z = -42.0
	SoundManager.play("gate_open", -1.5, 1.0, 0.02)
	GameState.request_camera_shake(0.28, 0.35)
	GameState.banner_requested.emit("SHORTCUT OPENED", "The path between Watch-Holdout and the Siege Gate is clear.", Color(0.95, 0.84, 0.48))
	SaveManager.save_current_slot()


func _build_visuals() -> void:
	var iron_mat := StandardMaterial3D.new()
	iron_mat.albedo_color = Color(0.18, 0.19, 0.22)
	iron_mat.metallic = 0.85
	iron_mat.roughness = 0.45

	var brass_mat := StandardMaterial3D.new()
	brass_mat.albedo_color = Color(0.78, 0.60, 0.28)
	brass_mat.metallic = 0.75
	brass_mat.roughness = 0.35

	# Vertical portcullis bars
	for z_off in [-0.75, -0.25, 0.25, 0.75]:
		var bar := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.16, 4.0, 0.14)
		mesh.surface_set_material(0, iron_mat)
		bar.mesh = mesh
		bar.position = Vector3(0.0, 2.0, z_off)
		gate_visual.add_child(bar)

	# Horizontal crossbars
	for y_off in [0.8, 2.0, 3.2]:
		var cross := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.22, 0.16, 1.9)
		mesh.surface_set_material(0, iron_mat)
		cross.mesh = mesh
		cross.position = Vector3(0.0, y_off, 0.0)
		gate_visual.add_child(cross)

	# Lever pedestal on the RIGHT (Inner Courtyard) side
	var lever_base := MeshInstance3D.new()
	var base_mesh := BoxMesh.new()
	base_mesh.size = Vector3(0.55, 0.45, 0.55)
	base_mesh.surface_set_material(0, iron_mat)
	lever_base.mesh = base_mesh
	lever_base.position = Vector3(1.5, 0.22, -0.35)
	$LeverVisual.add_child(lever_base)

	var rod := MeshInstance3D.new()
	var rod_mesh := CylinderMesh.new()
	rod_mesh.top_radius = 0.05
	rod_mesh.bottom_radius = 0.05
	rod_mesh.height = 1.05
	rod_mesh.surface_set_material(0, brass_mat)
	rod.mesh = rod_mesh
	rod.position = Vector3(0.0, 0.52, 0.0)
	lever_handle.add_child(rod)
	lever_handle.rotation_degrees.z = 38.0
