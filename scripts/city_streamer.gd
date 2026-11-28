extends Node3D
class_name OverdriveCityStreamer

@export var chunk_size := 512.0
@export var world_half_extent := 14000.0
@export_range(1, 4, 1) var load_radius := 1

var focus: Node3D
var loaded_chunks: Dictionary = {}
var last_center := Vector2i(999999, 999999)

func set_focus(target: Node3D) -> void:
	focus = target
	_refresh_chunks(true)

func _process(_delta: float) -> void:
	if is_instance_valid(focus):
		var center := _chunk_at(focus.global_position)
		if center != last_center:
			_refresh_chunks(false)

func _chunk_at(position: Vector3) -> Vector2i:
	return Vector2i(floori(position.x / chunk_size), floori(position.z / chunk_size))

func _refresh_chunks(force: bool) -> void:
	if not is_instance_valid(focus):
		return
	var center := _chunk_at(focus.global_position)
	if not force and center == last_center:
		return
	last_center = center
	var needed: Dictionary = {}
	var max_chunk := ceili(world_half_extent / chunk_size)
	for x in range(center.x - load_radius, center.x + load_radius + 1):
		for z in range(center.y - load_radius, center.y + load_radius + 1):
			if absf(float(x) * chunk_size) > world_half_extent or absf(float(z) * chunk_size) > world_half_extent:
				continue
			var key := Vector2i(x, z)
			needed[key] = true
			if not loaded_chunks.has(key):
				loaded_chunks[key] = _build_chunk(key)
	for key in loaded_chunks.keys():
		if not needed.has(key):
			var old_chunk: Node3D = loaded_chunks[key]
			old_chunk.queue_free()
			loaded_chunks.erase(key)

func _build_chunk(key: Vector2i) -> Node3D:
	var chunk := Node3D.new()
	chunk.name = "DistrictChunk_%d_%d" % [key.x, key.y]
	chunk.position = Vector3(float(key.x) * chunk_size, 0.0, float(key.y) * chunk_size)
	add_child(chunk)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(abs(key.x * 73856093) ^ abs(key.y * 19349663) ^ 20261127)
	_add_chunk_roads(chunk)
	var district := _district_for(chunk.position)
	var building_color := _district_color(district)
	var building_material := StandardMaterial3D.new()
	building_material.albedo_color = building_color
	building_material.roughness = 0.86
	var park_material := StandardMaterial3D.new()
	park_material.albedo_color = Color("#426b4b")
	var first_block_x := floori(chunk.position.x / 160.0)
	var last_block_x := floori((chunk.position.x + chunk_size) / 160.0)
	var first_block_z := floori(chunk.position.z / 160.0)
	var last_block_z := floori((chunk.position.z + chunk_size) / 160.0)
	for lot_x in range(first_block_x, last_block_x + 1):
		for lot_z in range(first_block_z, last_block_z + 1):
			var local_x := float(lot_x) * 160.0 + 80.0 - chunk.position.x
			var local_z := float(lot_z) * 160.0 + 80.0 - chunk.position.z
			if local_x < 0.0 or local_x >= chunk_size or local_z < 0.0 or local_z >= chunk_size:
				continue
			var world_x := chunk.position.x + local_x
			var world_z := chunk.position.z + local_z
			# A wide river separates the western waterfront from the central city.
			if absf(world_x + 4300.0) < 230.0:
				continue
			if rng.randf() < 0.11:
				_add_park_lot(chunk, Vector3(local_x, 0.0, local_z), rng, park_material)
			else:
				var height_range := _height_range(district)
				var height := rng.randf_range(height_range.x, height_range.y)
				var width := rng.randf_range(92.0, 126.0)
				var depth := rng.randf_range(92.0, 126.0)
				_add_building(chunk, Vector3(local_x, height * 0.5, local_z), Vector3(width, height, depth), building_material, rng)
	_add_chunk_waterfront(chunk, key)
	return chunk

func _add_chunk_roads(chunk: Node3D) -> void:
	var road_material := StandardMaterial3D.new()
	road_material.albedo_color = Color("#252a30")
	road_material.roughness = 1.0
	var sidewalk_material := StandardMaterial3D.new()
	sidewalk_material.albedo_color = Color("#777d80")
	var first_x := floori(chunk.position.x / 160.0)
	var last_x := floori((chunk.position.x + chunk_size) / 160.0)
	var first_z := floori(chunk.position.z / 160.0)
	var last_z := floori((chunk.position.z + chunk_size) / 160.0)
	for road_index in range(first_x, last_x + 1):
		var local_x := float(road_index) * 160.0 - chunk.position.x
		var north_south := MeshInstance3D.new()
		var vertical_mesh := BoxMesh.new()
		vertical_mesh.size = Vector3(15.0, 0.12, chunk_size)
		north_south.mesh = vertical_mesh
		north_south.position = Vector3(local_x, 0.015, chunk_size * 0.5)
		north_south.material_override = road_material
		chunk.add_child(north_south)
		for side in [-1.0, 1.0]:
			var walk := MeshInstance3D.new()
			var walk_mesh := BoxMesh.new()
			walk_mesh.size = Vector3(3.5, 0.18, chunk_size)
			walk.mesh = walk_mesh
			walk.position = Vector3(local_x + side * 10.0, 0.12, chunk_size * 0.5)
			walk.material_override = sidewalk_material
			chunk.add_child(walk)
	for road_index in range(first_z, last_z + 1):
		var local_z := float(road_index) * 160.0 - chunk.position.z
		var east_west := MeshInstance3D.new()
		var horizontal_mesh := BoxMesh.new()
		horizontal_mesh.size = Vector3(chunk_size, 0.12, 15.0)
		east_west.mesh = horizontal_mesh
		east_west.position = Vector3(chunk_size * 0.5, 0.015, local_z)
		east_west.material_override = road_material
		chunk.add_child(east_west)

func _add_building(parent: Node3D, location: Vector3, dimensions: Vector3, material: Material, rng: RandomNumberGenerator) -> void:
	var building := StaticBody3D.new()
	building.position = location
	var visual := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	visual.mesh = mesh
	visual.material_override = material
	building.add_child(visual)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = dimensions
	collision.shape = shape
	building.add_child(collision)
	# A few repeated window strips give each block a recognizable city facade.
	if dimensions.y > 18.0:
		var glass := StandardMaterial3D.new()
		glass.albedo_color = Color("#9bb8c7")
		glass.metallic = 0.12
		glass.roughness = 0.3
		for floor_index in range(1, mini(7, int(dimensions.y / 5.0))):
			var windows := MeshInstance3D.new()
			var window_mesh := BoxMesh.new()
			window_mesh.size = Vector3(dimensions.x * 0.62, 1.25, 0.08)
			windows.mesh = window_mesh
			windows.position = Vector3(0.0, -dimensions.y * 0.5 + float(floor_index) * 5.0, -dimensions.z * 0.5 - 0.05)
			windows.material_override = glass
			building.add_child(windows)
	parent.add_child(building)

func _add_park_lot(parent: Node3D, center: Vector3, rng: RandomNumberGenerator, material: Material) -> void:
	var lawn := MeshInstance3D.new()
	var ground_mesh := BoxMesh.new()
	ground_mesh.size = Vector3(88.0, 0.18, 88.0)
	lawn.mesh = ground_mesh
	lawn.position = center + Vector3(0.0, 0.1, 0.0)
	lawn.material_override = material
	parent.add_child(lawn)
	var trunk_material := StandardMaterial3D.new()
	trunk_material.albedo_color = Color("#59432e")
	var leaf_material := StandardMaterial3D.new()
	leaf_material.albedo_color = Color("#315d3b")
	for tree_index in range(5):
		var tree := Node3D.new()
		tree.position = center + Vector3(rng.randf_range(-32.0, 32.0), 0.0, rng.randf_range(-32.0, 32.0))
		var trunk := MeshInstance3D.new()
		var trunk_mesh := CylinderMesh.new()
		trunk_mesh.top_radius = 0.35
		trunk_mesh.bottom_radius = 0.5
		trunk_mesh.height = 4.0
		trunk.mesh = trunk_mesh
		trunk.position.y = 2.0
		trunk.material_override = trunk_material
		tree.add_child(trunk)
		var crown := MeshInstance3D.new()
		var crown_mesh := SphereMesh.new()
		crown_mesh.radius = 2.5
		crown_mesh.height = 5.0
		crown.mesh = crown_mesh
		crown.position.y = 5.0
		crown.material_override = leaf_material
		tree.add_child(crown)
		parent.add_child(tree)

func _add_chunk_waterfront(chunk: Node3D, key: Vector2i) -> void:
	var chunk_left := float(key.x) * chunk_size
	if chunk_left > -4070.0 or chunk_left + chunk_size < -4530.0:
		return
	var water := MeshInstance3D.new()
	var water_mesh := BoxMesh.new()
	water_mesh.size = Vector3(430.0, 0.08, chunk_size)
	water.mesh = water_mesh
	water.position = Vector3(-4300.0 - chunk_left, 0.03, chunk_size * 0.5)
	var water_material := StandardMaterial3D.new()
	water_material.albedo_color = Color("#245a78")
	water_material.roughness = 0.24
	water.material_override = water_material
	chunk.add_child(water)
	# Elevated cross-river road links repeat along the waterfront corridor.
	var first_bridge := floori(chunk.position.z / 2048.0) - 1
	var last_bridge := floori((chunk.position.z + chunk_size) / 2048.0) + 1
	for bridge_index in range(first_bridge, last_bridge + 1):
		var bridge_world_z := float(bridge_index) * 2048.0
		var bridge_local_z := bridge_world_z - chunk.position.z
		if bridge_local_z < 0.0 or bridge_local_z > chunk_size:
			continue
		var deck := MeshInstance3D.new()
		var deck_mesh := BoxMesh.new()
		deck_mesh.size = Vector3(430.0, 1.0, 20.0)
		deck.mesh = deck_mesh
		deck.position = Vector3(-4300.0 - chunk_left, 1.1, bridge_local_z)
		var deck_material := StandardMaterial3D.new()
		deck_material.albedo_color = Color("#777b80")
		deck.material_override = deck_material
		chunk.add_child(deck)

func _district_for(world_position: Vector3) -> String:
	var x := world_position.x
	var z := world_position.z
	if absf(x) < 2400.0 and absf(z) < 5200.0:
		return "manhattan"
	if x > 2400.0 and z < 1000.0:
		return "queens"
	if x > 2400.0 and z >= 1000.0:
		return "bronx"
	if x < -2400.0 and z > 0.0:
		return "brooklyn"
	return "staten_island"

func _district_color(district: String) -> Color:
	match district:
		"manhattan":
			return Color("#687580")
		"queens":
			return Color("#8a8174")
		"bronx":
			return Color("#777b70")
		"brooklyn":
			return Color("#806f65")
		_:
			return Color("#777d73")

func _height_range(district: String) -> Vector2:
	match district:
		"manhattan":
			return Vector2(35.0, 210.0)
		"bronx":
			return Vector2(16.0, 75.0)
		"brooklyn":
			return Vector2(10.0, 58.0)
		"queens":
			return Vector2(8.0, 46.0)
		_:
			return Vector2(7.0, 28.0)
