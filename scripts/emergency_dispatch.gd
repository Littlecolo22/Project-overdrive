extends Node3D
class_name OverdriveEmergencyDispatch

var dispatch_cooldown := 0.0
var incidents: Array[Node3D] = []
var flash_clock := 0.0
var flash_on := false

func _ready() -> void:
	add_to_group("emergency_dispatch")

func _process(delta: float) -> void:
	flash_clock += delta
	if flash_clock >= 0.32:
		flash_clock = 0.0
		flash_on = not flash_on
		for incident in incidents:
			if not is_instance_valid(incident):
				continue
			for light in incident.get_children():
				if light is OmniLight3D:
					light.light_energy = 2.2 if flash_on else 0.12

func report_accident(location: Vector3, fatal: bool) -> void:
	if dispatch_cooldown > 0.0:
		return
	dispatch_cooldown = 5.0
	var incident := Node3D.new()
	incident.name = "RoadIncident"
	incident.position = location
	incident.add_to_group("road_incidents")
	add_child(incident)
	incidents.append(incident)
	_build_cones(incident)
	var severity := "SERIOUS ACCIDENT" if fatal else "TRAFFIC COLLISION"
	print("Emergency dispatch: ", severity)
	_dispatch_vehicle(incident, "POLICE", Color("#245da8"), Vector3(-4.0, 0.0, 0.0), 1.0)
	_dispatch_vehicle(incident, "AMBULANCE", Color("#e7e9e8"), Vector3(4.0, 0.0, 0.0), 2.0 if fatal else 4.0)
	var cleanup := get_tree().create_timer(42.0)
	cleanup.timeout.connect(func():
		if is_instance_valid(incident):
			incidents.erase(incident)
			incident.queue_free()
	)

func _physics_process(delta: float) -> void:
	dispatch_cooldown = maxf(0.0, dispatch_cooldown - delta)

func _dispatch_vehicle(parent: Node3D, label: String, tint: Color, park_offset: Vector3, delay: float) -> void:
	var responder := Node3D.new()
	responder.name = label + "ResponseUnit"
	var start := parent.position + Vector3(0.0, 0.0, 42.0 + delay * 8.0)
	var finish := parent.position + park_offset + Vector3(0.0, 0.0, 7.0)
	responder.position = start
	parent.add_child(responder)
	var body := MeshInstance3D.new()
	var body_mesh := BoxMesh.new()
	body_mesh.size = Vector3(2.15, 0.9, 4.8)
	body.mesh = body_mesh
	body.position.y = 0.72
	var paint := StandardMaterial3D.new()
	paint.albedo_color = tint
	body.material_override = paint
	responder.add_child(body)
	var cabin := MeshInstance3D.new()
	var cabin_mesh := BoxMesh.new()
	cabin_mesh.size = Vector3(1.7, 0.7, 2.0)
	cabin.mesh = cabin_mesh
	cabin.position = Vector3(0.0, 1.45, -0.15)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color("#1c303c")
	cabin.material_override = glass
	responder.add_child(cabin)
	for side in [-1.0, 1.0]:
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(side * 0.48, 1.95, -0.15)
		lamp.light_color = Color("#287dff") if (label == "POLICE" and side < 0.0) else Color("#ff3030")
		lamp.omni_range = 9.0
		lamp.light_energy = 0.12
		responder.add_child(lamp)
	var title := Label3D.new()
	title.text = label
	title.font_size = 28
	title.pixel_size = 0.012
	title.position.y = 2.4
	responder.add_child(title)
	var travel := create_tween()
	travel.tween_interval(delay)
	travel.tween_property(responder, "position", finish, 5.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	travel.tween_interval(28.0)
	travel.tween_property(responder, "position", start, 4.0)
	travel.tween_callback(responder.queue_free)

func _build_cones(parent: Node3D) -> void:
	var cone_material := StandardMaterial3D.new()
	cone_material.albedo_color = Color("#f07828")
	for index in range(6):
		var cone := MeshInstance3D.new()
		var cone_mesh := CylinderMesh.new()
		cone_mesh.top_radius = 0.04
		cone_mesh.bottom_radius = 0.28
		cone_mesh.height = 0.72
		cone.mesh = cone_mesh
		cone.position = Vector3(-7.5 + float(index) * 3.0, 0.38, 4.0)
		cone.material_override = cone_material
		parent.add_child(cone)
