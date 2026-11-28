extends CharacterBody3D
class_name OverdrivePedestrian

@export var walk_speed := 1.35
@export var patrol_distance := 12.0
@export var patrol_axis := Vector3(1, 0, 0)

var origin := Vector3.ZERO
var normalized_axis := Vector3.RIGHT
var direction := 1.0
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

func _ready() -> void:
	add_to_group("pedestrians")
	origin = global_position
	normalized_axis = patrol_axis.normalized()
	rotation.y = atan2(-normalized_axis.x, -normalized_axis.z)
	_build_person()

func _physics_process(delta: float) -> void:
	var travelled := (global_position - origin).dot(normalized_axis)
	if absf(travelled) >= patrol_distance:
		direction *= -1.0
		rotation.y = atan2(-normalized_axis.x * direction, -normalized_axis.z * direction)
	velocity.x = normalized_axis.x * direction * walk_speed
	velocity.z = normalized_axis.z * direction * walk_speed
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = -0.1
	move_and_slide()

func _build_person() -> void:
	var shirt := StandardMaterial3D.new()
	shirt.albedo_color = [Color("#547b9a"), Color("#8b5c48"), Color("#657b55"), Color("#765d88")][randi() % 4]
	var torso := MeshInstance3D.new()
	var torso_mesh := CapsuleMesh.new()
	torso_mesh.radius = 0.28
	torso_mesh.height = 1.0
	torso.mesh = torso_mesh
	torso.position.y = 0.95
	torso.material_override = shirt
	add_child(torso)
	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.19
	head_mesh.height = 0.38
	head.mesh = head_mesh
	head.position.y = 1.62
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color("#bd8c6b")
	head.material_override = skin
	add_child(head)
	var collision := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.28
	shape.height = 1.8
	collision.shape = shape
	collision.position.y = 0.9
	add_child(collision)
