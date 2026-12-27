class_name ShortcutGate
extends Node2D
## 2D One-way Iron Portcullis Shortcut Gate blocking the lower courtyard until opened from the right side.

@onready var gate_body: StaticBody2D = $GateBody
@onready var gate_visual: Node2D = $GateBody/GateVisual
@onready var lever_arm: Line2D = $LeverVisual/LeverArm

var is_open: bool = false
var _target_gate_y: float = 0.0


func _ready() -> void:
	z_index = 4
	_build_visuals()
	if GameState.shortcut_unlocked:
		is_open = true
		gate_body.set_collision_layer_value(1, false)
		_target_gate_y = -245.0
		gate_body.position.y = _target_gate_y
		if lever_arm != null:
			lever_arm.rotation_degrees = -42.0


func _process(delta: float) -> void:
	if is_open and absf(gate_body.position.y - _target_gate_y) > 0.5:
		gate_body.position.y = move_toward(gate_body.position.y, _target_gate_y, 210.0 * delta)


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
	_target_gate_y = -245.0
	if lever_arm != null:
		lever_arm.rotation_degrees = -42.0
	SoundManager.play("gate_open", -1.5, 1.0, 0.02)
	GameState.request_camera_shake(0.28, 0.35)
	GameState.banner_requested.emit("SHORTCUT OPENED", "The path between Watch-Holdout and the Siege Gate is clear.", Color(0.95, 0.84, 0.48))
	SaveManager.save_current_slot()


func _build_visuals() -> void:
	# Hand-inked forged iron portcullis grate bars
	for bx in [-18.0, 0.0, 18.0]:
		var bar := Line2D.new()
		bar.points = PackedVector2Array([Vector2(bx, 0.0), Vector2(bx, -262.0)])
		bar.width = 9.0
		bar.default_color = Color(0.16, 0.17, 0.21)
		gate_visual.add_child(bar)

		var ink := Line2D.new()
		ink.points = PackedVector2Array([Vector2(bx - 5.0, 0.0), Vector2(bx - 5.0, -262.0)])
		ink.width = 2.5
		ink.default_color = Color(0.03, 0.03, 0.04)
		gate_visual.add_child(ink)

	for by in [-35.0, -110.0, -185.0, -250.0]:
		var cross := Line2D.new()
		cross.points = PackedVector2Array([Vector2(-26.0, by), Vector2(26.0, by)])
		cross.width = 10.0
		cross.default_color = Color(0.11, 0.12, 0.15)
		gate_visual.add_child(cross)
