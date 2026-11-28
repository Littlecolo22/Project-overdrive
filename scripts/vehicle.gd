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
var _car_detail_root: Node3D

func _ready() -> void:
	add_to_group("drivable_vehicle")
	for path in ["Visual/WheelFL", "Visual/WheelFR", "Visual/WheelRL", "Visual/WheelRR"]:
		var wheel := get_node_or_null(path) as MeshInstance3D
		if wheel:
			wheels.append(wheel)
	vehicle_camera.current = false
	var paint := StandardMaterial3D.new()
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
	_build_car_details(paint, glass, rubber)

func _build_car_details(paint: Material, glass: Material, rubber: Material) -> void:
	_car_detail_root = Node3D.new()
	_car_detail_root.name = "GeneratedCarDetails"
	$Visual.add_child(_car_detail_root)
	var chrome := StandardMaterial3D.new()
	chrome.albedo_color = Color("#aeb8c1")
	chrome.metallic = 0.75
	chrome.roughness = 0.22
	var headlight := StandardMaterial3D.new()
	headlight.albedo_color = Color("#f4e8c2")
	headlight.emission_enabled = true
	headlight.emission = Color("#e8dba7")
	headlight.emission_energy_multiplier = 0.55
	var tail := StandardMaterial3D.new()
	tail.albedo_color = Color("#a83232")
	tail.emission_enabled = true
	tail.emission = Color("#a81f22")
	tail.emission_energy_multiplier = 0.45
	_add_box_detail("FrontBumper",Vector3(0,0.48,-2.13),Vector3(2.04,0.24,0.20),chrome)
	_add_box_detail("RearBumper",Vector3(0,0.48,2.13),Vector3(2.04,0.24,0.20),chrome)
	_add_box_detail("Grille",Vector3(0,0.72,-2.12),Vector3(0.82,0.22,0.06),rubber)
	for side in [-1.0,1.0]:
		_add_box_detail("Headlamp",Vector3(side*0.72,0.83,-2.10),Vector3(0.42,0.22,0.08),headlight)
		_add_box_detail("TailLamp",Vector3(side*0.76,0.82,2.10),Vector3(0.32,0.24,0.08),tail)
		_add_box_detail("Mirror",Vector3(side*1.08,1.26,-0.72),Vector3(0.24,0.15,0.28),paint)
		_add_box_detail("DoorHandle",Vector3(side*1.015,0.98,-0.10),Vector3(0.06,0.08,0.24),chrome)
		_add_box_detail("SideGlassFront",Vector3(side*0.83,1.36,-0.40),Vector3(0.05,0.40,0.78),glass)
		_add_box_detail("SideGlassRear",Vector3(side*0.83,1.36,0.70),Vector3(0.05,0.40,0.58),glass)
		var hub:=MeshInstance3D.new()
		var hubmesh:=CylinderMesh.new()
		hubmesh.top_radius=0.17
		hubmesh.bottom_radius=0.17
		hubmesh.height=0.04
		hub.mesh=hubmesh
		hub.rotation.z=deg_to_rad(90)
		hub.position=Vector3(side*1.14,0.36,-1.35)
		hub.material_override=chrome
		_car_detail_root.add_child(hub)
		var hubrear:=MeshInstance3D.new()
		hubrear.mesh=hubmesh
		hubrear.rotation.z=deg_to_rad(90)
		hubrear.position=Vector3(side*1.14,0.36,1.35)
		hubrear.material_override=chrome
		_car_detail_root.add_child(hubrear)
	_add_box_detail("Windshield",Vector3(0,1.40,-0.82),Vector3(1.42,0.46,0.06),glass)
	_add_box_detail("RearWindow",Vector3(0,1.40,1.26),Vector3(1.36,0.42,0.06),glass)
	_add_box_detail("Hood",Vector3(0,0.98,-1.40),Vector3(1.76,0.07,1.18),paint)
	_add_box_detail("Roof",Vector3(0,1.72,0.24),Vector3(1.66,0.10,1.36),paint)
	_add_box_detail("RoofRackCrossbar",Vector3(0,1.81,0.18),Vector3(1.40,0.05,0.08),chrome)
	# Original exterior finishing pieces: lower side skirts, indicators, plates and exhausts.
	_add_box_detail("FrontLowerValance",Vector3(0,0.34,-2.12),Vector3(1.72,0.12,0.12),rubber)
	_add_box_detail("RearLowerValance",Vector3(0,0.34,2.12),Vector3(1.72,0.12,0.12),rubber)
	_add_box_detail("FrontLicensePlate",Vector3(0,0.55,-2.245),Vector3(0.48,0.15,0.025),chrome)
	_add_box_detail("RearLicensePlate",Vector3(0,0.55,2.245),Vector3(0.48,0.15,0.025),chrome)
	for side in [-1.0,1.0]:
		_add_box_detail("SideSkirt",Vector3(side*1.04,0.40,0.05),Vector3(0.12,0.16,2.05),rubber)
		_add_box_detail("FrontTurnSignal",Vector3(side*0.91,0.76,-2.105),Vector3(0.13,0.09,0.045),headlight)
		_add_box_detail("RearReflector",Vector3(side*0.91,0.48,2.105),Vector3(0.14,0.08,0.045),tail)
		_add_box_detail("WheelArchFront",Vector3(side*1.12,0.48,-1.35),Vector3(0.07,0.48,0.90),rubber)
		_add_box_detail("WheelArchRear",Vector3(side*1.12,0.48,1.35),Vector3(0.07,0.48,0.90),rubber)
	_add_box_detail("ExhaustTipLeft",Vector3(-0.62,0.34,2.22),Vector3(0.18,0.10,0.12),chrome)
	_add_box_detail("ExhaustTipRight",Vector3(0.62,0.34,2.22),Vector3(0.18,0.10,0.12),chrome)
	_add_box_detail("WiperLeft",Vector3(-0.34,1.18,-1.06),Vector3(0.58,0.025,0.045),rubber)
	_add_box_detail("WiperRight",Vector3(0.34,1.18,-1.06),Vector3(0.58,0.025,0.045),rubber)
	# Cabin pieces remain visible through the generated glass from close camera views.
	var cabin := StandardMaterial3D.new()
	cabin.albedo_color = Color("#252b31")
	cabin.roughness = 0.82
	var seat_material := StandardMaterial3D.new()
	seat_material.albedo_color = Color("#343b42")
	seat_material.roughness = 0.9
	_add_box_detail("Dashboard",Vector3(0,1.12,-0.72),Vector3(1.48,0.22,0.34),cabin)
	_add_box_detail("CenterConsole",Vector3(0,0.82,-0.05),Vector3(0.30,0.24,0.82),cabin)
	_add_box_detail("InstrumentCluster",Vector3(0,1.26,-0.88),Vector3(0.48,0.12,0.08),chrome)
	_add_box_detail("FrontSeatLeft",Vector3(-0.43,0.92,0.04),Vector3(0.48,0.68,0.54),seat_material)
	_add_box_detail("FrontSeatRight",Vector3(0.43,0.92,0.04),Vector3(0.48,0.68,0.54),seat_material)
	_add_box_detail("RearBench",Vector3(0,0.88,1.05),Vector3(1.18,0.42,0.42),seat_material)
	_add_box_detail("RearViewMirror",Vector3(0,1.62,-0.86),Vector3(0.28,0.07,0.08),chrome)
	var steering := MeshInstance3D.new()
	steering.name = "SteeringWheel"
	var steering_mesh := TorusMesh.new()
	steering_mesh.inner_radius = 0.13
	steering_mesh.outer_radius = 0.17
	steering.mesh = steering_mesh
	steering.position = Vector3(-0.43,1.28,-0.56)
	steering.rotation.x = deg_to_rad(68.0)
	steering.material_override = rubber
	_car_detail_root.add_child(steering)

func _add_box_detail(detail_name: String, local_position: Vector3, dimensions: Vector3, material: Material) -> void:
	var mesh_instance:=MeshInstance3D.new()
	mesh_instance.name=detail_name
	var box:=BoxMesh.new()
	box.size=dimensions
	mesh_instance.mesh=box
	mesh_instance.position=local_position
	mesh_instance.material_override=material
	_car_detail_root.add_child(mesh_instance)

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

	for wheel in wheels:
		wheel.rotate_x(current_speed * delta / 0.34)

func look_around(delta: Vector2) -> void:
	camera_pivot.rotate_y(-delta.x * 0.003)
	camera_pivot.rotation.x = clamp(camera_pivot.rotation.x - delta.y * 0.003, deg_to_rad(-25), deg_to_rad(25))
