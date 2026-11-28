extends Area3D
class_name OverdriveBuildingEntry

@export var building_name := "Building"
@export var building_height := 20.0
@export var building_width := 54.0
@export var building_depth := 44.0
@export var residential := false

var interior: Node3D
var building_origin := Vector3.ZERO
var outside_position := Vector3.ZERO
var building_floors := 1
var is_generating := false

func _ready() -> void:
	add_to_group("world_interactable")
	monitoring = true
	building_origin = global_position + Vector3(0.0, -60.0, 0.0)
	outside_position = global_position + Vector3(0.0, 0.0, 3.2)
	building_floors = clampi(int(ceil(building_height / 5.0)), 1, 8)

func get_prompt() -> String:
	return "Enter " + building_name

func interact(actor: Node) -> void:
	if actor == null or not actor is Node3D:
		return
	if interior == null or not is_instance_valid(interior):
		if is_generating:
			return
		is_generating = true
		_build_interior()
		is_generating = false
	(actor as Node3D).global_position = building_origin + Vector3(0.0, 1.1, 0.0)
	if actor is CharacterBody3D:
		(actor as CharacterBody3D).velocity = Vector3.ZERO
	if actor.has_method("show_interaction_message"):
		actor.show_interaction_message(building_name + " - Ground floor")

func _build_interior() -> void:
	interior = Node3D.new()
	interior.name = "Interior_" + building_name.replace(" ", "_")
	get_tree().current_scene.add_child(interior)
	interior.global_position = building_origin
	var floor_material := _mat(Color("#777b7d"))
	var wall_material := _mat(Color("#c4c1b8"))
	var trim_material := _mat(Color("#454d55"))
	var wood_material := _mat(Color("#79563b"))
	var glass_material := _mat(Color("#6d9bad"))
	var elevator := Node3D.new()
	elevator.name = "ElevatorController"
	elevator.set_script(ELEVATOR_CONTROLLER_SCRIPT)
	elevator.set("floor_count", building_floors)
	elevator.position = Vector3(-building_width * 0.5 + 4.0, 0.0, -building_depth * 0.5 + 4.0)
	interior.add_child(elevator)
	for floor_index in range(building_floors):
		var y := float(floor_index) * 4.5
		_solid_box(interior, Vector3(0, y - 0.18, 0), Vector3(building_width, 0.36, building_depth), floor_material)
		_solid_box(interior, Vector3(0, y + 2.1, -building_depth * 0.5), Vector3(building_width, 4.2, 0.45), wall_material)
		_solid_box(interior, Vector3(-building_width * 0.5, y + 2.1, 0), Vector3(0.45, 4.2, building_depth), wall_material)
		_solid_box(interior, Vector3(building_width * 0.5, y + 2.1, 0), Vector3(0.45, 4.2, building_depth), wall_material)
		# Front wall is split to leave a visible passage into the room.
		_solid_box(interior, Vector3(-building_width * 0.34, y + 2.1, building_depth * 0.5), Vector3(building_width * 0.32, 4.2, 0.45), wall_material)
		_solid_box(interior, Vector3(building_width * 0.34, y + 2.1, building_depth * 0.5), Vector3(building_width * 0.32, 4.2, 0.45), wall_material)
		_solid_box(interior, Vector3(0, y + 4.35, 0), Vector3(building_width, 0.3, building_depth), trim_material)
		_add_floor_lighting(floor_index, y)
		_add_elevator(floor_index, y, trim_material, glass_material)
		if residential:
			_add_bed(floor_index, y, wood_material, wall_material)
			_add_residential_rooms(floor_index, y, wood_material, wall_material, glass_material)
		else:
			_add_furniture(floor_index, y, wood_material, glass_material)
	_add_trigger("InteriorExit", "exit", building_origin + Vector3(0, 1.0, building_depth * 0.5 - 3.0), outside_position, 0, building_floors)
	var sign := Label3D.new()
	sign.text = building_name.to_upper()
	sign.font_size = 36
	sign.position = Vector3(0, 3.2, -building_depth * 0.5 + 0.8)
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	interior.add_child(sign)

func _add_floor_lighting(floor_index: int, floor_y: float) -> void:
	# Interiors are generated in a separate underground space, so each floor gets its own lights.
	for x_side in [-1.0, 1.0]:
		for z_side in [-1.0, 1.0]:
			var light := OmniLight3D.new()
			light.name = "RoomLight_%d_%d_%d" % [floor_index, int(x_side), int(z_side)]
			light.position = Vector3(x_side * building_width * 0.22, floor_y + 3.65, z_side * building_depth * 0.22)
			light.light_color = Color("#ffe7c2")
			light.light_energy = 1.25
			light.omni_range = 19.0
			light.shadow_enabled = false
			interior.add_child(light)

func _add_elevator(floor_index: int, floor_y: float, metal: Material, glass: Material) -> void:
	var x := -building_width * 0.5 + 4.0
	var z := -building_depth * 0.5 + 4.0
	# A call panel is placed at every floor; one shared cabin travels through the shaft.
	_visual_box(interior, Vector3(x + 2.0, floor_y + 1.55, z + 1.5), Vector3(0.12, 1.0, 0.35), glass)
	var panel_position := building_origin + Vector3(x + 3.2, floor_y + 1.0, z + 2.7)
	var trigger := Area3D.new()
	trigger.name = "ElevatorCall_Floor_%d" % floor_index
	trigger.set_script(INTERIOR_INTERACTABLE_SCRIPT)
	trigger.set("action", "elevator")
	trigger.set("floor_index", floor_index)
	trigger.set("floor_count", building_floors)
	trigger.set("elevator_controller_path", NodePath("../ElevatorController"))
	trigger.position = panel_position - building_origin
	_add_sphere(trigger, 2.6)
	interior.add_child(trigger)

func _add_bed(floor_index: int, floor_y: float, wood: Material, fabric: Material) -> void:
	var center := Vector3(building_width * 0.22, floor_y + 0.45, building_depth * 0.18)
	_solid_box(interior, center, Vector3(5.2, 0.55, 2.6), wood)
	_visual_box(interior, center + Vector3(0, 0.36, 0), Vector3(5.0, 0.25, 2.45), fabric)
	_visual_box(interior, center + Vector3(1.8, 0.62, 0), Vector3(1.0, 0.22, 2.2), _mat(Color("#e7e0d5")))
	var bed := Area3D.new()
	bed.name = "BedInteraction_Floor_%d" % floor_index
	bed.set_script(INTERIOR_INTERACTABLE_SCRIPT)
	bed.set("action", "bed")
	bed.set("target_position", building_origin + Vector3(center.x - 2.0, floor_y + 0.8, center.z))
	bed.set("floor_index", floor_index)
	bed.position = center + Vector3(0, 0.8, 2.0)
	_add_sphere(bed, 2.8)
	interior.add_child(bed)

func _add_furniture(floor_index: int, floor_y: float, wood: Material, glass: Material) -> void:
	var desk_position := Vector3(building_width * 0.18, floor_y + 0.55, building_depth * 0.1)
	_solid_box(interior, desk_position, Vector3(5.0, 0.18, 2.0), wood)
	_visual_box(interior, desk_position + Vector3(0, 0.95, -0.55), Vector3(1.6, 1.0, 0.12), glass)
	_solid_box(interior, Vector3(8.0, floor_y + 0.5, -7.0), Vector3(5.0, 0.25, 2.0), wood)
	# Reception counter and a small waiting area make commercial floors read as workplaces.
	_solid_box(interior, Vector3(-building_width * 0.22, floor_y + 0.62, -building_depth * 0.28), Vector3(8.0, 1.25, 2.0), wood)
	for seat_index in range(3):
		var seat_x := -building_width * 0.2 + float(seat_index) * 3.0
		_solid_box(interior, Vector3(seat_x, floor_y + 0.45, building_depth * 0.28), Vector3(2.2, 0.65, 1.8), glass)
	_visual_box(interior, Vector3(0, floor_y + 1.6, -building_depth * 0.48), Vector3(5.5, 1.2, 0.08), glass)

func _add_residential_rooms(floor_index: int, floor_y: float, wood: Material, wall: Material, glass: Material) -> void:
	# Compact kitchen along the rear wall, with a counter, sink and refrigerator.
	var kitchen_z := -building_depth * 0.5 + 5.0
	_solid_box(interior, Vector3(-building_width * 0.22, floor_y + 0.55, kitchen_z), Vector3(10.0, 1.1, 2.0), wood)
	_visual_box(interior, Vector3(-building_width * 0.22, floor_y + 1.13, kitchen_z), Vector3(9.8, 0.08, 1.9), glass)
	_visual_box(interior, Vector3(-building_width * 0.37, floor_y + 1.5, kitchen_z - 0.3), Vector3(2.2, 1.8, 2.0), wall)
	_visual_box(interior, Vector3(-building_width * 0.08, floor_y + 1.05, kitchen_z), Vector3(0.8, 0.45, 0.9), _mat(Color("#a9b8bf")))
	# Bathroom enclosure and recognizable fixtures.
	var bath_x := building_width * 0.34
	var bath_z := -building_depth * 0.5 + 8.0
	_solid_box(interior, Vector3(bath_x, floor_y + 1.45, bath_z), Vector3(9.0, 2.9, 0.22), wall)
	_solid_box(interior, Vector3(bath_x + 4.4, floor_y + 1.45, bath_z + 3.2), Vector3(0.22, 2.9, 6.4), wall)
	_solid_box(interior, Vector3(bath_x, floor_y + 0.38, bath_z + 1.8), Vector3(2.4, 0.5, 2.0), glass)
	_visual_box(interior, Vector3(bath_x + 2.4, floor_y + 0.48, bath_z + 1.0), Vector3(1.1, 0.9, 1.2), _mat(Color("#f0eee8")))
	_visual_box(interior, Vector3(bath_x + 2.4, floor_y + 1.05, bath_z + 0.45), Vector3(1.0, 0.12, 0.65), glass)
	# Kitchen appliances and cabinet fronts add readable close-up silhouettes.
	var cabinet_mat := _mat(Color("#d7d0c2"))
	var appliance_mat := _mat(Color("#8d989e"))
	_solid_box(interior, Vector3(-building_width * 0.22, floor_y + 2.05, kitchen_z - 0.65), Vector3(9.8, 1.0, 0.55), cabinet_mat)
	for cabinet_index in range(4):
		var cabinet_x := -building_width * 0.22 - 3.6 + float(cabinet_index) * 2.4
		_visual_box(interior, Vector3(cabinet_x, floor_y + 2.05, kitchen_z - 0.35), Vector3(2.25, 0.88, 0.06), wood)
		_visual_box(interior, Vector3(cabinet_x + 0.82, floor_y + 2.05, kitchen_z - 0.29), Vector3(0.06, 0.20, 0.035), _mat(Color("#b8c0c5")))
	_solid_box(interior, Vector3(-building_width * 0.22 + 3.0, floor_y + 0.58, kitchen_z + 0.2), Vector3(2.0, 1.15, 1.8), appliance_mat)
	_visual_box(interior, Vector3(-building_width * 0.22 + 3.0, floor_y + 1.18, kitchen_z + 0.2), Vector3(1.85, 0.08, 1.7), _mat(Color("#272d32")))
	for burner_x in [-0.55, 0.55]:
		for burner_z in [-0.42, 0.42]:
			var burner := MeshInstance3D.new()
			var burner_mesh := CylinderMesh.new()
			burner_mesh.top_radius = 0.16
			burner_mesh.bottom_radius = 0.16
			burner_mesh.height = 0.035
			burner.mesh = burner_mesh
			burner.position = Vector3(-building_width * 0.22 + 3.0 + burner_x, floor_y + 1.25, kitchen_z + 0.2 + burner_z)
			burner.material_override = _mat(Color("#24282b"))
			interior.add_child(burner)
	# Small dining table and four chairs.
	var dining := Vector3(building_width * 0.18, floor_y + 0.78, -building_depth * 0.02)
	_solid_box(interior, dining, Vector3(3.6, 0.16, 2.4), wood)
	for chair_x in [-2.1, 2.1]:
		for chair_z in [-0.9, 0.9]:
			_solid_box(interior, dining + Vector3(chair_x, -0.30, chair_z), Vector3(0.72, 0.12, 0.72), wood)
			_solid_box(interior, dining + Vector3(chair_x, 0.20, chair_z + 0.25), Vector3(0.72, 0.75, 0.12), wood)
	# Living-room seating and a low coffee table.
	var lounge := Vector3(-building_width * 0.12, floor_y + 0.48, building_depth * 0.18)
	_solid_box(interior, lounge, Vector3(6.5, 0.75, 2.0), wood)
	_visual_box(interior, lounge + Vector3(0, 0.4, 0), Vector3(6.2, 0.18, 1.8), _mat(Color("#687d89")))
	_solid_box(interior, lounge + Vector3(0, -0.12, 3.2), Vector3(3.2, 0.18, 1.4), wood)

func _add_trigger(node_name: String, action_name: String, world_position: Vector3, destination: Vector3, floor_index: int, floor_count: int) -> void:
	var trigger := Area3D.new()
	trigger.name = node_name
	trigger.set_script(INTERIOR_INTERACTABLE_SCRIPT)
	trigger.set("action", action_name)
	trigger.set("target_position", destination)
	trigger.set("floor_index", floor_index)
	trigger.set("floor_count", floor_count)
	trigger.position = world_position - building_origin
	_add_sphere(trigger, 3.2)
	interior.add_child(trigger)

const INTERIOR_INTERACTABLE_SCRIPT := preload("res://scripts/interior_interactable.gd")
const ELEVATOR_CONTROLLER_SCRIPT := preload("res://scripts/elevator_controller.gd")

func _add_sphere(area: Area3D, radius: float) -> void:
	var collision := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = radius
	collision.shape = sphere
	area.add_child(collision)

func _solid_box(parent: Node3D, center: Vector3, dimensions: Vector3, material: Material) -> void:
	var body := StaticBody3D.new()
	body.position = center
	var visual := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	visual.mesh = mesh
	visual.material_override = material
	body.add_child(visual)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = dimensions
	collision.shape = shape
	body.add_child(collision)
	parent.add_child(body)

func _visual_box(parent: Node3D, center: Vector3, dimensions: Vector3, material: Material) -> void:
	var visual := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	visual.mesh = mesh
	visual.position = center
	visual.material_override = material
	parent.add_child(visual)

func _mat(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.82
	return material
