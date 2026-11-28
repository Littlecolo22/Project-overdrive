extends Node3D
class_name OverdriveElevatorController

@export var floor_count := 1
@export var floor_height := 4.5

var cabin: Node3D
var left_door: MeshInstance3D
var right_door: MeshInstance3D
var floor_indicator: Label3D
var travel_indicator: Label3D
var current_floor := 0
var menu_layer: CanvasLayer
var active_actor: Node3D
var traveling := false

func _ready() -> void:
	floor_count = clampi(floor_count, 1, 8)
	_build_cabin()

func _build_cabin() -> void:
	cabin = Node3D.new()
	cabin.name = "ElevatorCabin"
	add_child(cabin)
	_box(cabin, Vector3(0, 0.08, 0), Vector3(2.8, 0.16, 2.8), Color("#626a70"))
	_add_cabin_collision(Vector3(0, 0.0, 0), Vector3(2.8, 0.18, 2.8))
	_box(cabin, Vector3(0, 1.45, -1.35), Vector3(2.8, 2.9, 0.12), Color("#4d5962"))
	_add_cabin_collision(Vector3(0, 1.45, -1.35), Vector3(2.8, 2.9, 0.12))
	_box(cabin, Vector3(-1.35, 1.45, 0), Vector3(0.12, 2.9, 2.8), Color("#68747b"))
	_add_cabin_collision(Vector3(-1.35, 1.45, 0), Vector3(0.12, 2.9, 2.8))
	_box(cabin, Vector3(1.35, 1.45, 0), Vector3(0.12, 2.9, 2.8), Color("#68747b"))
	_add_cabin_collision(Vector3(1.35, 1.45, 0), Vector3(0.12, 2.9, 2.8))
	left_door = _box(cabin, Vector3(-0.69, 1.45, 1.35), Vector3(1.38, 2.9, 0.1), Color("#9aa4aa"))
	right_door = _box(cabin, Vector3(0.69, 1.45, 1.35), Vector3(1.38, 2.9, 0.1), Color("#9aa4aa"))
	_box(cabin, Vector3(0, 2.92, 0), Vector3(2.8, 0.12, 2.8), Color("#8a969c"))
	var cabin_light := OmniLight3D.new()
	cabin_light.position = Vector3(0, 2.55, 0)
	cabin_light.omni_range = 6.0
	cabin_light.light_energy = 0.8
	cabin.add_child(cabin_light)
	var panel := Label3D.new()
	panel.text = "OVERDRIVE LIFT"
	panel.font_size = 22
	panel.position = Vector3(0, 2.35, -1.27)
	panel.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	cabin.add_child(panel)
	floor_indicator = Label3D.new()
	floor_indicator.name = "FloorIndicator"
	floor_indicator.text = "G"
	floor_indicator.font_size = 42
	floor_indicator.position = Vector3(0, 2.05, -1.265)
	floor_indicator.modulate = Color("#65d8ff")
	cabin.add_child(floor_indicator)
	travel_indicator = Label3D.new()
	travel_indicator.name = "TravelStatus"
	travel_indicator.text = "DOORS OPEN"
	travel_indicator.font_size = 14
	travel_indicator.position = Vector3(0, 1.7, -1.265)
	travel_indicator.modulate = Color("#dce8ee")
	cabin.add_child(travel_indicator)

func call_from_floor(actor: Node, requested_floor: int) -> void:
	if traveling or not actor is Node3D:
		return
	active_actor = actor as Node3D
	var requested := clampi(requested_floor, 0, floor_count - 1)
	active_actor.set("is_in_elevator", true)
	if requested == current_floor:
		_board_at_floor(requested)
		return
	traveling = true
	travel_indicator.text = "TRAVELING TO %d" % (requested + 1)
	var approach := create_tween()
	approach.tween_property(left_door, "position:x", -0.02, 0.3)
	approach.parallel().tween_property(right_door, "position:x", 0.02, 0.3)
	approach.tween_interval(0.25)
	approach.tween_property(cabin, "position:y", float(requested) * floor_height, maxf(0.8, absf(float(requested - current_floor)) * 0.75))
	approach.tween_callback(func():
		current_floor = requested
		_update_floor_display()
		travel_indicator.text = "DOORS OPEN"
		traveling = false
		_board_at_floor(requested)
	)

func _board_at_floor(floor_index: int) -> void:
	if not is_instance_valid(active_actor):
		return
	current_floor = floor_index
	_update_floor_display()
	var board_position := global_position + Vector3(0, float(floor_index) * floor_height + 1.0, 0.35)
	var board_tween := create_tween()
	board_tween.tween_property(active_actor, "global_position", board_position, 0.28)
	board_tween.tween_callback(func():
		if is_instance_valid(active_actor):
			active_actor.rotation.y = global_rotation.y + PI
		_open_doors()
		_show_floor_picker()
	)

func _show_floor_picker() -> void:
	if menu_layer and is_instance_valid(menu_layer):
		menu_layer.queue_free()
	menu_layer = CanvasLayer.new()
	menu_layer.layer = 30
	get_tree().root.add_child(menu_layer)
	var shade := ColorRect.new()
	shade.color = Color(0.015, 0.025, 0.04, 0.58)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	menu_layer.add_child(shade)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(310, 0)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-155, -165)
	shade.add_child(panel)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 10)
	panel.add_child(layout)
	var heading := Label.new()
	heading.text = "ELEVATOR  •  SELECT FLOOR"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 20)
	layout.add_child(heading)
	var status := Label.new()
	status.text = "You are on floor %d" % (current_floor + 1)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layout.add_child(status)
	for floor_number in range(1, floor_count + 1):
		var selected_floor := floor_number - 1
		var floor_button := Button.new()
		floor_button.text = "Floor %d%s" % [floor_number, "  • CURRENT" if selected_floor == current_floor else ""]
		floor_button.custom_minimum_size = Vector2(270, 46)
		floor_button.disabled = selected_floor == current_floor
		floor_button.pressed.connect(func(): _choose_floor(selected_floor))
		layout.add_child(floor_button)
	var cancel := Button.new()
	cancel.text = "CLOSE DOORS / STAY HERE"
	cancel.custom_minimum_size = Vector2(270, 42)
	cancel.pressed.connect(_cancel_picker)
	layout.add_child(cancel)

func _cancel_picker() -> void:
	if menu_layer and is_instance_valid(menu_layer):
		menu_layer.queue_free()
	menu_layer = null
	if is_instance_valid(active_actor):
		active_actor.set("is_in_elevator", false)
		active_actor.call("show_interaction_message", "Elevator - Floor %d" % (current_floor + 1))

func _choose_floor(destination_floor: int) -> void:
	if traveling or not is_instance_valid(active_actor):
		return
	if menu_layer and is_instance_valid(menu_layer):
		menu_layer.queue_free()
	menu_layer = null
	if destination_floor == current_floor:
		_cancel_picker()
		return
	traveling = true
	travel_indicator.text = "TRAVELING TO %d" % (destination_floor + 1)
	active_actor.set("is_in_elevator", true)
	var destination_y := float(destination_floor) * floor_height
	var actor_target := active_actor.global_position
	actor_target.y = global_position.y + destination_y + 1.0
	var tween := create_tween()
	tween.tween_property(left_door, "position:x", -0.02, 0.35)
	tween.parallel().tween_property(right_door, "position:x", 0.02, 0.35)
	tween.tween_interval(0.3)
	tween.tween_property(cabin, "position:y", destination_y, maxf(0.8, absf(float(destination_floor - current_floor)) * 0.85))
	tween.parallel().tween_property(active_actor, "global_position", actor_target, maxf(0.8, absf(float(destination_floor - current_floor)) * 0.85))
	tween.tween_callback(func():
		current_floor = destination_floor
		_update_floor_display()
		travel_indicator.text = "DOORS OPEN"
		traveling = false
		_open_doors()
		if is_instance_valid(active_actor):
			active_actor.set("is_in_elevator", false)
			active_actor.call("show_interaction_message", "Arrived at floor %d" % (current_floor + 1))
	)

func _update_floor_display() -> void:
	if floor_indicator:
		floor_indicator.text = "G" if current_floor == 0 else str(current_floor + 1)

func _add_cabin_collision(center: Vector3, dimensions: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = "CabinCollision"
	body.position = center
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = dimensions
	collision.shape = shape
	body.add_child(collision)
	cabin.add_child(body)

func _open_doors() -> void:
	if left_door == null or right_door == null:
		return
	var tween := create_tween()
	tween.tween_property(left_door, "position:x", -0.69, 0.35)
	tween.parallel().tween_property(right_door, "position:x", 0.69, 0.35)

func _box(parent: Node3D, center: Vector3, dimensions: Vector3, color: Color) -> MeshInstance3D:
	var mesh_node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	mesh_node.mesh = mesh
	mesh_node.position = center
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = 0.22
	material.roughness = 0.48
	mesh_node.material_override = material
	parent.add_child(mesh_node)
	return mesh_node
