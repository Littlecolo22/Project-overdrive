extends CharacterBody3D
class_name OverdrivePedestrian

@export var walk_speed := 1.35
@export var patrol_distance := 12.0
@export var patrol_axis := Vector3(1, 0, 0)

const CHARACTER_ROOT := "res://assets/characters/maya_office/models/"
const FEMALE_MODELS := ["Female_Adult_01.glb", "Female_Adult_03.glb"]
const MALE_MODELS := ["Male_Adult_01.glb", "Male_Adult_03.glb"]

var origin := Vector3.ZERO
var normalized_axis := Vector3.RIGHT
var direction := 1.0
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var visual_root: Node3D
var collision_shape: CollisionShape3D
var is_down := false
var is_fatal := false
var down_timer := 0.0
var impact_direction := Vector3.ZERO

func _ready() -> void:
	add_to_group("pedestrians")
	origin = global_position
	normalized_axis = patrol_axis.normalized()
	rotation.y = atan2(-normalized_axis.x, -normalized_axis.z)
	_build_person()

func _physics_process(delta: float) -> void:
	if is_down:
		down_timer += delta
		if is_fatal and down_timer >= 5.0 and visual_root.visible:
			visual_root.visible = false
		if down_timer >= (24.0 if is_fatal else 5.0):
			_recover_or_respawn()
		return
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

func receive_vehicle_impact(impact_velocity: Vector3) -> void:
	if is_down:
		return
	var impact_speed := impact_velocity.length()
	if impact_speed < 4.5:
		return
	is_down = true
	is_fatal = impact_speed >= 12.0
	down_timer = 0.0
	impact_direction = impact_velocity.normalized()
	var dispatch := get_tree().get_first_node_in_group("emergency_dispatch")
	if dispatch and dispatch.has_method("report_accident"):
		dispatch.report_accident(global_position, is_fatal)
	remove_from_group("pedestrians")
	velocity = Vector3.ZERO
	if collision_shape:
		collision_shape.set_deferred("disabled", true)
	set_physics_process(true)
	var local_direction := global_basis.inverse() * impact_direction
	var fall_sign := -1.0 if local_direction.x >= 0.0 else 1.0
	var fall := create_tween()
	fall.set_parallel(true)
	fall.tween_property(visual_root, "rotation:z", fall_sign * 1.42, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	fall.tween_property(visual_root, "position:y", -0.38, 0.32)
	if is_fatal:
		print("Pedestrian entered fatal accident state (non-graphic simulation)")
	else:
		print("Pedestrian knocked down; recovery sequence started")

func _recover_or_respawn() -> void:
	is_down = false
	is_fatal = false
	down_timer = 0.0
	global_position = origin
	velocity = Vector3.ZERO
	visual_root.visible = true
	visual_root.rotation = Vector3.ZERO
	visual_root.position = Vector3.ZERO
	if collision_shape:
		collision_shape.set_deferred("disabled", false)
	if not is_in_group("pedestrians"):
		add_to_group("pedestrians")

func _build_person() -> void:
	visual_root = Node3D.new()
	visual_root.name = "PedestrianVisual"
	add_child(visual_root)
	var female := randf() < 0.48
	var choices: Array = FEMALE_MODELS if female else MALE_MODELS
	var model_file: String = String(choices[randi() % choices.size()])
	var model_resource := load(CHARACTER_ROOT + model_file)
	if model_resource is PackedScene:
		var model := (model_resource as PackedScene).instantiate()
		model.name = "MayaOfficePedestrian_" + model_file.get_basename()
		visual_root.add_child(model)
	else:
		push_warning("Maya's Office pedestrian model could not be loaded: " + model_file)
		var fallback := MeshInstance3D.new()
		var fallback_mesh := CapsuleMesh.new()
		fallback_mesh.radius = 0.28
		fallback_mesh.height = 1.0
		fallback.mesh = fallback_mesh
		fallback.position.y = 0.9
		visual_root.add_child(fallback)
	collision_shape = CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.28
	shape.height = 1.8
	collision_shape.shape = shape
	collision_shape.position.y = 0.9
	add_child(collision_shape)
