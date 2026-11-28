extends Node3D
## Procedural office showcase inspired by the user's Maya's Office reference.
## Built from native Godot meshes so it ships with the project and needs no external assets.

const MAT_WALL := Color("#d5d0c5")
const MAT_FLOOR := Color("#343b43")
const MAT_WOOD := Color("#76543b")
const MAT_METAL := Color("#303b45")
const MAT_GLASS := Color("#6c9eb2")
const OFFICE_WORKER_SCRIPT := preload("res://scripts/office_worker.gd")
const OFFICE_STATION_SCRIPT := preload("res://scripts/office_station.gd")
const MAT_SCREEN := Color("#102c3b")

func _ready() -> void:
	_build_room()
	_build_workstations()
	_build_lounge()
	_build_meeting_area()
	_build_lighting()
	_spawn_office_workers()

func _box(parent: Node3D, label: String, size: Vector3, at: Vector3, tint: Color, roughness := 0.78) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = label
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.position = at
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = roughness
	node.material_override = material
	parent.add_child(node)
	return node

func _cylinder(parent: Node3D, label: String, radius: float, height: float, at: Vector3, tint: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = label
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	node.mesh = mesh
	node.position = at
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	node.material_override = material
	parent.add_child(node)
	return node

func _build_room() -> void:
	_box(self, "Polished concrete floor", Vector3(18, 0.25, 14), Vector3(0, -0.14, 0), MAT_FLOOR)
	_box(self, "Rear wall", Vector3(18, 4.2, 0.25), Vector3(0, 2, -7), MAT_WALL)
	_box(self, "Left wall", Vector3(0.25, 4.2, 14), Vector3(-9, 2, 0), MAT_WALL)
	_box(self, "Right wall", Vector3(0.25, 4.2, 14), Vector3(9, 2, 0), MAT_WALL)
	_box(self, "Ceiling beam", Vector3(18, 0.25, 14), Vector3(0, 4.15, 0), Color("#454e57"))
	# Front is intentionally open, making the room readable from the street/camera.
	for x in [-5.8, -2.0, 2.0, 5.8]:
		_box(self, "Tall window", Vector3(3.2, 2.5, 0.07), Vector3(x, 2.45, -6.82), MAT_GLASS, 0.22)
		_box(self, "Window mullion", Vector3(0.055, 2.5, 0.09), Vector3(x, 2.45, -6.75), Color("#d9e1e4"))
	_box(self, "Feature wall", Vector3(7.0, 2.3, 0.12), Vector3(0, 2.7, -6.65), Color("#263c4b"))
	_box(self, "Company display", Vector3(4.4, 0.8, 0.08), Vector3(0, 3.05, -6.55), Color("#132c3b"))
	_box(self, "Display glow", Vector3(3.9, 0.035, 0.025), Vector3(0, 2.62, -6.48), Color("#58c6df"))

func _build_workstations() -> void:
	for side in [-1.0, 1.0]:
		for row in range(2):
			var x: float = side * 4.4
			var z := 1.6 - float(row) * 4.0
			var desk := Node3D.new()
			desk.name = "Workstation_%s_%s" % [str(side), str(row)]
			desk.position = Vector3(x, 0, z)
			add_child(desk)
			_box(desk, "Oak desktop", Vector3(3.2, 0.14, 1.35), Vector3(0, 1.05, 0), MAT_WOOD)
			for leg_x in [-1.35, 1.35]:
				for leg_z in [-0.5, 0.5]:
					_box(desk, "Steel desk leg", Vector3(0.09, 1.0, 0.09), Vector3(leg_x, 0.5, leg_z), MAT_METAL)
			_box(desk, "Monitor housing", Vector3(1.15, 0.76, 0.09), Vector3(0, 1.58, -0.32), MAT_METAL)
			_box(desk, "Live monitor", Vector3(1.04, 0.63, 0.025), Vector3(0, 1.59, -0.265), MAT_SCREEN, 0.25)
			_add_computer_station(desk, "Workstation %s-%s" % [str(side), str(row)])
			_box(desk, "Keyboard", Vector3(0.78, 0.035, 0.26), Vector3(0, 1.16, 0.35), Color("#aeb8bf"))
			_box(desk, "Monitor stand", Vector3(0.12, 0.3, 0.12), Vector3(0, 1.18, -0.32), MAT_METAL)
			_cylinder(desk, "Chair base", 0.42, 0.08, Vector3(0, 0.48, 1.25), MAT_METAL)
			_cylinder(desk, "Chair column", 0.09, 0.55, Vector3(0, 0.75, 1.25), MAT_METAL)
			_box(desk, "Chair seat", Vector3(0.9, 0.18, 0.85), Vector3(0, 1.08, 1.25), Color("#344e61"))
			_box(desk, "Chair back", Vector3(0.9, 1.0, 0.16), Vector3(0, 1.62, 1.62), Color("#344e61"))
			_box(desk, "Desk task light", Vector3(0.12, 0.5, 0.12), Vector3(1.15, 1.36, -0.3), Color("#c5a76a"))

func _build_lounge() -> void:
	_box(self, "Lounge rug", Vector3(5.0, 0.035, 2.8), Vector3(0, 0.02, 4.5), Color("#52616b"))
	_box(self, "Sofa base", Vector3(3.8, 0.55, 1.05), Vector3(0, 0.42, 4.3), Color("#536b78"))
	_box(self, "Sofa back", Vector3(3.8, 1.0, 0.25), Vector3(0, 1.05, 4.75), Color("#536b78"))
	for x in [-1.25, 0, 1.25]:
		_box(self, "Sofa cushion", Vector3(1.15, 0.16, 0.8), Vector3(x, 0.78, 4.28), Color("#718995"))
	_box(self, "Coffee table", Vector3(2.4, 0.12, 0.9), Vector3(0, 0.55, 2.9), MAT_WOOD)
	for x in [-0.95, 0.95]:
		_box(self, "Coffee table leg", Vector3(0.08, 0.52, 0.08), Vector3(x, 0.27, 2.9), MAT_METAL)
	_cylinder(self, "Planter", 0.42, 0.65, Vector3(7.3, 0.33, 5.3), Color("#8a654a"))
	for i in range(5):
		var leaf := _cylinder(self, "Plant stem", 0.09, 1.65, Vector3(7.3 + sin(float(i) * 1.25) * 0.35, 1.35, 5.3 + cos(float(i) * 1.25) * 0.25), Color("#477c5a"))
		leaf.rotation_degrees.z = float(i - 2) * 12.0

func _build_lighting() -> void:
	var light := OmniLight3D.new()
	light.name = "Warm office key light"
	light.position = Vector3(0, 3.7, 1)
	light.light_color = Color("#ffe4bd")
	light.light_energy = 2.0
	light.omni_range = 18
	add_child(light)
	for x in [-5.5, 0.0, 5.5]:
		var strip := _box(self, "Ceiling light diffuser", Vector3(2.5, 0.035, 0.22), Vector3(x, 3.98, -1), Color("#fff0d3"))
		var glow := StandardMaterial3D.new()
		glow.albedo_color = Color("#fff0d3")
		glow.emission_enabled = true
		glow.emission = Color("#fff0d3")
		glow.emission_energy_multiplier = 1.2
		strip.material_override = glow


func _add_computer_station(desk: Node3D, label: String) -> void:
	var station := Area3D.new()
	station.name = "Interactive_" + label.replace(" ", "_")
	station.set_script(OFFICE_STATION_SCRIPT)
	station.set("station_type", "computer")
	station.set("station_name", label)
	station.position = Vector3(0, 1.55, -0.32)
	var visual := Node3D.new()
	visual.name = "Visual"
	station.add_child(visual)
	var screen := MeshInstance3D.new()
	screen.name = "Screen"
	var mesh := BoxMesh.new()
	mesh.size = Vector3(1.04, 0.63, 0.03)
	screen.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = MAT_SCREEN
	screen.material_override = material
	visual.add_child(screen)
	var collision := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.85
	collision.shape = shape
	station.add_child(collision)
	desk.add_child(station)

func _build_meeting_area() -> void:
	var room := Node3D.new()
	room.name = "ExecutiveMeetingArea"
	room.position = Vector3(0, 0, -0.8)
	add_child(room)
	_box(room, "Meeting table", Vector3(4.8, 0.16, 2.0), Vector3(0, 0.82, 0), MAT_WOOD)
	for x in [-2.0, 2.0]:
		for z in [-0.65, 0.65]:
			_box(room, "Table support", Vector3(0.12, 0.78, 0.12), Vector3(x, 0.4, z), MAT_METAL)
	for x in [-2.4, -1.2, 0.0, 1.2, 2.4]:
		for z in [-1.75, 1.75]:
			_box(room, "Meeting chair seat", Vector3(0.82, 0.18, 0.78), Vector3(x, 0.55, z), Color("#344e61"))
			_box(room, "Meeting chair back", Vector3(0.82, 0.85, 0.14), Vector3(x, 0.98, z + (0.34 if z > 0 else -0.34)), Color("#344e61"))
	_box(room, "Conference display", Vector3(2.8, 1.55, 0.12), Vector3(0, 2.35, -3.2), Color("#1b303d"))
	var meeting := Area3D.new()
	meeting.name = "MeetingStartPoint"
	meeting.set_script(OFFICE_STATION_SCRIPT)
	meeting.set("station_type", "meeting")
	meeting.set("station_name", "Executive conference")
	meeting.position = Vector3(0, 0.8, 0)
	var collision := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 1.4
	collision.shape = shape
	meeting.add_child(collision)
	room.add_child(meeting)

func _spawn_office_workers() -> void:
	var roster := [
		{"name": "Maya", "role": "Manager", "position": Vector3(-4.4, 0, 3.0), "mode": "seated"},
		{"name": "Jordan", "role": "Designer", "position": Vector3(4.4, 0, 3.0), "mode": "seated"},
		{"name": "Alex", "role": "Coordinator", "position": Vector3(0, 0, -3.0), "mode": "roaming"}
	]
	for details in roster:
		var worker := CharacterBody3D.new()
		worker.name = "OfficeWorker_" + str(details.name)
		worker.set_script(OFFICE_WORKER_SCRIPT)
		worker.set("display_name", details.name)
		worker.set("role", details.role)
		worker.set("work_mode", details.mode)
		worker.position = details.position
		add_child(worker)
