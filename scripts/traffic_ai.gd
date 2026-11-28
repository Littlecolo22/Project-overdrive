extends CharacterBody3D
class_name OverdriveTrafficCar

@export var cruise_speed := 9.0
@export var travel_axis := Vector3(1, 0, 0)
@export var lane_offset := 2.7

var speed := 0.0
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var body_mesh: MeshInstance3D
var braking_for_crossing := false
var stop_waits: Dictionary = {}
var completed_stops: Dictionary = {}
var impact_cooldowns: Dictionary = {}

func _ready() -> void:
	add_to_group("traffic_vehicles")
	travel_axis = travel_axis.normalized()
	rotation.y = atan2(-travel_axis.x, -travel_axis.z)
	_build_car()

func _physics_process(delta: float) -> void:
	var allowed_speed := cruise_speed
	braking_for_crossing = false
	# Keep a safe gap behind another traffic vehicle in the same lane.
	for other in get_tree().get_nodes_in_group("traffic_vehicles"):
		if other == self or not other is OverdriveTrafficCar:
			continue
		var relative: Vector3 = other.global_position - global_position
		var ahead := relative.dot(travel_axis)
		var lateral := absf(relative.cross(travel_axis).y)
		if ahead > 0.0 and ahead < 9.0 and lateral < 2.2:
			allowed_speed = minf(allowed_speed, maxf(0.0, (ahead - 3.2) * 1.2))
	# Stop completely at posted stop signs, then wait before proceeding.
	for sign_node in get_tree().get_nodes_in_group("stop_signs"):
		var sign_id := sign_node.get_instance_id()
		if completed_stops.has(sign_id):
			continue
		var sign_delta: Vector3 = sign_node.global_position - global_position
		var sign_ahead := sign_delta.dot(travel_axis)
		var sign_side := absf(sign_delta.cross(travel_axis).y)
		if sign_ahead > 0.4 and sign_ahead < 10.0 and sign_side < 3.5:
			if speed <= 0.35:
				stop_waits[sign_id] = float(stop_waits.get(sign_id, 0.0)) + delta
				if float(stop_waits[sign_id]) >= 1.8:
					completed_stops[sign_id] = true
				else:
					allowed_speed = 0.0
			else:
				allowed_speed = 0.0
			break
	# Slow near active crash scenes while emergency crews work.
	for incident in get_tree().get_nodes_in_group("road_incidents"):
		if global_position.distance_to(incident.global_position) < 22.0:
			allowed_speed = minf(allowed_speed, 2.0)
	# Yield to pedestrians entering the marked crossing area.
	for pedestrian in get_tree().get_nodes_in_group("pedestrians"):
		var relative: Vector3 = pedestrian.global_position - global_position
		var ahead := relative.dot(travel_axis)
		var lateral := absf(relative.cross(travel_axis).y)
		if ahead > -1.0 and ahead < 8.0 and lateral < 3.0:
			allowed_speed = 0.0
			braking_for_crossing = true
			break
	for signal_node in get_tree().get_nodes_in_group("traffic_signals"):
		if not signal_node is OverdriveTrafficSignal:
			continue
		var traffic_signal := signal_node as OverdriveTrafficSignal
		var to_signal := traffic_signal.global_position - global_position
		var forward_distance := to_signal.dot(travel_axis)
		var side_distance := absf(to_signal.cross(travel_axis).y)
		if forward_distance > 0.0 and forward_distance < 13.0 and side_distance < 7.0:
			if not traffic_signal.is_green_for(travel_axis):
				allowed_speed = 0.0
			break

	var braking_rate := 12.0 if braking_for_crossing or allowed_speed < speed else 5.0
	speed = move_toward(speed, allowed_speed, braking_rate * delta)
	velocity.x = travel_axis.x * speed
	velocity.z = travel_axis.z * speed
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = -0.1
	move_and_slide()
	_check_pedestrian_impacts(delta)
	if global_position.x > 1080.0:
		global_position.x = -1080.0
	elif global_position.x < -1080.0:
		global_position.x = 1080.0
	if global_position.z > 1080.0:
		global_position.z = -1080.0
	elif global_position.z < -1080.0:
		global_position.z = 1080.0


func _check_pedestrian_impacts(delta: float) -> void:
	for key in impact_cooldowns.keys():
		impact_cooldowns[key] = maxf(0.0, float(impact_cooldowns[key]) - delta)
		if float(impact_cooldowns[key]) <= 0.0:
			impact_cooldowns.erase(key)
	for pedestrian in get_tree().get_nodes_in_group("pedestrians"):
		if not pedestrian is OverdrivePedestrian:
			continue
		var pedestrian_id := pedestrian.get_instance_id()
		if impact_cooldowns.has(pedestrian_id):
			continue
		if global_position.distance_to(pedestrian.global_position) <= 2.3 and speed >= 4.5:
			pedestrian.receive_vehicle_impact(travel_axis * speed)
			impact_cooldowns[pedestrian_id] = 2.0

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
