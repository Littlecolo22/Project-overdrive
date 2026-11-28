extends Area3D
class_name OverdriveMissionCheckpoint

var completed := false
var status_label: Label
var pulse_time := 0.0
@onready var marker: MeshInstance3D = $Marker

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	var layer := CanvasLayer.new()
	layer.name = "MissionHUD"
	add_child(layer)
	var checkpoint_material := StandardMaterial3D.new()
	checkpoint_material.albedo_color = Color("#35dc83")
	checkpoint_material.emission_enabled = true
	checkpoint_material.emission = Color("#1caa62")
	checkpoint_material.emission_energy_multiplier = 1.1
	marker.material_override = checkpoint_material
	status_label = Label.new()
	status_label.position = Vector2(18, 54)
	status_label.text = "FIRST DRIVE  |  Reach the green checkpoint"
	status_label.add_theme_font_size_override("font_size", 18)
	status_label.add_theme_color_override("font_color", Color("#a8f0bb"))
	layer.add_child(status_label)

func _process(delta: float) -> void:
	if not completed:
		pulse_time += delta
		marker.scale = Vector3.ONE * (1.0 + sin(pulse_time * 2.2) * 0.035)

func _on_body_entered(body: Node3D) -> void:
	if completed or not (body is OverdriveVehicle):
		return
	completed = true
	status_label.text = "MISSION COMPLETE  |  FIRST DRIVE"
	status_label.add_theme_color_override("font_color", Color("#ffe28a"))
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#f0c75e")
	material.emission_enabled = true
	material.emission = Color("#f0c75e")
	material.emission_energy_multiplier = 1.4
	marker.material_override = material
