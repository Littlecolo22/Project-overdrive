extends Node3D

const PLAYER_SCENE := preload("res://scenes/player.tscn")
const VEHICLE_SCENE := preload("res://scenes/vehicle.tscn")
const MISSION_SCENE := preload("res://scenes/mission_checkpoint.tscn")
const CLERK_SCRIPT := preload("res://scripts/store_clerk.gd")
const TRAFFIC_SIGNAL_SCRIPT := preload("res://scripts/traffic_signal.gd")
const TRAFFIC_CAR_SCRIPT := preload("res://scripts/traffic_ai.gd")
const PEDESTRIAN_SCRIPT := preload("res://scripts/pedestrian.gd")
const CITY_STREAMER_SCRIPT := preload("res://scripts/city_streamer.gd")
const EMERGENCY_DISPATCH_SCRIPT := preload("res://scripts/emergency_dispatch.gd")
const OFFICE_ENVIRONMENT_SCRIPT := preload("res://scripts/office_environment.gd")

var player: OverdrivePlayer
var city_streamer: Node3D
var game_started := false

func _ready() -> void:
	# Keep the first frame minimal: create the ground, streamer and player,
	# then let the player move while optional world systems are added gradually.
	_build_lighting()
	_build_ground()
	_build_city_blockout()
	_start_default_game()
	await get_tree().process_frame
	await get_tree().process_frame
	_spawn_starter_vehicle()
	_spawn_first_mission()
	await get_tree().process_frame
	_spawn_interaction_demo()
	await get_tree().process_frame
	var emergency_dispatch := Node3D.new()
	emergency_dispatch.name = "EmergencyDispatch"
	emergency_dispatch.set_script(EMERGENCY_DISPATCH_SCRIPT)
	add_child(emergency_dispatch)
	await get_tree().process_frame
	_build_rivers_and_bridges()
	await get_tree().process_frame
	_spawn_office_showcase()
	await get_tree().process_frame
	_build_street_details()
	await get_tree().process_frame
	_spawn_traffic_system()
	await get_tree().process_frame
	_spawn_pedestrian_population()

func _build_lighting() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	add_child(sun)

func _build_ground() -> void:
	var ground := StaticBody3D.new()
	ground.name = "Ground"
	var mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(28000, 28000)
	mesh.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#34483b")
	mat.roughness = 1.0
	mesh.material_override = mat
	ground.add_child(mesh)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(28000, 0.2, 28000)
	collision.shape = shape
	collision.position.y = -0.1
	ground.add_child(collision)
	add_child(ground)

func _build_city_blockout() -> void:
	# Stream only nearby districts so the 28 km world remains practical on Android.
	city_streamer = Node3D.new()
	city_streamer.name = "CityStreamer"
	city_streamer.set_script(CITY_STREAMER_SCRIPT)
	add_child(city_streamer)

func _add_building_windows(building: StaticBody3D, dimensions: Vector3, rng: RandomNumberGenerator) -> void:
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color("#9bb8c7")
	glass.metallic = 0.18
	glass.roughness = 0.28
	for floor_index in range(1, int(dimensions.y / 4.2)):
		for column in range(2, int(dimensions.x / 5.5)):
			var window := MeshInstance3D.new()
			var pane := BoxMesh.new()
			pane.size = Vector3(1.7, 1.35, 0.08)
			window.mesh = pane
			window.position = Vector3(-dimensions.x * 0.5 + float(column) * 5.0, -dimensions.y * 0.5 + float(floor_index) * 4.2, -dimensions.z * 0.5 - 0.045)
			window.material_override = glass
			building.add_child(window)

func _build_street_details() -> void:
	var sidewalk_material := StandardMaterial3D.new()
	sidewalk_material.albedo_color = Color("#777d80")
	var line_material := StandardMaterial3D.new()
	line_material.albedo_color = Color("#e6dfc5")
	var pole_material := StandardMaterial3D.new()
	pole_material.albedo_color = Color("#343a40")
	# Detailed avenue strips around the first populated district.
	for offset in [-160.0, 160.0]:
		for side in [-1.0, 1.0]:
			var sidewalk := MeshInstance3D.new()
			var slab := BoxMesh.new()
			slab.size = Vector3(5.0, 0.22, 1900.0)
			sidewalk.mesh = slab
			sidewalk.position = Vector3(offset + side * 10.0, 0.16, 0.0)
			sidewalk.material_override = sidewalk_material
			add_child(sidewalk)
		for z in range(-900, 901, 120):
			var lamp := Node3D.new()
			lamp.position = Vector3(offset + 11.5, 0, float(z))
			var post := MeshInstance3D.new()
			var post_mesh := CylinderMesh.new()
			post_mesh.top_radius = 0.07
			post_mesh.bottom_radius = 0.1
			post_mesh.height = 6.0
			post.mesh = post_mesh
			post.position.y = 3.0
			post.material_override = pole_material
			lamp.add_child(post)
			var arm := MeshInstance3D.new()
			var arm_mesh := BoxMesh.new()
			arm_mesh.size = Vector3(1.2, 0.12, 0.12)
			arm.mesh = arm_mesh
			arm.position = Vector3(-0.5, 5.8, 0)
			arm.material_override = pole_material
			lamp.add_child(arm)
			var bulb := MeshInstance3D.new()
			var bulb_mesh := SphereMesh.new()
			bulb_mesh.radius = 0.22
			bulb.mesh = bulb_mesh
			bulb.position = Vector3(-1.0, 5.7, 0)
			var glow := StandardMaterial3D.new()
			glow.albedo_color = Color("#f5e6a3")
			glow.emission_enabled = true
			glow.emission = Color("#f5d77c")
			glow.emission_energy_multiplier = 0.7
			bulb.material_override = glow
			lamp.add_child(bulb)
			add_child(lamp)
	# Painted lane dividers and crosswalk bars at the central junctions.
	for z in [-160.0, 160.0]:
		for x in range(-900, 901, 18):
			var dash := MeshInstance3D.new()
			var dash_mesh := BoxMesh.new()
			dash_mesh.size = Vector3(7.0, 0.035, 0.22)
			dash.mesh = dash_mesh
			dash.position = Vector3(float(x), 0.09, z + 5.0)
			dash.material_override = line_material
			add_child(dash)
	for intersection_x in [-160.0, 160.0]:
		for side in [-1.0, 1.0]:
			for stripe in range(6):
				var bar := MeshInstance3D.new()
				var bar_mesh := BoxMesh.new()
				bar_mesh.size = Vector3(0.55, 0.04, 7.5)
				bar.mesh = bar_mesh
				bar.position = Vector3(intersection_x + side * (8.0 + stripe * 1.0), 0.1, 160.0)
				bar.material_override = line_material
				add_child(bar)

func _spawn_traffic_system() -> void:
	for intersection in [Vector2(-160, 160), Vector2(160, 160), Vector2(-160, -160), Vector2(160, -160)]:
		var traffic_signal := Node3D.new()
		traffic_signal.set_script(TRAFFIC_SIGNAL_SCRIPT)
		traffic_signal.position = Vector3(intersection.x, 0.0, intersection.y)
		add_child(traffic_signal)
	for index in range(12):
		var car := CharacterBody3D.new()
		car.set_script(TRAFFIC_CAR_SCRIPT)
		var horizontal := index % 2 == 0
		if horizontal:
			car.position = Vector3(-850.0 + float(index) * 135.0, 0.0, 157.3 if index % 4 == 0 else 162.7)
			car.set("travel_axis", Vector3(1, 0, 0) if index % 4 == 0 else Vector3(-1, 0, 0))
		else:
			car.position = Vector3(157.3 if index % 4 == 1 else 162.7, 0.0, -850.0 + float(index) * 135.0)
			car.set("travel_axis", Vector3(0, 0, 1) if index % 4 == 1 else Vector3(0, 0, -1))
		car.set("cruise_speed", 7.5 + float(index % 4) * 0.8)
		add_child(car)

func _spawn_pedestrian_population() -> void:
	for index in range(10):
		var npc := CharacterBody3D.new()
		npc.set_script(PEDESTRIAN_SCRIPT)
		npc.position = Vector3(-190.0 + float(index) * 38.0, 0.0, 171.0)
		npc.set("patrol_distance", 14.0 + float(index % 3) * 4.0)
		add_child(npc)
	for index in range(8):
		var npc := CharacterBody3D.new()
		npc.set_script(PEDESTRIAN_SCRIPT)
		npc.position = Vector3(-190.0 + float(index) * 48.0, 0.0, -171.0)
		npc.set("patrol_distance", 12.0 + float(index % 4) * 3.0)
		add_child(npc)

func _build_rivers_and_bridges() -> void:
	var water_mat := StandardMaterial3D.new()
	water_mat.albedo_color = Color("#245a78")
	water_mat.roughness = 0.24
	var river := MeshInstance3D.new()
	var river_mesh := BoxMesh.new()
	river_mesh.size = Vector3(115, 0.08, 2200)
	river.mesh = river_mesh
	river.position = Vector3(-80, 0.04, 0)
	river.material_override = water_mat
	add_child(river)

	var bridge_mat := StandardMaterial3D.new()
	bridge_mat.albedo_color = Color("#777b80")
	for z in [-650.0, -250.0, 250.0, 650.0]:
		var bridge := MeshInstance3D.new()
		var bridge_mesh := BoxMesh.new()
		bridge_mesh.size = Vector3(210, 1.2, 18)
		bridge.mesh = bridge_mesh
		bridge.position = Vector3(-80, 2.0, z)
		bridge.material_override = bridge_mat
		add_child(bridge)

func _spawn_starter_vehicle() -> void:
	var car: OverdriveVehicle = VEHICLE_SCENE.instantiate()
	car.name = "StarterStreetCar"
	car.position = Vector3(3.2, 0.0, 35.0)
	add_child(car)

func _spawn_first_mission() -> void:
	var checkpoint: OverdriveMissionCheckpoint = MISSION_SCENE.instantiate()
	checkpoint.name = "FirstDriveCheckpoint"
	checkpoint.position = Vector3(3.2, 0.0, -220.0)
	add_child(checkpoint)

func _build_character_creator() -> void:
	var layer := CanvasLayer.new()
	layer.name = "CharacterCreatorLayer"
	add_child(layer)
	var shade := ColorRect.new()
	shade.color = Color(0.025, 0.04, 0.06, 0.90)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(shade)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-310, -330)
	panel.size = Vector2(620, 660)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("#18232d")
	panel_style.border_color = Color("#63b8d5")
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(14)
	panel_style.content_margin_left = 24
	panel_style.content_margin_right = 24
	panel_style.content_margin_top = 20
	panel_style.content_margin_bottom = 20
	panel.add_theme_stylebox_override("panel", panel_style)
	layer.add_child(panel)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_child(scroll)
	var layout := VBoxContainer.new()
	layout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.add_theme_constant_override("separation", 8)
	scroll.add_child(layout)

	var heading := Label.new()
	heading.text = "PROJECT OVERDRIVE"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 29)
	layout.add_child(heading)
	var subtitle := Label.new()
	subtitle.text = "CREATE YOUR CHARACTER"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 17)
	layout.add_child(subtitle)

	var saved := ConfigFile.new()
	var has_saved := saved.load("user://character.cfg") == OK
	var name_input := LineEdit.new()
	name_input.placeholder_text = "Enter your character's name"
	name_input.text = str(saved.get_value("character", "name", "Alex Carter")) if has_saved else "Alex Carter"
	name_input.custom_minimum_size.y = 42
	_add_labeled_control(layout, "Character name", name_input)

	var outfit_picker := _make_picker(["Streetwear — hoodie, jeans and sneakers", "Business — tailored suit", "Athletic — tracksuit and trainers", "Tactical — utility clothing", "Casual — jacket and trousers", "Nightlife — premium fashion"])
	_add_labeled_control(layout, "Outfit preset", outfit_picker)
	var skin_picker := _make_picker(["Light", "Medium", "Dark", "Deep"])
	_add_labeled_control(layout, "Skin tone", skin_picker)
	var hair_picker := _make_picker(["Short", "Buzz", "Long", "Curly"])
	_add_labeled_control(layout, "Hairstyle", hair_picker)
	var hair_color_picker := _make_picker(["Dark", "Brown", "Blond", "Red"])
	_add_labeled_control(layout, "Hair color", hair_color_picker)

	if has_saved:
		_select_item(outfit_picker, str(saved.get_value("character", "outfit", "")))
		_select_item(skin_picker, str(saved.get_value("character", "skin", "Medium")))
		_select_item(hair_picker, str(saved.get_value("character", "hairstyle", "Short")))
		_select_item(hair_color_picker, str(saved.get_value("character", "hair_color", "Dark")))

	var note := Label.new()
	note.text = "Your character settings are saved on this device. Detailed 3D clothing, face sculpting and animations will be expanded in later updates."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_color_override("font_color", Color("#bdcbd5"))
	layout.add_child(note)
	var start_button := Button.new()
	start_button.text = "ENTER OVERDRIVE CITY"
	start_button.custom_minimum_size.y = 54
	start_button.pressed.connect(func():
		_start_game(name_input.text, outfit_picker.get_item_text(outfit_picker.selected), skin_picker.get_item_text(skin_picker.selected), hair_picker.get_item_text(hair_picker.selected), hair_color_picker.get_item_text(hair_color_picker.selected), layer)
	)
	layout.add_child(start_button)

func _start_default_game() -> void:
	# Start in the playable world immediately; do not leave the Android build on a blocking setup screen.
	var config := ConfigFile.new()
	var has_saved := config.load("user://character.cfg") == OK
	var character_name := str(config.get_value("character", "name", "Alex Carter")) if has_saved else "Alex Carter"
	var outfit := str(config.get_value("character", "outfit", "Streetwear — hoodie, jeans and sneakers")) if has_saved else "Streetwear — hoodie, jeans and sneakers"
	var skin := str(config.get_value("character", "skin", "Medium")) if has_saved else "Medium"
	var hairstyle := str(config.get_value("character", "hairstyle", "Short")) if has_saved else "Short"
	var hair_color := str(config.get_value("character", "hair_color", "Dark")) if has_saved else "Dark"
	player = PLAYER_SCENE.instantiate()
	player.name = "Player"
	player.position = Vector3(0.0, 1.2, 35.0)
	add_child(player)
	player.apply_character(character_name, outfit, skin, hairstyle, hair_color)
	if city_streamer != null:
		city_streamer.call_deferred("set_focus", player)
	game_started = true
	_build_hud(character_name)

func _make_picker(options: Array) -> OptionButton:
	var picker := OptionButton.new()
	picker.custom_minimum_size.y = 42
	for option in options:
		picker.add_item(str(option))
	return picker

func _add_labeled_control(parent: VBoxContainer, caption: String, control: Control) -> void:
	var label := Label.new()
	label.text = caption
	parent.add_child(label)
	parent.add_child(control)

func _select_item(picker: OptionButton, value: String) -> void:
	for index in range(picker.item_count):
		if picker.get_item_text(index) == value:
			picker.select(index)
			return

func _start_game(character_name: String, outfit: String, skin: String, hairstyle: String, hair_color: String, creator_layer: CanvasLayer) -> void:
	if character_name.strip_edges().is_empty():
		character_name = "Alex Carter"
	var config := ConfigFile.new()
	config.set_value("character", "name", character_name.strip_edges())
	config.set_value("character", "outfit", outfit)
	config.set_value("character", "skin", skin)
	config.set_value("character", "hairstyle", hairstyle)
	config.set_value("character", "hair_color", hair_color)
	config.save("user://character.cfg")

	creator_layer.queue_free()
	player = PLAYER_SCENE.instantiate()
	player.position = Vector3(0, 1.2, 35)
	add_child(player)
	if city_streamer != null:
		city_streamer.call("set_focus", player)
	player.apply_character(character_name.strip_edges(), outfit, skin, hairstyle, hair_color)
	game_started = true
	_build_hud(character_name.strip_edges())

func _build_hud(character_name: String) -> void:
	var layer := CanvasLayer.new()
	var label := Label.new()
	label.text = "PROJECT OVERDRIVE  |  " + character_name + "  |  V: Camera  |  New York"
	label.position = Vector2(18, 18)
	label.add_theme_font_size_override("font_size", 18)
	layer.add_child(label)
	add_child(layer)

func _spawn_interaction_demo() -> void:
	# A small storefront-style interaction test area near the player spawn.
	var shop := StaticBody3D.new()
	shop.name = "InteractiveStorefront"
	shop.position = Vector3(0, 0, 22)
	var shop_mesh := MeshInstance3D.new()
	var shop_box := BoxMesh.new()
	shop_box.size = Vector3(10, 5, 5)
	shop_mesh.mesh = shop_box
	var shop_mat := StandardMaterial3D.new()
	shop_mat.albedo_color = Color("#8b969d")
	shop_mesh.material_override = shop_mat
	shop.add_child(shop_mesh)
	add_child(shop)

	_spawn_store_clerk()
	_add_interactable("StoreDoor", "door", Vector3(0, 1.1, 19.35), Vector3(1.1, 2.2, 0.12), Color("#5b3928"))
	_add_interactable("ShopChair", "seat", Vector3(-2.0, 0.55, 17.5), Vector3(0.9, 1.1, 0.9), Color("#3e6d82"))
	_add_interactable("ShopCouch", "seat", Vector3(2.1, 0.55, 17.5), Vector3(2.0, 1.0, 0.9), Color("#5c536f"))
	_add_interactable("CashRegister", "cash_register", Vector3(-2.4, 1.0, 21.0), Vector3(0.65, 0.45, 0.55), Color("#252c32"))
	_add_interactable("ShopComputer", "computer", Vector3(1.4, 1.15, 21.0), Vector3(0.85, 0.7, 0.18), Color("#303a43"))
	_add_interactable("RiflePickup", "weapon_pickup", Vector3(2.2, 0.35, 21.0), Vector3(0.95, 0.18, 0.22), Color("#303a32"))
	_add_interactable("HandshakePoint", "handshake", Vector3(0, 0.1, 15.0), Vector3(0.6, 1.8, 0.6), Color("#b17b51"))

func _add_interactable(node_name: String, kind: String, location: Vector3, dimensions: Vector3, tint: Color) -> void:
	var item := OverdriveInteractable.new()
	item.name = node_name
	item.interaction_type = kind
	item.position = location
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = dimensions + Vector3(0.8, 0.8, 0.8)
	collision.shape = shape
	item.add_child(collision)
	var visual := MeshInstance3D.new()
	visual.name = "Visual"
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	visual.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.72
	visual.material_override = material
	item.add_child(visual)
	if kind == "computer":
		var screen := MeshInstance3D.new()
		screen.name = "Screen"
		var screen_mesh := BoxMesh.new()
		screen_mesh.size = Vector3(dimensions.x * 0.82, dimensions.y * 0.62, 0.045)
		screen.mesh = screen_mesh
		screen.position = Vector3(0.0, 0.04, -dimensions.z * 0.58)
		var screen_material := StandardMaterial3D.new()
		screen_material.albedo_color = Color("#173d53")
		screen_material.emission_enabled = true
		screen_material.emission = Color("#0b2940")
		screen_material.emission_energy_multiplier = 0.65
		screen.material_override = screen_material
		visual.add_child(screen)
	if kind == "door":
		var handle := MeshInstance3D.new()
		var handle_mesh := SphereMesh.new()
		handle_mesh.radius = 0.075
		handle_mesh.height = 0.15
		handle.mesh = handle_mesh
		handle.position = Vector3(0.39, 0.0, -0.09)
		var handle_material := StandardMaterial3D.new()
		handle_material.albedo_color = Color("#d5b46a")
		handle.material_override = handle_material
		visual.add_child(handle)
	add_child(item)

func _spawn_store_clerk() -> void:
	var clerk := CharacterBody3D.new()
	clerk.name = "StoreClerk"
	clerk.position = Vector3(0.0, 0.0, 14.0)
	clerk.add_to_group("interactable_npc")
	clerk.add_to_group("world_interactable")
	clerk.set_script(CLERK_SCRIPT)
	var body := MeshInstance3D.new()
	var body_mesh := CapsuleMesh.new()
	body_mesh.radius = 0.34
	body_mesh.height = 1.45
	body.mesh = body_mesh
	body.position.y = 0.82
	var body_material := StandardMaterial3D.new()
	body_material.albedo_color = Color("#405e73")
	body.material_override = body_material
	clerk.add_child(body)
	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.22
	head_mesh.height = 0.44
	head.mesh = head_mesh
	head.position.y = 1.72
	var skin_material := StandardMaterial3D.new()
	skin_material.albedo_color = Color("#bd8b68")
	head.material_override = skin_material
	clerk.add_child(head)
	add_child(clerk)

func _spawn_office_showcase() -> void:
	var office := Node3D.new()
	office.name = "MayaOfficeShowcase"
	office.set_script(OFFICE_ENVIRONMENT_SCRIPT)
	office.position = Vector3(28, 0, 22)
	add_child(office)
