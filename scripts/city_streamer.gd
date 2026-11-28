extends Node3D
class_name OverdriveCityStreamer

const SUBWAY_STATION_SCRIPT := preload("res://scripts/subway_station.gd")
const BUILDING_ENTRY_SCRIPT := preload("res://scripts/building_interior.gd")
const ANIMAL_SCRIPT := preload("res://scripts/animal.gd")
const STREET_PROP_SCRIPT := preload("res://scripts/procedural_street_props.gd")

@export var chunk_size := 512.0
@export var world_half_extent := 14000.0
@export_range(1, 4, 1) var load_radius := 1

var focus: Node3D
var loaded_chunks: Dictionary = {}
var last_center := Vector2i(999999, 999999)

# Build only a small number of building nodes each frame to avoid mobile frame spikes.
@export_range(1, 8, 1) var buildings_per_frame := 4
var pending_buildings: Array[Dictionary] = []

func set_focus(target: Node3D) -> void:
	focus = target
	_refresh_chunks(true)

func _process(_delta: float) -> void:
	_process_build_queue()
	if is_instance_valid(focus):
		var center := _chunk_at(focus.global_position)
		if center != last_center:
			_refresh_chunks(false)

func _process_build_queue() -> void:
	var built_this_frame := 0
	while built_this_frame < buildings_per_frame and not pending_buildings.is_empty():
		var job: Dictionary = pending_buildings.pop_front()
		var chunk_key: Vector2i = job["chunk_key"]
		var chunk: Node3D = job["chunk"]
		# A chunk may have been streamed out while its buildings were waiting.
		if not is_instance_valid(chunk) or not loaded_chunks.has(chunk_key) or loaded_chunks[chunk_key] != chunk:
			continue
		_add_building(chunk, job["location"], job["dimensions"], job["material"], job["rng"])
		built_this_frame += 1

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
	# Remove queued jobs belonging to chunks that are no longer active.
	var retained_jobs: Array[Dictionary] = []
	for job in pending_buildings:
		var job_key: Vector2i = job["chunk_key"]
		if loaded_chunks.has(job_key) and loaded_chunks[job_key] == job["chunk"]:
			retained_jobs.append(job)
	pending_buildings = retained_jobs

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
			if _is_central_park(world_x, world_z) or rng.randf() < 0.11:
				_add_park_lot(chunk, Vector3(local_x, 0.0, local_z), rng, park_material)
			else:
				var height_range := _height_range(district)
				var height := rng.randf_range(height_range.x, height_range.y)
				var width := rng.randf_range(92.0, 126.0)
				var depth := rng.randf_range(92.0, 126.0)
				var building_rng := RandomNumberGenerator.new()
				building_rng.seed = int(abs(lot_x * 83492791) ^ abs(lot_z * 297121507) ^ 20261127)
				pending_buildings.append({
					"chunk_key": Vector2i(floori(chunk.position.x / chunk_size), floori(chunk.position.z / chunk_size)),
					"chunk": chunk,
					"location": Vector3(local_x, height * 0.5, local_z),
					"dimensions": Vector3(width, height, depth),
					"material": building_material,
					"rng": building_rng
				})
	_add_chunk_waterfront(chunk, key)
	_add_landmarks(chunk, key)
	_add_subway_entrances(chunk, key)
	_spawn_chunk_animals(chunk, rng)
	STREET_PROP_SCRIPT.spawn(chunk, rng, chunk_size)
	return chunk

func _spawn_chunk_animals(chunk: Node3D, rng: RandomNumberGenerator) -> void:
	# Three nearby wildlife models per loaded district keep the population mobile-friendly.
	for animal_index in range(3):
		var animal := ANIMAL_SCRIPT.new() as Node3D
		var species := "bird" if animal_index == 0 else ("cat" if animal_index == 1 else "dog")
		animal.set("species", species)
		animal.set("wander_radius", rng.randf_range(4.0, 9.0))
		var local_x := rng.randf_range(32.0, chunk_size - 32.0)
		var local_z := rng.randf_range(32.0, chunk_size - 32.0)
		animal.position = Vector3(local_x, 0.15 if species != "bird" else 2.0, local_z)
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

func _add_window_multimesh(parent: Node3D, width: float, height: float, transforms: Array[Transform3D], material: Material) -> void:
	if transforms.is_empty():
		return
	var pane_mesh := BoxMesh.new()
	pane_mesh.size = Vector3(width,height,0.12)
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = pane_mesh
	multi.instance_count = transforms.size()
	for idx in range(transforms.size()):
		multi.set_instance_transform(idx,transforms[idx])
	var instance := MultiMeshInstance3D.new()
	instance.name = "FacadeWindowInstances"
	instance.multimesh = multi
	instance.material_override = material
	parent.add_child(instance)

func _add_building(parent: Node3D, location: Vector3, dimensions: Vector3, material: Material, rng: RandomNumberGenerator) -> void:
	var building := StaticBody3D.new()
	building.name = "ProceduralBuilding"
	building.position = location
	var shell := MeshInstance3D.new()
	var shell_mesh := BoxMesh.new()
	shell_mesh.size = dimensions
	shell.mesh = shell_mesh
	shell.material_override = material
	building.add_child(shell)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = dimensions
	collision.shape = shape
	building.add_child(collision)

	# Generated facade details: multi-side window grids, trim, rooftop service units.
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color("#8eb6c8") if rng.randf() > 0.25 else Color("#273a48")
	glass.metallic = 0.22
	glass.roughness = 0.26
	var lit_glass := StandardMaterial3D.new()
	lit_glass.albedo_color = Color("#e6bf72")
	lit_glass.emission_enabled = true
	lit_glass.emission = Color("#d7a85e")
	lit_glass.emission_energy_multiplier = 0.12
	lit_glass.roughness = 0.4
	var facade_trim := StandardMaterial3D.new()
	facade_trim.albedo_color = Color("#b3aaa0")
	var floor_count := mini(12, maxi(2, int(dimensions.y / 4.4)))
	var front_cols := mini(7, maxi(2, int(dimensions.x / 12.0)))
	var side_cols := mini(7, maxi(2, int(dimensions.z / 12.0)))
	var window_width := minf(3.4, dimensions.x / float(front_cols + 1))
	var window_height := 1.65
	var dark_transforms: Array[Transform3D] = []
	var lit_transforms: Array[Transform3D] = []
	for floor_index in range(floor_count):
		var floor_y := -dimensions.y * 0.5 + 3.2 + float(floor_index) * (dimensions.y / float(floor_count))
		for col in range(front_cols):
			var x_pos := -dimensions.x * 0.5 + (float(col) + 1.0) * dimensions.x / float(front_cols + 1)
			for face in [-1.0,1.0]:
				var tr := Transform3D(Basis(),Vector3(x_pos,floor_y,face*(dimensions.z*0.5+0.06)))
				if rng.randf()<0.12: lit_transforms.append(tr)
				else: dark_transforms.append(tr)
		for col in range(side_cols):
			var z_pos := -dimensions.z * 0.5 + (float(col) + 1.0) * dimensions.z / float(side_cols + 1)
			for face in [-1.0,1.0]:
				var tr_side := Transform3D(Basis().rotated(Vector3.UP,PI*0.5),Vector3(face*(dimensions.x*0.5+0.06),floor_y,z_pos))
				if rng.randf()<0.10: lit_transforms.append(tr_side)
				else: dark_transforms.append(tr_side)
	_add_window_multimesh(building,window_width,window_height,dark_transforms,glass)
	_add_window_multimesh(building,window_width,window_height,lit_transforms,lit_glass)
	# Distinct skyline silhouettes: art-deco crowns for towers and rooftop water tanks for low-rise blocks.
	if dimensions.y > 72.0 and rng.randf() < 0.72:
		var crown_material := StandardMaterial3D.new()
		crown_material.albedo_color = Color("#b79a68")
		crown_material.metallic = 0.48
		crown_material.roughness = 0.32
		for tier in range(3):
			var tier_mesh := BoxMesh.new()
			tier_mesh.size = Vector3(dimensions.x * (0.78 - float(tier) * 0.16), 2.2, dimensions.z * (0.78 - float(tier) * 0.16))
			var tier_visual := MeshInstance3D.new()
			tier_visual.mesh = tier_mesh
			tier_visual.position = Vector3(0.0, dimensions.y * 0.5 + 1.1 + float(tier) * 2.15, 0.0)
			tier_visual.material_override = crown_material
			building.add_child(tier_visual)
		var spire := MeshInstance3D.new()
		var spire_mesh := CylinderMesh.new()
		spire_mesh.top_radius = 0.08
		spire_mesh.bottom_radius = 0.42
		spire_mesh.height = 10.0
		spire.mesh = spire_mesh
		spire.position = Vector3(0.0, dimensions.y * 0.5 + 9.0, 0.0)
		spire.material_override = crown_material
		building.add_child(spire)
	elif dimensions.y < 34.0 and rng.randf() < 0.38:
		var tank_group := Node3D.new()
		tank_group.name = "RooftopWaterTank"
		tank_group.position = Vector3(rng.randf_range(-dimensions.x * 0.2, dimensions.x * 0.2), dimensions.y * 0.5 + 2.0, rng.randf_range(-dimensions.z * 0.2, dimensions.z * 0.2))
		var tank_material := StandardMaterial3D.new()
		tank_material.albedo_color = Color("#79583e")
		tank_material.roughness = 0.9
		var tank := MeshInstance3D.new()
		var tank_mesh := CylinderMesh.new()
		tank_mesh.top_radius = 2.1
		tank_mesh.bottom_radius = 2.1
		tank_mesh.height = 4.2
		tank.mesh = tank_mesh
		tank.material_override = tank_material
		tank_group.add_child(tank)
		var tank_cap := MeshInstance3D.new()
		var cap_mesh := CylinderMesh.new()
		cap_mesh.top_radius = 0.0
		cap_mesh.bottom_radius = 2.2
		cap_mesh.height = 0.75
		tank_cap.mesh = cap_mesh
		tank_cap.position.y = 2.45
		tank_cap.material_override = tank_material
		tank_group.add_child(tank_cap)
		building.add_child(tank_group)
	# Continuous roof cornice and visible mechanical equipment for silhouette variety.
	var roof_trim := MeshInstance3D.new()
	var trim_mesh := BoxMesh.new()
	trim_mesh.size = Vector3(dimensions.x + 1.2, 0.55, dimensions.z + 1.2)
	roof_trim.mesh = trim_mesh
	roof_trim.position.y = dimensions.y * 0.5 + 0.25
	roof_trim.material_override = facade_trim
	building.add_child(roof_trim)
	for unit in range(rng.randi_range(1, 3)):
		var hvac := MeshInstance3D.new()
		var hvac_mesh := BoxMesh.new()
		hvac_mesh.size = Vector3(rng.randf_range(3.0, 6.0), 1.8, rng.randf_range(2.5, 5.0))
		hvac.mesh = hvac_mesh
		hvac.position = Vector3(rng.randf_range(-dimensions.x * 0.3, dimensions.x * 0.3), dimensions.y * 0.5 + 1.2, rng.randf_range(-dimensions.z * 0.3, dimensions.z * 0.3))
		var metal := StandardMaterial3D.new()
		metal.albedo_color = Color("#737a80")
		metal.metallic = 0.55
		hvac.material_override = metal
		building.add_child(hvac)
	# Architectural render pass: pilasters, floor ledges, balcony rails and a lit storefront sign.
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color("#c0b6a5")
	stone.roughness = 0.88
	var dark_metal := StandardMaterial3D.new()
	dark_metal.albedo_color = Color("#343e47")
	dark_metal.metallic = 0.62
	dark_metal.roughness = 0.34
	var pilaster_count := clampi(int(dimensions.x / 16.0), 2, 6)
	for pilaster_index in range(pilaster_count + 1):
		var px := -dimensions.x * 0.5 + float(pilaster_index) * dimensions.x / float(pilaster_count)
		var pilaster := MeshInstance3D.new()
		var pilaster_mesh := BoxMesh.new()
		pilaster_mesh.size = Vector3(0.28, dimensions.y * 0.92, 0.22)
		pilaster.mesh = pilaster_mesh
		pilaster.position = Vector3(px, 0.0, -dimensions.z * 0.5 - 0.11)
		pilaster.material_override = stone
		building.add_child(pilaster)
	for floor_index in range(1, floor_count):
		var ledge := MeshInstance3D.new()
		var ledge_mesh := BoxMesh.new()
		ledge_mesh.size = Vector3(dimensions.x + 0.35, 0.16, 0.32)
		ledge.mesh = ledge_mesh
		ledge.position = Vector3(0.0, -dimensions.y * 0.5 + float(floor_index) * dimensions.y / float(floor_count), -dimensions.z * 0.5 - 0.12)
		ledge.material_override = stone
		building.add_child(ledge)
	# A few inset balcony platforms break up otherwise flat residential towers.
	if rng.randf() < 0.58:
		for balcony_index in range(mini(3, floor_count - 1)):
			var balcony_y := -dimensions.y * 0.5 + 5.0 + float(balcony_index) * maxf(8.0, dimensions.y / 4.0)
			var balcony := MeshInstance3D.new()
			var balcony_mesh := BoxMesh.new()
			balcony_mesh.size = Vector3(minf(6.5, dimensions.x * 0.24), 0.22, 1.35)
			balcony.mesh = balcony_mesh
			balcony.position = Vector3(rng.randf_range(-dimensions.x * 0.22, dimensions.x * 0.22), balcony_y, -dimensions.z * 0.5 - 0.72)
			balcony.material_override = dark_metal
			building.add_child(balcony)
			var rail := MeshInstance3D.new()
			var rail_mesh := BoxMesh.new()
			rail_mesh.size = Vector3(balcony_mesh.size.x, 0.85, 0.10)
			rail.mesh = rail_mesh
			rail.position = balcony.position + Vector3(0.0, 0.52, -0.58)
			rail.material_override = dark_metal
			building.add_child(rail)
	# Shopfront glass and awning/entrance facade at street level.
	var shop_material := StandardMaterial3D.new()
	shop_material.albedo_color = Color("#334b58")
	shop_material.roughness = 0.25
	var storefront := MeshInstance3D.new()
	var store_mesh := BoxMesh.new()
	store_mesh.size = Vector3(dimensions.x * 0.62, 2.7, 0.16)
	storefront.mesh = store_mesh
	storefront.position = Vector3(0.0, -dimensions.y * 0.5 + 1.7, -dimensions.z * 0.5 - 0.08)
	storefront.material_override = shop_material
	building.add_child(storefront)
	var sign_panel := MeshInstance3D.new()
	var sign_mesh := BoxMesh.new()
	sign_mesh.size = Vector3(dimensions.x * 0.42, 0.72, 0.24)
	sign_panel.mesh = sign_mesh
	sign_panel.position = Vector3(0.0, -dimensions.y * 0.5 + 3.35, -dimensions.z * 0.5 - 0.2)
	var sign_material := StandardMaterial3D.new()
	sign_material.albedo_color = Color("#24313b")
	sign_material.emission_enabled = true
	sign_material.emission = Color("#6daec2")
	sign_material.emission_energy_multiplier = 0.35
	sign_panel.material_override = sign_material
	building.add_child(sign_panel)
	var sign_text := Label3D.new()
	sign_text.text = "MARKET" if rng.randf() < 0.5 else "CITY SERVICES"
	sign_text.font_size = 30
	sign_text.pixel_size = 0.012
	sign_text.position = sign_panel.position + Vector3(0.0, -0.05, -0.14)
	sign_text.modulate = Color("#d8edf2")
	sign_text.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	building.add_child(sign_text)
	# Recessed shop awning with striped valance and exterior window AC units.
	if dimensions.y < 42.0:
		var awning_mat := StandardMaterial3D.new()
		awning_mat.albedo_color = Color("#9b3d32") if rng.randf() < 0.5 else Color("#315c70")
		awning_mat.roughness = 0.68
		var awning := MeshInstance3D.new()
		var awning_mesh := BoxMesh.new()
		awning_mesh.size = Vector3(dimensions.x * 0.66, 0.18, 1.55)
		awning.mesh = awning_mesh
		awning.position = Vector3(0.0, -dimensions.y * 0.5 + 4.35, -dimensions.z * 0.5 - 0.82)
		awning.material_override = awning_mat
		building.add_child(awning)
		for stripe_index in range(7):
			var stripe := MeshInstance3D.new()
			var stripe_mesh := BoxMesh.new()
			stripe_mesh.size = Vector3(0.12, 0.22, 1.58)
			stripe.mesh = stripe_mesh
			stripe.position = awning.position + Vector3(-dimensions.x * 0.30 + float(stripe_index) * dimensions.x * 0.10, 0.0, 0.0)
			stripe.material_override = facade_trim
			building.add_child(stripe)
	if dimensions.y > 14.0 and rng.randf() < 0.58:
		var ac_material := StandardMaterial3D.new()
		ac_material.albedo_color = Color("#aeb5b8")
		ac_material.metallic = 0.35
		for ac_index in range(rng.randi_range(1, 3)):
			var ac_unit := MeshInstance3D.new()
			var ac_mesh := BoxMesh.new()
			ac_mesh.size = Vector3(1.5, 0.75, 0.72)
			ac_unit.mesh = ac_mesh
			ac_unit.position = Vector3(rng.randf_range(-dimensions.x * 0.3, dimensions.x * 0.3), rng.randf_range(-dimensions.y * 0.25, dimensions.y * 0.28), -dimensions.z * 0.5 - 0.42)
			ac_unit.material_override = ac_material
			building.add_child(ac_unit)
	# Original modular steel fire escape on selected mid-rise facades.
	if dimensions.y > 18.0 and rng.randf() < 0.46:
		var escape_root := Node3D.new()
		escape_root.name = "GeneratedFireEscape"
		escape_root.position = Vector3(rng.randf_range(-dimensions.x * 0.22, dimensions.x * 0.22), -dimensions.y * 0.5 + 5.0, -dimensions.z * 0.5 - 1.15)
		var steel := StandardMaterial3D.new()
		steel.albedo_color = Color("#39454c")
		steel.metallic = 0.72
		steel.roughness = 0.42
		var rust := StandardMaterial3D.new()
		rust.albedo_color = Color("#78523c")
		rust.metallic = 0.48
		rust.roughness = 0.78
		var escape_floors := clampi(int(dimensions.y / 5.0), 2, 7)
		for level in range(escape_floors):
			var y := float(level) * 5.0
			var landing := MeshInstance3D.new()
			var landing_mesh := BoxMesh.new()
			landing_mesh.size = Vector3(5.4, 0.18, 2.0)
			landing.mesh = landing_mesh
			landing.position = Vector3(0.0, y, 0.0)
			landing.material_override = rust
			escape_root.add_child(landing)
			for side in [-1.0, 1.0]:
				var rail := MeshInstance3D.new()
				var rail_mesh := BoxMesh.new()
				rail_mesh.size = Vector3(0.12, 1.05, 1.9)
				rail.mesh = rail_mesh
				rail.position = Vector3(side * 2.58, y + 0.58, 0.0)
				rail.material_override = steel
				escape_root.add_child(rail)
			if level < escape_floors - 1:
				var stair := MeshInstance3D.new()
				var stair_mesh := BoxMesh.new()
				stair_mesh.size = Vector3(1.65, 0.16, 5.6)
				stair.mesh = stair_mesh
				stair.position = Vector3(0.0, y + 2.5, 1.9 if level % 2 == 0 else -1.9)
				stair.rotation.x = deg_to_rad(-38.0 if level % 2 == 0 else 38.0)
				stair.material_override = rust
				escape_root.add_child(stair)
				for side in [-1.0, 1.0]:
					var stair_rail := MeshInstance3D.new()
					var stair_rail_mesh := BoxMesh.new()
					stair_rail_mesh.size = Vector3(0.10, 0.10, 5.7)
					stair_rail.mesh = stair_rail_mesh
					stair_rail.position = stair.position + Vector3(side * 0.88, 0.48, 0.0)
					stair_rail.rotation = stair.rotation
					stair_rail.material_override = steel
					escape_root.add_child(stair_rail)
		building.add_child(escape_root)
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
