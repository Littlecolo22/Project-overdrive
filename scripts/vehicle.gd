extends CharacterBody3D
class_name OverdriveVehicle

@export var acceleration := 16.0
@export var reverse_acceleration := 9.0
@export var max_speed := 26.0
@export var reverse_speed := 9.0
@export var steering_rate := 1.65
@export var drag := 7.0

@onready var vehicle_camera: Camera3D = $CameraPivot/SpringArm3D/Camera3D
@onready var camera_pivot: Node3D = $CameraPivot

var driver: OverdrivePlayer
var current_speed := 0.0
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var wheels: Array[MeshInstance3D] = []
var vehicle_damage := 0.0
var crash_cooldowns: Dictionary = {}
var body_paint: StandardMaterial3D

func _ready() -> void:
	add_to_group("drivable_vehicle")
	for path in ["Visual/WheelFL", "Visual/WheelFR", "Visual/WheelRL", "Visual/WheelRR"]:
		var wheel := get_node_or_null(path) as MeshInstance3D
		if wheel:
			wheels.append(wheel)
	vehicle_camera.current = false
	var paint := StandardMaterial3D.new()
	body_paint = paint
	paint.albedo_color = Color("#176b91")
	paint.metallic = 0.55
	paint.roughness = 0.28
	$Visual/Body.material_override = paint
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color("#182a38")
	glass.metallic = 0.25
	glass.roughness = 0.16
	$Visual/Cabin.material_override = glass
	var rubber := StandardMaterial3D.new()
	rubber.albedo_color = Color("#15191d")
	rubber.roughness = 0.92
	for wheel in wheels:
		wheel.material_override = rubber

func can_enter(candidate: OverdrivePlayer) -> bool:
	return driver == null and global_position.distance_to(candidate.global_position) <= 4.0

func enter(candidate: OverdrivePlayer) -> void:
	if not can_enter(candidate):
		return
	driver = candidate
	driver.set_physics_process(false)
	driver.visible = false
	driver.velocity = Vector3.ZERO
	driver.camera.current = false
	vehicle_camera.current = true
	vehicle_camera.make_current()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if not OS.has_feature("mobile") else Input.MOUSE_MODE_VISIBLE

func exit_vehicle() -> void:
	if driver == null:
		return
	var old_driver := driver
	driver = null
	old_driver.global_position = global_position + global_basis.x * 2.2 + Vector3.UP * 0.2
	old_driver.rotation.y = rotation.y
	old_driver.visible = true
	old_driver.set_physics_process(true)
	vehicle_camera.current = false
	old_driver.camera.current = true
	old_driver.camera.make_current()
	old_driver.current_vehicle = null
	current_speed = 0.0

func _physics_process(delta: float) -> void:
	if driver == null:
		if not is_on_floor():
			velocity.y -= gravity * delta
		velocity.x = move_toward(velocity.x, 0.0, drag * delta)
		velocity.z = move_toward(velocity.z, 0.0, drag * delta)
		move_and_slide()
		return

	if Input.is_action_just_pressed("interact"):
		exit_vehicle()
		return

	var steer := Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
	var throttle := Input.get_action_strength("move_forward") - Input.get_action_strength("move_back")
	if OS.has_feature("mobile"):
		steer = driver.mobile_move.x
		throttle = -driver.mobile_move.y

	if throttle > 0.0:
		current_speed = move_toward(current_speed, max_speed, acceleration * throttle * delta)
	elif throttle < 0.0:
		current_speed = move_toward(current_speed, -reverse_speed, reverse_acceleration * -throttle * delta)
	else:
		current_speed = move_toward(current_speed, 0.0, drag * delta)

	var steer_factor: float = clampf(absf(current_speed) / 5.0, 0.0, 1.0)
	rotation.y -= steer * steering_rate * steer_factor * delta * signf(current_speed if absf(current_speed) > 0.1 else 1.0)
	var forward := -global_basis.z
	velocity.x = forward.x * current_speed
	velocity.z = forward.z * current_speed
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = -0.1
	move_and_slide()
	_check_accident_collisions(delta)

	for wheel in wheels:
		wheel.rotate_x(current_speed * delta / 0.34)


func _check_accident_collisions(delta: float) -> void:
	for key in crash_cooldowns.keys():
		crash_cooldowns[key] = maxf(0.0, float(crash_cooldowns[key]) - delta)
		if float(crash_cooldowns[key]) <= 0.0:
			crash_cooldowns.erase(key)
	for pedestrian in get_tree().get_nodes_in_group("pedestrians"):
		if not pedestrian is OverdrivePedestrian:
			continue
		var distance := global_position.distance_to(pedestrian.global_position)
		if distance <= 2.5 and absf(current_speed) >= 4.5:
			pedestrian.receive_vehicle_impact(-global_basis.z * current_speed)
	for other in get_tree().get_nodes_in_group("traffic_vehicles"):
		if not other is OverdriveTrafficCar:
			continue
		var other_id := other.get_instance_id()
		if crash_cooldowns.has(other_id):
			continue
		if global_position.distance_to(other.global_position) <= 2.65:
			var relative_speed := absf(current_speed - float(other.get("speed")))
			if relative_speed >= 4.0:
				vehicle_damage = minf(100.0, vehicle_damage + relative_speed * 1.8)
				var dispatch := get_tree().get_first_node_in_group("emergency_dispatch")
				if dispatch and dispatch.has_method("report_accident"):
					dispatch.report_accident(global_position, vehicle_damage >= 45.0)
				current_speed *= -0.18
				crash_cooldowns[other_id] = 1.25
				if body_paint:
					body_paint.albedo_color = Color("#176b91").lerp(Color("#34383b"), vehicle_damage / 130.0)
				if driver and driver.has_method("show_interaction_message"):
					driver.show_interaction_message("Vehicle collision | Damage: %d%%" % int(vehicle_damage))

func look_around(delta: Vector2) -> void:
	camera_pivot.rotate_y(-delta.x * 0.003)
	camera_pivot.rotation.x = clamp(camera_pivot.rotation.x - delta.y * 0.003, deg_to_rad(-25), deg_to_rad(25))
