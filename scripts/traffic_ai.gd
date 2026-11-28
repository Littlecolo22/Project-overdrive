extends CharacterBody3D
class_name OverdriveTrafficCar

@export var cruise_speed := 9.0
@export var travel_axis := Vector3(1, 0, 0)
@export var lane_offset := 2.7

var speed := 0.0
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var body_mesh: MeshInstance3D

func _ready() -> void:
	add_to_group("traffic_vehicles")
	travel_axis = travel_axis.normalized()
	rotation.y = atan2(-travel_axis.x, -travel_axis.z)
	_build_car()

func _physics_process(delta: float) -> void:
	var allowed_speed := cruise_speed
	for signal_node in get_tree().get_nodes_in_group("traffic_signals"):
		if not signal_node is OverdriveTrafficSignal:
			continue
		var signal := signal_node as OverdriveTrafficSignal
		var to_signal := signal.global_position - global_position
		var forward_distance := to_signal.dot(travel_axis)
		var side_distance := absf(to_signal.cross(travel_axis).y)
		if forward_distance > 0.0 and forward_distance < 13.0 and side_distance < 7.0:
			if not signal.is_green_for(travel_axis):
				allowed_speed = 0.0
			break

	speed = move_toward(speed, allowed_speed, 5.0 * delta)
	velocity.x = travel_axis.x * speed
	velocity.z = travel_axis.z * speed
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = -0.1
	move_and_slide()
	if global_position.x > 1080.0:
		global_position.x = -1080.0
	elif global_position.x < -1080.0:
		global_position.x = 1080.0
	if global_position.z > 1080.0:
		global_position.z = -1080.0
	elif global_position.z < -1080.0:
		global_position.z = 1080.0

func _build_car() -> void:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = [Color("#c94c43"), Color("#d9dce0"), Color("#d2a83f"), Color("#3c7194")][randi() % 4]
	var body := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(2.0, 0.72, 4.0)
	body.mesh = box
	body.position.y = 0.72
	body.material_override = paint
	add_child(body)
	var cabin := MeshInstance3D.new()
	var cabin_mesh := BoxMesh.new()
	cabin_mesh.size = Vector3(1.65, 0.72, 1.9)
	cabin.mesh = cabin_mesh
	cabin.position = Vector3(0, 1.38, -0.15)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color("#1b303d")
	glass.metallic = 0.25
	cabin.material_override = glass
	add_child(cabin)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.0, 1.4, 4.0)
	collision.shape = shape
	collision.position.y = 0.8
	add_child(collision)
