extends Node3D
class_name OverdriveTrafficSignal

@export var green_axis := "x"
@export var phase_seconds := 12.0

var phase_time := 0.0
var green_for_x := true
var red_lamps: Array[MeshInstance3D] = []
var green_lamps: Array[MeshInstance3D] = []

func _ready() -> void:
	add_to_group("traffic_signals")
	_build_signal(Vector3(-4.8, 0.0, -4.8), true)
	_build_signal(Vector3(4.8, 0.0, 4.8), false)
	_update_lamps()

func _process(delta: float) -> void:
	phase_time += delta
	if phase_time >= phase_seconds:
		phase_time = 0.0
		green_for_x = not green_for_x
		_update_lamps()

func is_green_for(direction: Vector3) -> bool:
	var travels_x := absf(direction.x) > absf(direction.z)
	return travels_x == green_for_x

func _build_signal(offset: Vector3, face_x_traffic: bool) -> void:
	var pole := MeshInstance3D.new()
	var pole_mesh := CylinderMesh.new()
	pole_mesh.top_radius = 0.09
	pole_mesh.bottom_radius = 0.12
	pole_mesh.height = 5.2
	pole.mesh = pole_mesh
	pole.position = offset + Vector3(0, 2.6, 0)
	pole.material_override = _material(Color("#343b42"))
	add_child(pole)

	var housing := MeshInstance3D.new()
	var housing_mesh := BoxMesh.new()
	housing_mesh.size = Vector3(0.62, 1.75, 0.42)
	housing.mesh = housing_mesh
	housing.position = offset + Vector3(0, 5.55, 0)
	housing.material_override = _material(Color("#171c22"))
	add_child(housing)

	for i in range(3):
		var lamp := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.19
		sphere.height = 0.38
		lamp.mesh = sphere
		lamp.position = offset + Vector3(0, 6.15 - float(i) * 0.58, 0.24)
		add_child(lamp)
		if i == 0:
			red_lamps.append(lamp)
		elif i == 2:
			green_lamps.append(lamp)
		else:
			lamp.material_override = _material(Color("#d99b2b"))

func _update_lamps() -> void:
	for lamp in red_lamps:
		lamp.material_override = _material(Color("#f02d32") if not green_for_x else Color("#542326"))
	for lamp in green_lamps:
		lamp.material_override = _material(Color("#27d66b") if green_for_x else Color("#204b32"))

func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 0.8
	return material
