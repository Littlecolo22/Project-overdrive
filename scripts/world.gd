extends Node3D

const PLAYER_SCENE := preload("res://scenes/player.tscn")
const VEHICLE_SCENE := preload("res://scenes/vehicle.tscn")
const MISSION_SCENE := preload("res://scenes/mission_checkpoint.tscn")
const CLERK_SCRIPT := preload("res://scripts/store_clerk.gd")

var player: OverdrivePlayer
var game_started := false

func _ready() -> void:
	_build_lighting()
	_build_ground()
	_build_city_blockout()
	_spawn_starter_vehicle()
	_spawn_first_mission()
	_spawn_interaction_demo()
	_build_character_creator()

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
	plane.size = Vector2(2200, 2200)
	mesh.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#34483b")
	mat.roughness = 1.0
	mesh.material_override = mat
	ground.add_child(mesh)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2200, 0.2, 2200)
	collision.shape = shape
	collision.position.y = -0.1
	ground.add_child(collision)
	add_child(ground)

func _build_city_blockout() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261127
	var building_mat := StandardMaterial3D.new()
	building_mat.albedo_color = Color("#687580")
	building_mat.roughness = 0.82
	var road_mat := StandardMaterial3D.new()
	road_mat.albedo_color = Color("#252a30")

	# Large street grid across the first 2.2 km world blockout.
	for i in range(-12, 13):
		for axis in [0, 1]:
			var road := MeshInstance3D.new()
			var road_mesh := BoxMesh.new()
			road_mesh.size = Vector3(14, 0.12, 2200) if axis == 0 else Vector3(2200, 0.12, 14)
			road.mesh = road_mesh
			road.position = Vector3(i * 80.0, 0.01, 0) if axis == 0 else Vector3(0, 0.01, i * 80.0)
			road.material_override = road_mat
			add_child(road)

	# Borough-like building bands: skyline, mixed residential and industrial edges.
	for x in range(-12, 13):
		for z in range(-12, 13):
			if abs(x) <= 1 or rng.randf() < 0.13:
				continue
			var height := rng.randf_range(8.0, 34.0)
			if x >= -2 and x <= 3:
				height = rng.randf_range(32.0, 115.0)
			elif x >= 4:
				height = rng.randf_range(8.0, 30.0)
			else:
				height = rng.randf_range(10.0, 42.0)
			var box_size := Vector3(rng.randf_range(24.0, 43.0), height, rng.randf_range(24.0, 43.0))
			var building := StaticBody3D.new()
			building.position = Vector3(x * 80.0, height * 0.5, z * 80.0)
			var visual := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = box_size
			visual.mesh = box
			visual.material_override = building_mat
			building.add_child(visual)
			var collision := CollisionShape3D.new()
			var collision_shape := BoxShape3D.new()
			collision_shape.size = box_size
			collision.shape = collision_shape
			building.add_child(collision)
			add_child(building)

	_build_rivers_and_bridges()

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
