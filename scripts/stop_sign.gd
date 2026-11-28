extends Node3D
class_name OverdriveStopSign

func _ready() -> void:
	add_to_group("stop_signs")
	_build_sign()

func _build_sign() -> void:
	var pole := MeshInstance3D.new()
	var pole_mesh := CylinderMesh.new()
	pole_mesh.top_radius = 0.055
	pole_mesh.bottom_radius = 0.075
	pole_mesh.height = 2.5
	pole.mesh = pole_mesh
	pole.position.y = 1.25
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color("#42494f")
	pole.material_override = metal
	add_child(pole)

	var plate := MeshInstance3D.new()
	var plate_mesh := CylinderMesh.new()
	plate_mesh.top_radius = 0.68
	plate_mesh.bottom_radius = 0.68
	plate_mesh.height = 0.12
	plate_mesh.radial_segments = 8
	plate.mesh = plate_mesh
	plate.position.y = 2.55
	plate.rotation_degrees.x = 90.0
	var red := StandardMaterial3D.new()
	red.albedo_color = Color("#c9272c")
	plate.material_override = red
	add_child(plate)

	var label := Label3D.new()
	label.text = "STOP"
	label.font_size = 48
	label.pixel_size = 0.006
	label.position = Vector3(0, 2.55, -0.09)
	label.rotation_degrees.y = 180.0
	label.modulate = Color.WHITE
	add_child(label)
