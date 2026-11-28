extends Node3D
class_name OverdriveCityStreamer

const SUBWAY_STATION_SCRIPT := preload("res://scripts/subway_station.gd")
const BUILDING_ENTRY_SCRIPT := preload("res://scripts/building_interior.gd")
const ANIMAL_SCRIPT := preload("res://scripts/animal.gd")

@export var chunk_size := 512.0
@export var world_half_extent := 14000.0
@export_range(1, 4, 1) var load_radius := 1

var focus: Node3D
var loaded_chunks: Dictionary = {}
var pending_chunks: Array[Vector2i] = []
var last_center := Vector2i(999999, 999999)
var startup_center_only := true

func set_focus(target: Node3D) -> void:
	focus = target
	_refresh_chunks(true)

func _process(_delta: float) -> void:
	if is_instance_valid(focus):
		var center := _chunk_at(focus.global_position)
		if center != last_center:
			_refresh_chunks(false)
	# Build one district chunk per frame instead of creating the entire
	# surrounding city in a single frame during startup.
	if not pending_chunks.is_empty():
		var key: Vector2i = pending_chunks.pop_front()
		if not loaded_chunks.has(key):
			loaded_chunks[key] = _build_chunk(key)
			# Make the spawn district playable first. Expand the surrounding city
			# only after its first chunk exists, one chunk per frame thereafter.
			if startup_center_only:
				startup_center_only = false
				_refresh_chunks(true)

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
	pending_chunks.clear()
	var active_radius := 0 if startup_center_only else load_radius
	for x in range(center.x - active_radius, center.x + active_radius + 1):
		for z in range(center.y - active_radius, center.y + active_radius + 1):
			if absf(float(x) * chunk_size) > world_half_extent or absf(float(z) * chunk_size) > world_half_extent:
				continue
			var key := Vector2i(x, z)
			needed[key] = true
			if not loaded_chunks.has(key):
				pending_chunks.append(key)
	for key in loaded_chunks.keys():
		if not needed.has(key):
			var old_chunk: Node3D = loaded_chunks[key]
			old_chunk.queue_free()
			loaded_chunks.erase(key)

func _build_chunk(key: Vector2i) -> Node3D:
	# Use a tiny spawn scene for the first frame. The detailed city is streamed
	# only after the player has a visible, walkable starting area.
	if startup_center_only:
		return _build_spawn_chunk(key)
	var chunk := Node3D.new()
	chunk.name = "DistrictChunk_%d_%d" % [key.x, key.y]
	chunk.position = Vector3(float(key.x) * chunk_size, 0.0, float(key.y) * chunk_size)
	add_child(chunk)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(abs(key.x * 73856093) ^ abs(key.y * 19349663) ^ 20261127)
	# The outer map transitions from dense city blocks into rolling countryside.
	if _is_outer_land(chunk.position):
		_add_rural_landscape(chunk, key, rng)
		_add_landmarks(chunk, key)
		_spawn_chunk_animals(chunk, rng)
		return chunk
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
			if _is_central_park(world_x, world_z) or rng.randf() < 0.11:
				_add_park_lot(chunk, Vector3(local_x, 0.0, local_z), rng, park_material)
			else:
				var height_range := _height_range(district)
				var height := rng.randf_range(height_range.x, height_range.y)
				var width := rng.randf_range(92.0, 126.0)
				var depth := rng.randf_range(92.0, 126.0)
				_add_building(chunk, Vector3(local_x, height * 0.5, local_z), Vector3(width, height, depth), building_material, rng)
	_add_chunk_waterfront(chunk, key)
	_add_landmarks(chunk, key)
	_add_subway_entrances(chunk, key)
	_spawn_chunk_animals(chunk, rng)
	return chunk

func _build_spawn_chunk(key: Vector2i) -> Node3D:
	var chunk := Node3D.new()
	chunk.name = "SpawnDistrict"
	chunk.position = Vector3(float(key.x) * chunk_size, 0.0, float(key.y) * chunk_size)
	add_child(chunk)

	var road_material := StandardMaterial3D.new()
	road_material.albedo_color = Color("#252a30")
	road_material.roughness = 1.0
	var sidewalk_material := StandardMaterial3D.new()
	sidewalk_material.albedo_color = Color("#777d80")
	var building_material := StandardMaterial3D.new()
	building_material.albedo_color = Color("#687985")
	building_material.roughness = 0.9

	# One crossing road and simple sidewalks; no distant props, collision meshes,
	# windows, wildlife, water shaders or procedural trees during first entry.
	var road_x := MeshInstance3D.new()
	var road_x_mesh := BoxMesh.new()
	road_x_mesh.size = Vector3(chunk_size, 0.12, 15.0)
	road_x.mesh = road_x_mesh
	road_x.position = Vector3(chunk_size * 0.5, 0.02, chunk_size * 0.5)
	road_x.material_override = road_material
	chunk.add_child(road_x)

	var road_z := MeshInstance3D.new()
	var road_z_mesh := BoxMesh.new()
	road_z_mesh.size = Vector3(15.0, 0.12, chunk_size)
	road_z.mesh = road_z_mesh
	road_z.position = Vector3(chunk_size * 0.5, 0.02, chunk_size * 0.5)
	road_z.material_override = road_material
	chunk.add_child(road_z)

	for side in [-1.0, 1.0]:
		var sidewalk := MeshInstance3D.new()
		var sidewalk_mesh := BoxMesh.new()
		sidewalk_mesh.size = Vector3(3.2, 0.16, chunk_size)
		sidewalk.mesh = sidewalk_mesh
		sidewalk.position = Vector3(chunk_size * 0.5 + side * 10.0, 0.1, chunk_size * 0.5)
		sidewalk.material_override = sidewalk_material
		chunk.add_child(sidewalk)

	# Four low-cost building silhouettes make the spawn area immediately readable.
	var positions := [
		Vector3(88.0, 10.0, 88.0),
		Vector3(424.0, 14.0, 88.0),
		Vector3(88.0, 12.0, 424.0),
		Vector3(424.0, 9.0, 424.0)
	]
	for i in range(positions.size()):
		var building := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(58.0, positions[i].y * 2.0, 58.0)
		building.mesh = mesh
		building.position = Vector3(positions[i].x, positions[i].y, positions[i].z)
		building.material_override = building_material
		chunk.add_child(building)

	return chunk

func _is_outer_land(position: Vector3) -> bool:
	return absf(position.x) > 6200.0 or absf(position.z) > 6200.0

func _terrain_height(world_x: float, world_z: float) -> float:
	# Broad overlapping waves create gentle slopes rather than sharp, noisy bumps.
	var rolling := sin(world_x * 0.00115) * 5.5 + cos(world_z * 0.00135) * 4.0
	var ridge := sin((world_x + world_z) * 0.00062) * 7.0
	var basin := cos(world_x * 0.00042) * sin(world_z * 0.00048) * 3.0
	return rolling + ridge + basin

func _river_center_x(world_z: float) -> float:
	return 850.0 + sin(world_z * 0.00038) * 4300.0

func _river_carve_depth(world_x: float, world_z: float) -> float:
	# Smoothly lower the terrain into a shallow, continuous channel.
	var distance := absf(world_x - _river_center_x(world_z))
	var blend := clampf((30.0 - distance) / 18.0, 0.0, 1.0)
	blend = blend * blend * (3.0 - 2.0 * blend)
	return blend * 2.6

func _riverbed_height(world_x: float, world_z: float) -> float:
	return _terrain_height(world_x, world_z) - _river_carve_depth(world_x, world_z)

func _add_rural_landscape(chunk: Node3D, key: Vector2i, rng: RandomNumberGenerator) -> void:
	var divisions := 32
	var vertices := PackedVector3Array()
	var indices := PackedInt32Array()
	for z in range(divisions + 1):
		for x in range(divisions + 1):
			var local_x := float(x) / float(divisions) * chunk_size
			var local_z := float(z) / float(divisions) * chunk_size
			var world_x := chunk.position.x + local_x
			var world_z := chunk.position.z + local_z
			vertices.append(Vector3(local_x, _riverbed_height(world_x, world_z), local_z))
	for z in range(divisions):
		for x in range(divisions):
			var a := z * (divisions + 1) + x
			var b := a + 1
			var d := a + divisions + 1
			var e := d + 1
			indices.append_array(PackedInt32Array([a, d, b, b, d, e]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_INDEX] = indices
	var terrain_mesh := ArrayMesh.new()
	terrain_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var terrain_material := StandardMaterial3D.new()
	terrain_material.albedo_color = Color("#657d4e")
	terrain_material.roughness = 1.0
	var ground := StaticBody3D.new()
	ground.name = "RollingCountryside"
	var terrain_visual := MeshInstance3D.new()
	terrain_visual.mesh = terrain_mesh
	terrain_visual.material_override = terrain_material
	ground.add_child(terrain_visual)
	var terrain_collision := CollisionShape3D.new()
	terrain_collision.shape = terrain_mesh.create_trimesh_shape()
	ground.add_child(terrain_collision)
	chunk.add_child(ground)

	# A connected dirt track crosses the rural chunks and follows the underlying slope.
	var track_material := StandardMaterial3D.new()
	track_material.albedo_color = Color("#8a7655")
	for step in range(16):
		var z0 := float(step) * 32.0
		var z1 := z0 + 34.0
		var x0 := chunk_size * 0.5 + sin((chunk.position.z + z0) * 0.001) * 42.0
		var x1 := chunk_size * 0.5 + sin((chunk.position.z + z1) * 0.001) * 42.0
		var segment := MeshInstance3D.new()
		var road_mesh := BoxMesh.new()
		road_mesh.size = Vector3(7.0, 0.22, 36.0)
		segment.mesh = road_mesh
		segment.position = Vector3((x0 + x1) * 0.5, _riverbed_height(chunk.position.x + x0, chunk.position.z + (z0 + z1) * 0.5) + 0.18, (z0 + z1) * 0.5)
		segment.rotation.y = atan2(x1 - x0, z1 - z0)
		segment.material_override = track_material
		chunk.add_child(segment)
		var track_body := StaticBody3D.new()
		track_body.name = "DirtTrackCollision"
		track_body.position = segment.position
		track_body.rotation = segment.rotation
		var track_collision := CollisionShape3D.new()
		var track_shape := BoxShape3D.new()
		track_shape.size = road_mesh.size
		track_collision.shape = track_shape
		track_body.add_child(track_collision)
		chunk.add_child(track_body)

	# Dense but spaced woodland, with each trunk rooted at the terrain surface.
	var tree_count := 22
	for tree_index in range(tree_count):
		var local_x := rng.randf_range(24.0, chunk_size - 24.0)
		var local_z := rng.randf_range(24.0, chunk_size - 24.0)
		var world_x := chunk.position.x + local_x
		var world_z := chunk.position.z + local_z
		if absf(local_x - chunk_size * 0.5) < 20.0 or _river_carve_depth(world_x, world_z) > 0.8:
			continue
		_add_tree(chunk, Vector3(local_x, _riverbed_height(world_x, world_z), local_z), rng.randf_range(0.85, 1.5))

	# Low shrubs and scattered rock outcrops add scale to the open countryside.
	var shrub_material := StandardMaterial3D.new()
	shrub_material.albedo_color = Color("#49683b")
	var rock_material := StandardMaterial3D.new()
	rock_material.albedo_color = Color("#77776c")
	rock_material.roughness = 1.0
	for detail_index in range(18):
		var detail_x := rng.randf_range(18.0, chunk_size - 18.0)
		var detail_z := rng.randf_range(18.0, chunk_size - 18.0)
		var detail_world_x := chunk.position.x + detail_x
		var detail_world_z := chunk.position.z + detail_z
		if absf(detail_x - chunk_size * 0.5) < 15.0 or _river_carve_depth(detail_world_x, detail_world_z) > 0.8:
			continue
		var is_rock := detail_index % 4 == 0
		var detail := MeshInstance3D.new()
		var detail_mesh := SphereMesh.new()
		detail_mesh.radius = rng.randf_range(0.7, 1.6) if is_rock else rng.randf_range(0.8, 1.5)
		detail_mesh.height = detail_mesh.radius * 1.5
		detail.mesh = detail_mesh
		detail.position = Vector3(detail_x, _riverbed_height(detail_world_x, detail_world_z) + detail_mesh.radius * 0.45, detail_z)
		detail.scale = Vector3(1.3, 0.75, 1.0) if is_rock else Vector3(1.4, 0.8, 1.2)
		detail.material_override = rock_material if is_rock else shrub_material
		chunk.add_child(detail)

	# Rural properties are spaced out so open countryside remains visible.
	if abs(key.x * 13 + key.y * 5) % 5 == 0:
		_add_rural_farm(chunk, key, rng)

	_add_rural_river(chunk)
	# Natural muddy/sandy banks and shallow pond water.
	if abs(key.x * 7 + key.y * 11) % 4 == 0:
		var pond_x := rng.randf_range(115.0, 395.0)
		var pond_z := rng.randf_range(115.0, 395.0)
		var pond_world_x := chunk.position.x + pond_x
		var pond_world_z := chunk.position.z + pond_z
		var bank := MeshInstance3D.new()
		var bank_mesh := CylinderMesh.new()
		bank_mesh.top_radius = 28.0
		bank_mesh.bottom_radius = 31.0
		bank_mesh.height = 0.55
		bank.mesh = bank_mesh
		bank.position = Vector3(pond_x, _terrain_height(pond_world_x, pond_world_z) + 0.2, pond_z)
		var bank_material := StandardMaterial3D.new()
		bank_material.albedo_color = Color("#8a805d")
		bank.material_override = bank_material
		chunk.add_child(bank)
		var pond := MeshInstance3D.new()
		var pond_mesh := CylinderMesh.new()
		pond_mesh.top_radius = 23.0
		pond_mesh.bottom_radius = 23.0
		pond_mesh.height = 0.12
		pond.mesh = pond_mesh
		pond.position = Vector3(pond_x, _terrain_height(pond_world_x, pond_world_z) + 0.35, pond_z)
		pond.material_override = _make_water_material(false)
		chunk.add_child(pond)

func _make_water_material(ocean: bool) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform vec4 deep_color : source_color = vec4(0.025, 0.105, 0.17, 1.0);
uniform vec4 shallow_color : source_color = vec4(0.055, 0.31, 0.36, 1.0);
uniform vec4 crest_color : source_color = vec4(0.58, 0.78, 0.76, 1.0);
uniform float wave_scale = 0.055;
uniform float wave_height = 0.22;
uniform float wave_speed = 0.8;
uniform float river_mode = 0.0;
varying vec3 world_position;
void vertex() {
	vec3 p = VERTEX;
	float phase_a = (p.x + p.z * 0.42) * wave_scale + TIME * wave_speed;
	float phase_b = (p.z - p.x * 0.31) * wave_scale * 1.73 - TIME * wave_speed * 0.72;
	p.y += sin(phase_a) * wave_height + cos(phase_b) * wave_height * 0.42;
	VERTEX = p;
	world_position = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
}
void fragment() {
	float a = sin((world_position.x + world_position.z * 0.42) * wave_scale + TIME * wave_speed);
	float b = cos((world_position.z - world_position.x * 0.31) * wave_scale * 1.73 - TIME * wave_speed * 0.72);
	float ripple = (a + b * 0.42) * 0.5 + 0.5;
	float crest = smoothstep(0.78, 0.98, ripple);
	ALBEDO = mix(deep_color.rgb, shallow_color.rgb, smoothstep(0.12, 0.88, ripple));
	ALBEDO = mix(ALBEDO, crest_color.rgb, crest * 0.22);
	float river_distance = abs(world_position.x - (850.0 + sin(world_position.z * 0.00038) * 4300.0));
	float foam_edge = smoothstep(9.0, 11.0, river_distance) * (1.0 - smoothstep(11.2, 13.0, river_distance));
	float foam_motion = 0.65 + 0.35 * sin(world_position.z * 0.24 + TIME * 2.2);
	ALBEDO = mix(ALBEDO, crest_color.rgb, foam_edge * river_mode * foam_motion * 0.82);
	ROUGHNESS = 0.16;
	METALLIC = 0.08;
	SPECULAR = 0.82;
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	if ocean:
		material.set_shader_parameter("deep_color", Color("#07334f"))
		material.set_shader_parameter("shallow_color", Color("#167b83"))
		material.set_shader_parameter("crest_color", Color("#b3d3cf"))
		material.set_shader_parameter("wave_scale", 0.035)
		material.set_shader_parameter("wave_height", 0.34)
		material.set_shader_parameter("wave_speed", 0.68)
	else:
		material.set_shader_parameter("deep_color", Color("#17465c"))
		material.set_shader_parameter("shallow_color", Color("#4c9a9a"))
		material.set_shader_parameter("crest_color", Color("#c0d9d1"))
		material.set_shader_parameter("wave_scale", 0.075)
		material.set_shader_parameter("wave_height", 0.12)
		material.set_shader_parameter("wave_speed", 0.48)
	return material

func _add_rural_river(chunk: Node3D) -> void:
	# A continuous freshwater channel threads through the rolling countryside.
	var material := _make_water_material(false)
	material.set_shader_parameter("river_mode", 1.0)
	var segment_length := 42.0
	for segment_index in range(12):
		var z := 21.0 + float(segment_index) * segment_length
		var world_z := chunk.position.z + z
		var center_world_x := _river_center_x(world_z)
		if center_world_x < chunk.position.x - 36.0 or center_world_x > chunk.position.x + chunk_size + 36.0:
			continue
		var next_world_x := _river_center_x(world_z + 8.0)
		var angle := atan2(next_world_x - center_world_x, 8.0)
		var local_x := center_world_x - chunk.position.x
		var surface_y := _terrain_height(center_world_x, world_z) - 1.0
		var water := MeshInstance3D.new()
		var water_mesh := PlaneMesh.new()
		water_mesh.size = Vector2(26.0, segment_length + 2.0)
		water_mesh.subdivide_width = 4
		water_mesh.subdivide_depth = 8
		water.mesh = water_mesh
		water.position = Vector3(local_x, surface_y, z)
		water.rotation.y = angle
		water.material_override = material
		chunk.add_child(water)
	# A short cascade and plunge pool make selected river bends visibly change elevation.
	if posmod(absi(floori(chunk.position.z / chunk_size)), 6) == 0:
		var fall_z := 252.0
		var fall_world_z := chunk.position.z + fall_z
		var fall_x := _river_center_x(fall_world_z)
		if fall_x >= chunk.position.x and fall_x <= chunk.position.x + chunk_size:
			var fall_y := _terrain_height(fall_x, fall_world_z) - 3.0
			var cascade := MeshInstance3D.new()
			var cascade_mesh := PlaneMesh.new()
			cascade_mesh.size = Vector2(18.0, 7.0)
			cascade.mesh = cascade_mesh
			cascade.position = Vector3(fall_x - chunk.position.x, fall_y, fall_z)
			cascade.rotation.x = PI * 0.5
			cascade.material_override = material
			chunk.add_child(cascade)
			var pool := MeshInstance3D.new()
			var pool_mesh := CylinderMesh.new()
			pool_mesh.top_radius = 13.0
			pool_mesh.bottom_radius = 13.0
			pool_mesh.height = 0.12
			pool.mesh = pool_mesh
			pool.position = Vector3(fall_x - chunk.position.x, fall_y - 3.5, fall_z + 10.0)
			pool.material_override = material
			chunk.add_child(pool)

func _add_rural_farm(chunk: Node3D, key: Vector2i, rng: RandomNumberGenerator) -> void:
	var center_x := 92.0 if key.x % 2 == 0 else 408.0
	var center_z := rng.randf_range(115.0, 365.0)
	var world_x := chunk.position.x + center_x
	var world_z := chunk.position.z + center_z
	var ground_y := _terrain_height(world_x, world_z)
	var barn_material := StandardMaterial3D.new()
	barn_material.albedo_color = Color("#8b4938")
	barn_material.roughness = 0.92
	var roof_material := StandardMaterial3D.new()
	roof_material.albedo_color = Color("#45484a")
	var barn := StaticBody3D.new()
	barn.name = "RuralBarn"
	barn.position = Vector3(center_x, ground_y + 4.0, center_z)
	var barn_mesh := BoxMesh.new()
	barn_mesh.size = Vector3(24.0, 8.0, 18.0)
	var barn_visual := MeshInstance3D.new()
	barn_visual.mesh = barn_mesh
	barn_visual.material_override = barn_material
	barn.add_child(barn_visual)
	var barn_collision := CollisionShape3D.new()
	var barn_shape := BoxShape3D.new()
	barn_shape.size = barn_mesh.size
	barn_collision.shape = barn_shape
	barn.add_child(barn_collision)
	var roof := MeshInstance3D.new()
	var roof_mesh := PrismMesh.new()
	roof_mesh.size = Vector3(27.0, 5.0, 21.0)
	roof.mesh = roof_mesh
	roof.position.y = 6.0
	roof.material_override = roof_material
	barn.add_child(roof)
	chunk.add_child(barn)

	# A compact grain silo beside the barn.
	var silo := MeshInstance3D.new()
	var silo_mesh := CylinderMesh.new()
	silo_mesh.top_radius = 3.0
	silo_mesh.bottom_radius = 3.0
	silo_mesh.height = 12.0
	silo.mesh = silo_mesh
	silo.position = Vector3(center_x + 18.0, ground_y + 6.0, center_z - 4.0)
	var silo_material := StandardMaterial3D.new()
	silo_material.albedo_color = Color("#a6a9a5")
	silo.material_override = silo_material
	chunk.add_child(silo)

	# Crop rows follow the terrain height and leave a clear service lane.
	var crop_material := StandardMaterial3D.new()
	crop_material.albedo_color = Color("#789348")
	for row_index in range(10):
		var row_x := center_x - 36.0 + float(row_index) * 7.0
		if absf(row_x - chunk_size * 0.5) < 18.0:
			continue
		var row := MeshInstance3D.new()
		var row_mesh := BoxMesh.new()
		row_mesh.size = Vector3(1.8, 0.9, 72.0)
		row.mesh = row_mesh
		row.position = Vector3(row_x, _terrain_height(chunk.position.x + row_x, chunk.position.z + center_z + 42.0) + 0.45, center_z + 42.0)
		row.material_override = crop_material
		chunk.add_child(row)

	# Timber fence posts mark the farm boundary without blocking the dirt track.
	var fence_material := StandardMaterial3D.new()
	fence_material.albedo_color = Color("#72543a")
	for side in [-1.0, 1.0]:
		for post_index in range(7):
			var post_x: float = center_x + side * 48.0
			var post_z := center_z - 38.0 + float(post_index) * 13.0
			var post := MeshInstance3D.new()
			var post_mesh := BoxMesh.new()
			post_mesh.size = Vector3(0.35, 1.5, 0.35)
			post.mesh = post_mesh
			post.position = Vector3(post_x, _terrain_height(chunk.position.x + post_x, chunk.position.z + post_z) + 0.75, post_z)
			post.material_override = fence_material
			chunk.add_child(post)

func _spawn_chunk_animals(chunk: Node3D, rng: RandomNumberGenerator) -> void:
	# Three nearby wildlife models per loaded district keep the population mobile-friendly.
	for animal_index in range(3):
		var animal := ANIMAL_SCRIPT.new() as Node3D
		var species := "bird" if animal_index == 0 else ("cat" if animal_index == 1 else "dog")
		animal.set("species", species)
		animal.set("wander_radius", rng.randf_range(4.0, 9.0))
		var local_x := rng.randf_range(32.0, chunk_size - 32.0)
		var local_z := rng.randf_range(32.0, chunk_size - 32.0)
		var animal_world_x := chunk.position.x + local_x
		var animal_world_z := chunk.position.z + local_z
		if _is_outer_land(chunk.position) and _river_carve_depth(animal_world_x, animal_world_z) > 0.8:
			local_x = clampf(local_x + (42.0 if local_x < _river_center_x(animal_world_z) - chunk.position.x else -42.0), 24.0, chunk_size - 24.0)
			animal_world_x = chunk.position.x + local_x
		var ground_y := _riverbed_height(animal_world_x, animal_world_z) if _is_outer_land(chunk.position) else 0.0
		animal.position = Vector3(local_x, ground_y + (0.15 if species != "bird" else 2.0), local_z)
		animal.name = species.capitalize() + "Wildlife_" + str(animal_index)
		chunk.add_child(animal)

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

	_add_street_tree_rows(chunk, first_x, last_x, first_z, last_z)

func _add_street_tree_rows(chunk: Node3D, first_x: int, last_x: int, first_z: int, last_z: int) -> void:
	# Street trees are rooted on the verge, outside the sidewalk and clear of traffic lanes.
	for road_index in range(first_x, last_x + 1):
		var road_x := float(road_index) * 160.0 - chunk.position.x
		for side in [-1.0, 1.0]:
			for step in range(1, 4):
				var local_z := float(step) * 128.0
				_add_tree(chunk, Vector3(road_x + side * 16.0, 0.0, local_z), 0.82 + float((road_index + step) % 3) * 0.12)
	for road_index in range(first_z, last_z + 1):
		var road_z := float(road_index) * 160.0 - chunk.position.z
		for side in [-1.0, 1.0]:
			for step in range(1, 4):
				var local_x := float(step) * 128.0
				_add_tree(chunk, Vector3(local_x, 0.0, road_z + side * 16.0), 0.88 + float((road_index + step) % 2) * 0.14)

func _add_tree(parent: Node3D, ground_position: Vector3, scale_factor: float = 1.0) -> void:
	var tree := Node3D.new()
	tree.position = ground_position
	tree.scale = Vector3.ONE * scale_factor
	var trunk_material := StandardMaterial3D.new()
	trunk_material.albedo_color = Color("#59432e")
	trunk_material.roughness = 1.0
	var leaf_material := StandardMaterial3D.new()
	leaf_material.albedo_color = Color("#315d3b")
	leaf_material.roughness = 1.0
	var trunk := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.22
	trunk_mesh.bottom_radius = 0.34
	trunk_mesh.height = 3.8
	trunk.mesh = trunk_mesh
	trunk.position.y = 1.9
	trunk.material_override = trunk_material
	tree.add_child(trunk)
	var crown := MeshInstance3D.new()
	var crown_mesh := SphereMesh.new()
	crown_mesh.radius = 2.15
	crown_mesh.height = 4.3
	crown.mesh = crown_mesh
	crown.position.y = 4.5
	crown.material_override = leaf_material
	tree.add_child(crown)
	parent.add_child(tree)

func _add_building(parent: Node3D, location: Vector3, dimensions: Vector3, material: Material, rng: RandomNumberGenerator) -> void:
	var building := StaticBody3D.new()
	building.name = "BuildingShell"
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
	# Facade window bands remain lightweight; the full interior is generated only on entry.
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
	var is_residential := rng.randf() < 0.52
	var entry := Area3D.new()
	entry.name = "BuildingEntry"
	entry.set_script(BUILDING_ENTRY_SCRIPT)
	entry.position = Vector3(location.x, 1.0, location.z + dimensions.z * 0.5 + 2.8)
	entry.set("building_height", dimensions.y)
	entry.set("building_width", clampf(dimensions.x - 12.0, 40.0, 72.0))
	entry.set("building_depth", clampf(dimensions.z - 12.0, 36.0, 64.0))
	entry.set("residential", is_residential)
	entry.set("building_name", "Apartment Building" if is_residential else ("Office Building" if dimensions.y > 35.0 else "Commercial Building"))
	var entry_collision := CollisionShape3D.new()
	var entry_shape := SphereShape3D.new()
	entry_shape.radius = 4.5
	entry_collision.shape = entry_shape
	entry.add_child(entry_collision)
	var door_visual := MeshInstance3D.new()
	var door_mesh := BoxMesh.new()
	door_mesh.size = Vector3(2.4, 3.2, 0.22)
	door_visual.mesh = door_mesh
	door_visual.position = Vector3(location.x, 1.65, location.z + dimensions.z * 0.5 + 0.05)
	var door_material := StandardMaterial3D.new()
	door_material.albedo_color = Color("#493b31") if is_residential else Color("#344b59")
	door_visual.material_override = door_material
	parent.add_child(door_visual)
	parent.add_child(entry)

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

	# Add a winding footpath, seating and low shrubs so park lots read as public green space.
	var path_material := StandardMaterial3D.new()
	path_material.albedo_color = Color("#b6b09a")
	var path := MeshInstance3D.new()
	var path_mesh := BoxMesh.new()
	path_mesh.size = Vector3(3.0, 0.08, 70.0)
	path.mesh = path_mesh
	path.position = center + Vector3(0.0, 0.2, 0.0)
	path.material_override = path_material
	parent.add_child(path)
	var bench_material := StandardMaterial3D.new()
	bench_material.albedo_color = Color("#76553a")
	for bench_side in [-1.0, 1.0]:
		var bench := MeshInstance3D.new()
		var bench_mesh := BoxMesh.new()
		bench_mesh.size = Vector3(2.6, 0.35, 0.65)
		bench.mesh = bench_mesh
		bench.position = center + Vector3(bench_side * 13.0, 0.75, 0.0)
		bench.material_override = bench_material
		parent.add_child(bench)
	var shrub_material := StandardMaterial3D.new()
	shrub_material.albedo_color = Color("#527447")
	for shrub_index in range(8):
		var shrub := MeshInstance3D.new()
		var shrub_mesh := SphereMesh.new()
		shrub_mesh.radius = rng.randf_range(0.65, 1.15)
		shrub.mesh = shrub_mesh
		shrub.position = center + Vector3(rng.randf_range(-36.0, 36.0), 0.7, rng.randf_range(-36.0, 36.0))
		shrub.material_override = shrub_material
		parent.add_child(shrub)

func _add_chunk_waterfront(chunk: Node3D, key: Vector2i) -> void:
	var chunk_left := float(key.x) * chunk_size
	if chunk_left > -4070.0 or chunk_left + chunk_size < -4530.0:
		return
	var water := MeshInstance3D.new()
	var water_mesh := PlaneMesh.new()
	water_mesh.size = Vector2(430.0, chunk_size)
	water_mesh.subdivide_width = 32
	water_mesh.subdivide_depth = 48
	water.mesh = water_mesh
	water.position = Vector3(-4300.0 - chunk_left, 0.03, chunk_size * 0.5)
	water.material_override = _make_water_material(true)
	chunk.add_child(water)
	# Submerged shelf and pale sand strips create a readable gradual shoreline.
	var seabed_material := StandardMaterial3D.new()
	seabed_material.albedo_color = Color("#344c4b")
	seabed_material.roughness = 1.0
	var beach_material := StandardMaterial3D.new()
	beach_material.albedo_color = Color("#c5b58b")
	beach_material.roughness = 0.95
	for shore_side in [-1.0, 1.0]:
		var seabed := MeshInstance3D.new()
		var seabed_mesh := BoxMesh.new()
		seabed_mesh.size = Vector3(24.0, 1.0, chunk_size)
		seabed.mesh = seabed_mesh
		seabed.position = Vector3(-4300.0 - chunk_left + shore_side * 218.0, -3.8, chunk_size * 0.5)
		seabed.material_override = seabed_material
		chunk.add_child(seabed)
		var beach := MeshInstance3D.new()
		var beach_mesh := BoxMesh.new()
		beach_mesh.size = Vector3(18.0, 0.35, chunk_size)
		beach.mesh = beach_mesh
		beach.position = Vector3(-4300.0 - chunk_left + shore_side * 238.0, 0.0, chunk_size * 0.5)
		beach.material_override = beach_material
		chunk.add_child(beach)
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
		var bridge_body := StaticBody3D.new()
		bridge_body.name = "CrossRiverBridgeCollision"
		bridge_body.position = deck.position
		var bridge_collision := CollisionShape3D.new()
		var bridge_shape := BoxShape3D.new()
		bridge_shape.size = deck_mesh.size
		bridge_collision.shape = bridge_shape
		bridge_body.add_child(bridge_collision)
		chunk.add_child(bridge_body)
		# Low guard rails make the bridge edge visible to drivers and pedestrians.
		var rail_material := StandardMaterial3D.new()
		rail_material.albedo_color = Color("#565b60")
		for rail_side in [-1.0, 1.0]:
			var rail := MeshInstance3D.new()
			var rail_mesh := BoxMesh.new()
			rail_mesh.size = Vector3(430.0, 1.0, 0.45)
			rail.mesh = rail_mesh
			rail.position = deck.position + Vector3(0.0, 1.0, rail_side * 9.5)
			rail.material_override = rail_material
			chunk.add_child(rail)

func _is_central_park(world_x: float, world_z: float) -> bool:
	return world_x > 640.0 and world_x < 1600.0 and world_z > -960.0 and world_z < 960.0

func _add_landmarks(chunk: Node3D, key: Vector2i) -> void:
	var landmarks := [
		{"name": "Empire State Building", "position": Vector2(0.0, -1800.0), "kind": "empire"},
		{"name": "One World Trade Center", "position": Vector2(320.0, -4200.0), "kind": "spire"},
		{"name": "Chrysler Building", "position": Vector2(420.0, -920.0), "kind": "spire"},
		{"name": "Flatiron Building", "position": Vector2(-360.0, 960.0), "kind": "flatiron"},
		{"name": "Brooklyn Bridge Tower", "position": Vector2(-4300.0, 64.0), "kind": "bridge"},
		{"name": "Statue of Liberty", "position": Vector2(-6500.0, 4600.0), "kind": "statue"}
	]
	var chunk_min := Vector2(chunk.position.x, chunk.position.z)
	var chunk_max := chunk_min + Vector2(chunk_size, chunk_size)
	for landmark in landmarks:
		var world_pos: Vector2 = landmark["position"]
		if world_pos.x < chunk_min.x or world_pos.x >= chunk_max.x or world_pos.y < chunk_min.y or world_pos.y >= chunk_max.y:
			continue
		var local := Vector3(world_pos.x - chunk.position.x, 0.0, world_pos.y - chunk.position.z)
		_build_landmark(chunk, local, str(landmark["name"]), str(landmark["kind"]))

func _build_landmark(parent: Node3D, local: Vector3, landmark_name: String, kind: String) -> void:
	var root := Node3D.new()
	root.name = landmark_name.replace(" ", "")
	root.position = local
	parent.add_child(root)
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color("#aaa69b")
	stone.roughness = 0.82
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color("#607f91")
	glass.metallic = 0.25
	glass.roughness = 0.28
	if kind == "empire":
		_add_landmark_box(root, Vector3(0, 95, 0), Vector3(82, 190, 72), stone)
		_add_landmark_box(root, Vector3(0, 205, 0), Vector3(56, 30, 52), stone)
		_add_landmark_box(root, Vector3(0, 240, 0), Vector3(34, 42, 32), stone)
		_add_landmark_box(root, Vector3(0, 290, 0), Vector3(8, 62, 8), stone)
		_add_landmark_box(root, Vector3(0, 328, 0), Vector3(2, 18, 2), glass)
	elif kind == "spire":
		_add_landmark_box(root, Vector3(0, 90, 0), Vector3(70, 180, 70), glass)
		_add_landmark_box(root, Vector3(0, 190, 0), Vector3(48, 22, 48), glass)
		_add_landmark_box(root, Vector3(0, 230, 0), Vector3(24, 58, 24), glass)
		_add_landmark_box(root, Vector3(0, 290, 0), Vector3(4, 62, 4), stone)
	elif kind == "flatiron":
		_add_landmark_box(root, Vector3(0, 38, 0), Vector3(28, 76, 82), stone)
		_add_landmark_box(root, Vector3(0, 80, 0), Vector3(18, 8, 68), stone)
	elif kind == "bridge":
		for side in [-1.0, 1.0]:
			_add_landmark_box(root, Vector3(side * 145, 38, 0), Vector3(18, 76, 24), stone)
			_add_landmark_box(root, Vector3(side * 145, 78, 0), Vector3(7, 8, 20), stone)
		_add_landmark_box(root, Vector3(0, 6, 0), Vector3(430, 2, 18), stone)
	elif kind == "statue":
		_add_landmark_box(root, Vector3(0, 8, 0), Vector3(34, 16, 34), stone)
		_add_landmark_box(root, Vector3(0, 30, 0), Vector3(12, 30, 12), stone)
		var torch := MeshInstance3D.new()
		var torch_material := StandardMaterial3D.new()
		torch_material.albedo_color = Color("#9baf9d")
		var torch_mesh := SphereMesh.new()
		torch_mesh.radius = 5.0
		torch_mesh.height = 10.0
		torch.mesh = torch_mesh
		torch.position = Vector3(0, 52, 0)
		torch.material_override = torch_material
		root.add_child(torch)
	var sign := Label3D.new()
	sign.text = landmark_name
	sign.font_size = 32
	sign.pixel_size = 0.012
	sign.position.y = 5.0
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	root.add_child(sign)

func _add_landmark_box(parent: Node3D, center: Vector3, dimensions: Vector3, material: Material) -> void:
	var mesh_node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	mesh_node.mesh = mesh
	mesh_node.position = center
	mesh_node.material_override = material
	parent.add_child(mesh_node)

func _add_subway_entrances(chunk: Node3D, key: Vector2i) -> void:
	# Manhattan-style station entrances are placed on a regular, city-scale grid.
	var first_x := floori(chunk.position.x / 1024.0)
	var last_x := floori((chunk.position.x + chunk_size) / 1024.0)
	var first_z := floori(chunk.position.z / 1024.0)
	var last_z := floori((chunk.position.z + chunk_size) / 1024.0)
	for grid_x in range(first_x, last_x + 1):
		for grid_z in range(first_z, last_z + 1):
			var world_x := float(grid_x) * 1024.0 + 180.0
			var world_z := float(grid_z) * 1024.0 + 180.0
			if absf(world_x) > 2100.0 or absf(world_z) > 5000.0:
				continue
			if world_x < chunk.position.x or world_x >= chunk.position.x + chunk_size or world_z < chunk.position.z or world_z >= chunk.position.z + chunk_size:
				continue
			_build_subway_entrance(chunk, Vector3(world_x - chunk.position.x, 0.0, world_z - chunk.position.z), "OVERDRIVE SUBWAY")

func _build_subway_entrance(parent: Node3D, local: Vector3, station_name: String) -> void:
	var station := Area3D.new()
	station.set_script(SUBWAY_STATION_SCRIPT)
	station.name = "SubwayEntrance"
	station.position = local
	station.set("station_name", station_name)
	station.collision_layer = 0
	station.collision_mask = 0
	var station_shape := CollisionShape3D.new()
	var station_sphere := SphereShape3D.new()
	station_sphere.radius = 4.5
	station_shape.shape = station_sphere
	station.add_child(station_shape)
	parent.add_child(station)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("#20272c")
	var green := StandardMaterial3D.new()
	green.albedo_color = Color("#287b57")
	var stair_material := StandardMaterial3D.new()
	stair_material.albedo_color = Color("#8b9296")
	_add_landmark_box(station, Vector3(0, 0.3, 0), Vector3(7.0, 0.6, 5.0), dark)
	for step in range(6):
		var stair := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(2.2, 0.22, 0.65)
		stair.mesh = mesh
		stair.position = Vector3(0, 0.25 - float(step) * 0.25, -1.1 - float(step) * 0.58)
		stair.material_override = stair_material
		station.add_child(stair)
	_add_landmark_box(station, Vector3(0, 2.3, 2.0), Vector3(4.0, 3.6, 0.3), green)
	var sign := Label3D.new()
	sign.text = "SUBWAY\n" + station_name
	sign.font_size = 40
	sign.pixel_size = 0.009
	sign.position = Vector3(0, 2.2, 1.78)
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	station.add_child(sign)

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
