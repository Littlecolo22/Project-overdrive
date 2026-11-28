extends Area3D
class_name OverdriveSubwayStation

const INTERACTABLE_SCRIPT := preload("res://scripts/interactable.gd")

@export var station_name := "OVERDRIVE SUBWAY"

var station_interior: Node3D
var train_car: Node3D
var train_clock := 0.0
var train_doors: Array[MeshInstance3D] = []
var train_door_closed_z: Array[float] = []
var train_door_direction: Array[float] = []
var is_building := false

func _ready() -> void:
	add_to_group("world_interactable")
	monitoring = true

func _process(delta: float) -> void:
	if train_car == null or not is_instance_valid(train_car):
		return
	train_clock = fposmod(train_clock + delta, 40.0)
	var train_z := 0.0
	if train_clock < 8.0:
		train_z = lerpf(-17.0, 0.0, _ease_in_out(train_clock / 8.0))
	elif train_clock < 20.0:
		train_z = 0.0
	elif train_clock < 28.0:
		train_z = lerpf(0.0, 17.0, _ease_in_out((train_clock - 20.0) / 8.0))
	else:
		train_z = 17.0
	train_car.position.z = train_z
	var door_open := 0.0
	if train_clock >= 8.0 and train_clock < 10.0:
		door_open = _ease_in_out((train_clock - 8.0) / 2.0)
	elif train_clock >= 10.0 and train_clock < 18.0:
		door_open = 1.0
	elif train_clock >= 18.0 and train_clock < 20.0:
		door_open = 1.0 - _ease_in_out((train_clock - 18.0) / 2.0)
	for index in range(train_doors.size()):
		var door := train_doors[index]
		var door_position := door.position
		door_position.z = train_door_closed_z[index] + train_door_direction[index] * 0.38 * door_open
		door.position = door_position

func _ease_in_out(value: float) -> float:
	return value * value * (3.0 - 2.0 * value)

func get_prompt() -> String:
	return "Enter subway station"

func interact(actor: Node) -> void:
	if actor == null or not actor is Node3D:
		return
	if station_interior == null or not is_instance_valid(station_interior):
		if is_building:
			return
		is_building = true
		_build_station_interior()
		is_building = false
	(actor as Node3D).global_position = station_interior.global_position + Vector3(11.0, 1.2, 0.0)
	if actor is CharacterBody3D:
		(actor as CharacterBody3D).velocity = Vector3.ZERO
	if actor.has_method("show_interaction_message"):
		actor.show_interaction_message(station_name + " - Platform level")

func _build_station_interior() -> void:
	station_interior = Node3D.new()
	station_interior.name = "Underground_" + station_name.replace(" ", "_")
	get_tree().current_scene.add_child(station_interior)
	station_interior.global_position = global_position + Vector3(0.0, -24.0, 0.0)
	var concrete := _material(Color("#555d63"))
	var wall_material := _material(Color("#343c43"))
	var tile_material := _material(Color("#aeb5b8"))
	var rail_material := _material(Color("#252a2d"))
	var train_material := _material(Color("#287b57"))
	_add_solid_box(station_interior, Vector3(0, -0.35, 0), Vector3(58, 0.7, 42), concrete)
	_add_solid_box(station_interior, Vector3(-29, 5, 0), Vector3(1, 10, 42), wall_material)
	_add_solid_box(station_interior, Vector3(29, 5, 0), Vector3(1, 10, 42), wall_material)
	_add_solid_box(station_interior, Vector3(0, 5, -21), Vector3(58, 10, 1), wall_material)
	_add_solid_box(station_interior, Vector3(0, 10.2, 0), Vector3(58, 0.5, 42), wall_material)
	_add_visual_box(station_interior, Vector3(0, 0.03, 0), Vector3(15, 0.08, 34), tile_material)
	for rail_x in [-4.0, 4.0]:
		_add_visual_box(station_interior, Vector3(rail_x, 0.18, 0), Vector3(0.22, 0.22, 36), rail_material)
	train_car = Node3D.new()
	train_car.name = "ScheduledSubwayTrain"
	station_interior.add_child(train_car)
	_add_visual_box(train_car, Vector3(0, 2.0, 0), Vector3(4.2, 3.8, 15), train_material)
	_add_visual_box(train_car, Vector3(0, 4.0, 0), Vector3(3.7, 0.25, 14.5), wall_material)
	for window_z in [-5.2, -1.8, 1.8, 5.2]:
		_add_visual_box(train_car, Vector3(2.13, 2.45, window_z), Vector3(0.06, 1.0, 2.4), tile_material)
	for door_center in [-3.5, 3.5]:
		for side in [-1.0, 1.0]:
			var closed_z: float = door_center + side * 0.28
			var door_panel := _add_visual_box(train_car, Vector3(2.15, 1.9, closed_z), Vector3(0.08, 2.5, 0.52), wall_material)
			train_doors.append(door_panel)
			train_door_closed_z.append(closed_z)
			train_door_direction.append(side)
	_add_visual_box(train_car, Vector3(2.18, 0.75, -7.52), Vector3(0.08, 0.32, 0.32), tile_material)
	_add_visual_box(train_car, Vector3(2.18, 0.75, 7.52), Vector3(0.08, 0.32, 0.32), tile_material)
	var station_label := Label3D.new()
	station_label.text = station_name + "\nPLATFORM 1"
	station_label.font_size = 42
	station_label.pixel_size = 0.012
	station_label.position = Vector3(0, 6.5, -17.5)
	station_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	station_interior.add_child(station_label)
	var exit_trigger := Area3D.new()
	exit_trigger.name = "StreetExit"
	exit_trigger.set_script(INTERACTABLE_SCRIPT)
	exit_trigger.set("interaction_type", "subway_exit")
	exit_trigger.set("prompt", "Return to street")
	exit_trigger.set("exit_destination", global_position + Vector3(0, 1.2, 5))
	exit_trigger.position = Vector3(11, 0.5, 15)
	exit_trigger.collision_layer = 0
	exit_trigger.collision_mask = 0
	var exit_shape := CollisionShape3D.new()
	var exit_sphere := SphereShape3D.new()
	exit_sphere.radius = 4.0
	exit_shape.shape = exit_sphere
	exit_trigger.add_child(exit_shape)
	station_interior.add_child(exit_trigger)

func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.88
	return material

func _add_solid_box(parent: Node3D, center: Vector3, dimensions: Vector3, material: Material) -> void:
	var body := StaticBody3D.new()
	body.position = center
	var visual := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	visual.mesh = mesh
	visual.material_override = material
	body.add_child(visual)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = dimensions
	collision.shape = shape
	body.add_child(collision)
	parent.add_child(body)

func _add_visual_box(parent: Node3D, center: Vector3, dimensions: Vector3, material: Material) -> MeshInstance3D:
	var visual := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	visual.mesh = mesh
	visual.position = center
	visual.material_override = material
	parent.add_child(visual)
	return visual
