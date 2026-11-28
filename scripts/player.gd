extends CharacterBody3D
class_name OverdrivePlayer

@export var walk_speed := 5.2
@export var sprint_speed := 8.0
@export var jump_velocity := 4.5
@export var mouse_sensitivity := 0.0025
@export var weapon_damage := 35.0
@export var weapon_range := 85.0
@export var weapon_fire_interval := 0.18

@onready var pivot: Node3D = $CameraPivot
@onready var spring_arm: SpringArm3D = $CameraPivot/CameraArm
@onready var camera: Camera3D = $CameraPivot/CameraArm/Camera3D
@onready var body_visual: MeshInstance3D = $BodyVisual

const MOBILE_CONTROLS := preload("res://scripts/mobile_controls.gd")
const ANIMAL_SCRIPT := preload("res://scripts/animal.gd")
var first_person := false
var camera_mode := 2
var is_in_elevator := false
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var character_name := "Alex Carter"
var outfit_name := "Streetwear"
var mobile_move := Vector2.ZERO
var mobile_sprinting := false
var mobile_jump_requested := false
var mobile_crouching := false
var mobile_prone := false
var mobile_aiming := false
var mobile_look_sensitivity := 0.004
var details_root: Node3D
var current_vehicle: OverdriveVehicle
var is_sitting := false
var is_lying := false
var cash_balance := 0
var inventory: Array[String] = []
var pets: Array[Dictionary] = []
var equipped_weapon := ""
var interaction_label: Label3D
var mobile_controls_ref: OverdriveMobileControls
var interaction_scan_timer := 0.0
var left_arm: Node3D
var right_arm: Node3D
var _weapon_cooldown := 0.0

func _ready() -> void:
	add_to_group("player")
	_load_progress()
	_ensure_fire_input()
	_restore_saved_pets()
	_apply_camera_visibility()
	if not OS.has_feature("mobile"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		_add_mobile_controls()

func _add_mobile_controls() -> void:
	var controls: OverdriveMobileControls = MOBILE_CONTROLS.new()
	mobile_controls_ref = controls
	controls.name = "MobileControls"
	get_tree().root.call_deferred("add_child", controls)
	controls.move_changed.connect(func(value: Vector2): mobile_move = value)
	controls.look_changed.connect(_on_mobile_look)
	controls.sensitivity_changed.connect(func(value: float): mobile_look_sensitivity = value)
	mobile_look_sensitivity = controls.look_sensitivity
	controls.jump_pressed.connect(func(): mobile_jump_requested = true)
	controls.camera_pressed.connect(toggle_camera)
	controls.sprint_changed.connect(func(enabled: bool): mobile_sprinting = enabled)
	controls.interact_pressed.connect(_try_interact)
	controls.shoot_pressed.connect(fire_weapon)
	controls.aim_changed.connect(func(enabled: bool): mobile_aiming = enabled)
	controls.crouch_pressed.connect(_toggle_crouch)
	controls.prone_pressed.connect(_toggle_prone)
	controls.reload_pressed.connect(_reload_weapon)
	controls.call_deferred("set_weapon_available", not equipped_weapon.is_empty())

func _toggle_crouch() -> void:
	mobile_crouching = not mobile_crouching
	if mobile_crouching: mobile_prone = false
	show_interaction_message("Crouching" if mobile_crouching else "Standing")

func _toggle_prone() -> void:
	mobile_prone = not mobile_prone
	mobile_crouching = false
	show_interaction_message("Prone" if mobile_prone else "Standing")

func _reload_weapon() -> void:
	show_interaction_message("Reloading" if not equipped_weapon.is_empty() else "No weapon equipped")

func _on_mobile_look(delta: Vector2) -> void:
	if current_vehicle != null and current_vehicle.driver == self:
		current_vehicle.look_around(delta)
		return
	rotate_y(-delta.x * mobile_look_sensitivity)
	pivot.rotate_x(-delta.y * mobile_look_sensitivity)
	pivot.rotation.x = clamp(pivot.rotation.x, deg_to_rad(-65), deg_to_rad(55))

func apply_character(new_name: String, outfit: String, skin: String = "Medium", hairstyle: String = "Short", hair_color: String = "Dark") -> void:
	character_name = new_name
	outfit_name = outfit
	var clothing := StandardMaterial3D.new()
	clothing.roughness = 0.78
	if outfit.begins_with("Business"):
		clothing.albedo_color = Color("#202b3b")
	elif outfit.begins_with("Athletic"):
		clothing.albedo_color = Color("#b83e35")
	elif outfit.begins_with("Tactical"):
		clothing.albedo_color = Color("#424c3a")
	elif outfit.begins_with("Casual"):
		clothing.albedo_color = Color("#8a6549")
	elif outfit.begins_with("Nightlife"):
		clothing.albedo_color = Color("#4d3c70")
	else:
		clothing.albedo_color = Color("#397d9d")
	body_visual.material_override = clothing
	_build_character_details(skin, hairstyle, hair_color)
	_apply_camera_visibility()

	var name_tag := get_node_or_null("CharacterNameTag") as Label3D
	if name_tag == null:
		name_tag = Label3D.new()
		name_tag.name = "CharacterNameTag"
		name_tag.position = Vector3(0, 2.15, 0)
		name_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		name_tag.font_size = 32
		name_tag.outline_size = 5
		add_child(name_tag)
	name_tag.text = character_name

func _build_character_details(skin: String, hairstyle: String, hair_color: String) -> void:
	if details_root:
		details_root.queue_free()
	details_root = Node3D.new()
	details_root.name = "CharacterDetails"
	add_child(details_root)

	var skin_mat := StandardMaterial3D.new()
	skin_mat.albedo_color = Color("#e8bd98")
	if skin == "Light":
		skin_mat.albedo_color = Color("#f1d2b7")
	elif skin == "Deep":
		skin_mat.albedo_color = Color("#75452f")
	elif skin == "Dark":
		skin_mat.albedo_color = Color("#a66b4b")

	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.22
	head_mesh.height = 0.44
	head.mesh = head_mesh
	head.position = Vector3(0, 1.72, 0)
	head.material_override = skin_mat
	details_root.add_child(head)

	var hair_mat := StandardMaterial3D.new()
	hair_mat.albedo_color = Color("#241b18")
	if hair_color == "Blond":
		hair_mat.albedo_color = Color("#c7a45c")
	elif hair_color == "Brown":
		hair_mat.albedo_color = Color("#63402b")
	elif hair_color == "Red":
		hair_mat.albedo_color = Color("#8f3f2e")
	var hair := MeshInstance3D.new()
	var hair_mesh := SphereMesh.new()
	hair_mesh.radius = 0.225
	hair_mesh.height = 0.20
	hair.mesh = hair_mesh
	hair.position = Vector3(0, 1.88, 0)
	hair.material_override = hair_mat
	if hairstyle == "Buzz":
		hair.scale = Vector3(1.0, 0.35, 1.0)
	elif hairstyle == "Long":
		hair.scale = Vector3(1.08, 1.15, 1.08)
	elif hairstyle == "Curly":
		hair.scale = Vector3(1.12, 0.8, 1.12)
	details_root.add_child(hair)

	var pants_mat := StandardMaterial3D.new()
	pants_mat.albedo_color = Color("#303b4a") if not outfit_name.begins_with("Athletic") else Color("#292d38")
	for side in [-1.0, 1.0]:
		var leg := MeshInstance3D.new()
		var leg_mesh := BoxMesh.new()
		leg_mesh.size = Vector3(0.19, 0.62, 0.23)
		leg.mesh = leg_mesh
		leg.position = Vector3(side * 0.14, 0.34, 0)
		leg.material_override = pants_mat
		details_root.add_child(leg)
		var shoe := MeshInstance3D.new()
		var shoe_mesh := BoxMesh.new()
		shoe_mesh.size = Vector3(0.22, 0.12, 0.34)
		shoe.mesh = shoe_mesh
		shoe.position = Vector3(side * 0.14, 0.07, -0.045)
		shoe.material_override = pants_mat
		details_root.add_child(shoe)

	# Simple articulated arm placeholders give interactions visible hand motion.
	left_arm = _build_arm(-1.0, skin_mat, clothing_material_for_arms())
	right_arm = _build_arm(1.0, skin_mat, clothing_material_for_arms())

func clothing_material_for_arms() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#397d9d")
	if outfit_name.begins_with("Business"):
		material.albedo_color = Color("#202b3b")
	elif outfit_name.begins_with("Athletic"):
		material.albedo_color = Color("#b83e35")
	elif outfit_name.begins_with("Tactical"):
		material.albedo_color = Color("#424c3a")
	elif outfit_name.begins_with("Casual"):
		material.albedo_color = Color("#8a6549")
	elif outfit_name.begins_with("Nightlife"):
		material.albedo_color = Color("#4d3c70")
	return material

func _build_arm(side: float, skin_material: StandardMaterial3D, sleeve_material: StandardMaterial3D) -> Node3D:
	var arm := Node3D.new()
	arm.name = "LeftArm" if side < 0.0 else "RightArm"
	arm.position = Vector3(side * 0.31, 1.28, 0.0)
	details_root.add_child(arm)
	var upper := MeshInstance3D.new()
	var upper_mesh := CapsuleMesh.new()
	upper_mesh.radius = 0.105
	upper_mesh.height = 0.55
	upper.mesh = upper_mesh
	upper.position.y = -0.22
	upper.material_override = sleeve_material
	arm.add_child(upper)
	var forearm := MeshInstance3D.new()
	var forearm_mesh := CapsuleMesh.new()
	forearm_mesh.radius = 0.085
	forearm_mesh.height = 0.46
	forearm.mesh = forearm_mesh
	forearm.position = Vector3(0.0, -0.55, -0.015)
	forearm.material_override = sleeve_material
	arm.add_child(forearm)
	var hand := MeshInstance3D.new()
	var hand_mesh := SphereMesh.new()
	hand_mesh.radius = 0.095
	hand_mesh.height = 0.19
	hand.mesh = hand_mesh
	hand.position = Vector3(0.0, -0.82, -0.035)
	hand.material_override = skin_material
	arm.add_child(hand)
	return arm


func _find_nearest_interactable() -> Node3D:
	var nearest: Node3D
	var nearest_distance := 4.0
	for candidate in get_tree().get_nodes_in_group("drivable_vehicle"):
		if candidate is OverdriveVehicle and candidate.driver == null:
			var distance := global_position.distance_to(candidate.global_position)
			if distance < nearest_distance:
				nearest = candidate
				nearest_distance = distance
	for candidate in get_tree().get_nodes_in_group("world_interactable"):
		if candidate is Node3D and candidate.has_method("interact"):
			var distance := global_position.distance_to(candidate.global_position)
			if distance < nearest_distance:
				nearest = candidate
				nearest_distance = distance
	return nearest

func _try_interact() -> void:
	if is_in_elevator:
		return
	if is_sitting or is_lying:
		stand_up()
		return
	if current_vehicle != null:
		current_vehicle.exit_vehicle()
		return
	var target := _find_nearest_interactable()
	if target is OverdriveVehicle:
		var vehicle := target as OverdriveVehicle
		current_vehicle = vehicle
		vehicle.enter(self)
	elif target != null and target.has_method("interact"):
		target.interact(self)

func _process(delta: float) -> void:
	_weapon_cooldown = maxf(0.0, _weapon_cooldown - delta)
	var desired_distance: float = 0.08 if first_person else [0.08, 2.6, 5.0, 8.5][camera_mode]
	if is_in_elevator and not first_person:
		desired_distance = 0.85
	if absf(spring_arm.spring_length - desired_distance) > 0.02:
		spring_arm.spring_length = desired_distance
	interaction_scan_timer -= delta
	if interaction_scan_timer > 0.0 or mobile_controls_ref == null:
		return
	interaction_scan_timer = 0.18
	var caption := "INTERACT"
	if is_in_elevator:
		caption = "IN ELEVATOR"
	elif is_sitting or is_lying:
		caption = "GET UP"
	elif current_vehicle != null:
		caption = "EXIT VEHICLE"
	else:
		var target := _find_nearest_interactable()
		if target is OverdriveVehicle:
			caption = "ENTER VEHICLE"
		elif target != null and target.has_method("get_prompt"):
			caption = str(target.get_prompt()).to_upper()
	mobile_controls_ref.set_interaction_prompt(caption)

	
func _ensure_fire_input() -> void:
	if not InputMap.has_action("fire_weapon"):
		InputMap.add_action("fire_weapon")
		var mouse_fire := InputEventMouseButton.new()
		mouse_fire.button_index = MOUSE_BUTTON_LEFT
		InputMap.action_add_event("fire_weapon", mouse_fire)

func fire_weapon() -> void:
	if equipped_weapon.is_empty() or not inventory.has(equipped_weapon):
		show_interaction_message("No weapon equipped")
		return
	if _weapon_cooldown > 0.0 or current_vehicle != null or is_sitting or is_lying or is_in_elevator:
		return
	_weapon_cooldown = weapon_fire_interval
	var ray_origin := camera.global_position
	var ray_direction := -camera.global_transform.basis.z
	var ray_end := ray_origin + ray_direction * weapon_range
	var query := PhysicsRayQueryParameters3D.create(ray_origin, ray_end)
	query.exclude = [get_rid()]
	query.collide_with_bodies = true
	query.collide_with_areas = false
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var impact := ray_end
	if not hit.is_empty():
		impact = hit.get("position", ray_end)
		var target := hit.get("collider") as Node
		while target != null and not target.is_in_group("pedestrians"):
			target = target.get_parent()
		if target != null and target.has_method("apply_damage"):
			target.call("apply_damage", weapon_damage, impact, false)
			show_interaction_message("Hit confirmed")
		else:
			show_interaction_message("Shot fired")
	else:
		show_interaction_message("Shot fired")
	_create_shot_tracer(ray_origin, impact)
	if right_arm != null:
		var recoil := create_tween()
		recoil.tween_property(right_arm, "rotation", Vector3(-0.16, 0.0, 0.0), 0.05)
		recoil.tween_property(right_arm, "rotation", Vector3.ZERO, 0.12)

func _create_shot_tracer(start: Vector3, finish: Vector3) -> void:
	var tracer := MeshInstance3D.new()
	tracer.name = "ShotTracer"
	var line := ImmediateMesh.new()
	line.surface_begin(Mesh.PRIMITIVE_LINES)
	line.surface_set_color(Color(1.0, 0.78, 0.34, 0.9))
	line.surface_add_vertex(start)
	line.surface_add_vertex(finish)
	line.surface_end()
	tracer.mesh = line
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.albedo_color = Color(1.0, 0.78, 0.34)
	material.no_depth_test = true
	tracer.material_override = material
	get_tree().current_scene.add_child(tracer)
	_remove_shot_tracer_later(tracer)

func _remove_shot_tracer_later(tracer: MeshInstance3D) -> void:
	await get_tree().create_timer(0.07).timeout
	if is_instance_valid(tracer):
		tracer.queue_free()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("fire_weapon"):
		fire_weapon()
	if event.is_action_pressed("interact"):
		_try_interact()
	if event.is_action_pressed("toggle_camera"):
		toggle_camera()
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		pivot.rotate_x(-event.relative.y * mouse_sensitivity)
		pivot.rotation.x = clamp(pivot.rotation.x, deg_to_rad(-65), deg_to_rad(55))
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func toggle_camera() -> void:
	# Cycle the available viewpoints from the mobile VIEW button or keyboard V.
	camera_mode = (camera_mode + 1) % 4
	match camera_mode:
		0:
			first_person = true
			spring_arm.spring_length = 0.08
			camera.position = Vector3(0, 0.08, 0)
			camera.fov = 78.0
		1:
			first_person = false
			spring_arm.spring_length = 2.6
			camera.position = Vector3.ZERO
			camera.fov = 75.0
		2:
			first_person = false
			spring_arm.spring_length = 5.0
			camera.position = Vector3.ZERO
			camera.fov = 75.0
		3:
			first_person = false
			spring_arm.spring_length = 8.5
			camera.position = Vector3.ZERO
			camera.fov = 82.0
	_apply_camera_visibility()
	if mobile_controls_ref:
		mobile_controls_ref.set_camera_prompt(["VIEW: FIRST", "VIEW: CLOSE", "VIEW: THIRD", "VIEW: WIDE"][camera_mode])

func _apply_camera_visibility() -> void:
	# Keep the player mesh out of the first-person camera while retaining it in every external view.
	if body_visual:
		body_visual.visible = not first_person
	if details_root:
		details_root.visible = not first_person

func sit_at(world_position: Vector3, facing: float) -> void:
	is_lying = false
	is_sitting = true
	velocity = Vector3.ZERO
	global_position = world_position
	rotation.y = facing
	if body_visual:
		body_visual.rotation.x = deg_to_rad(-72)
	show_interaction_message("Press INTERACT to stand")

func lie_on_bed(world_position: Vector3, facing: float) -> void:
	is_sitting = false
	is_lying = true
	velocity = Vector3.ZERO
	global_position = world_position
	rotation.y = facing
	if body_visual:
		body_visual.rotation = Vector3(deg_to_rad(-90), 0.0, 0.0)
	if details_root:
		details_root.rotation = Vector3(deg_to_rad(-90), 0.0, 0.0)
	show_interaction_message("Resting - press INTERACT to get up")

func stand_up() -> void:
	is_sitting = false
	is_lying = false
	global_position += transform.basis.x * 0.65
	if body_visual:
		body_visual.rotation = Vector3.ZERO
	if details_root:
		details_root.rotation = Vector3.ZERO
	show_interaction_message("Standing")

func add_cash(amount: int) -> void:
	cash_balance = maxi(0, cash_balance + amount)
	_save_progress()
	show_interaction_message("Cash: $%d" % cash_balance)

func add_weapon(weapon: String) -> void:
	if not inventory.has(weapon):
		inventory.append(weapon)
	equipped_weapon = weapon
	_save_progress()
	if mobile_controls_ref != null:
		mobile_controls_ref.set_weapon_available(true)

func _load_progress() -> void:
	var config := ConfigFile.new()
	if config.load("user://progress.cfg") != OK:
		return
	cash_balance = maxi(0, int(config.get_value("progress", "cash", 0)))
	var saved_inventory: Array = config.get_value("progress", "inventory", [])
	inventory.clear()
	for item in saved_inventory:
		var item_name := str(item)
		if not inventory.has(item_name):
			inventory.append(item_name)
	equipped_weapon = str(config.get_value("progress", "equipped_weapon", ""))
	pets.clear()
	for saved_pet in config.get_value("progress", "pets", []):
		if saved_pet is Dictionary:
			pets.append(saved_pet)
	if not inventory.has(equipped_weapon):
		equipped_weapon = inventory[0] if not inventory.is_empty() else ""

func _save_progress() -> void:
	var config := ConfigFile.new()
	config.set_value("progress", "cash", cash_balance)
	config.set_value("progress", "inventory", inventory)
	config.set_value("progress", "equipped_weapon", equipped_weapon)
	config.set_value("progress", "pets", pets)
	var error := config.save("user://progress.cfg")
	if error != OK:
		push_warning("Could not save player progress: %s" % error_string(error))

func add_pet(species: String, preferred_name: String) -> String:
	var assigned_name := preferred_name
	var suffix := 2
	while _has_pet_name(assigned_name):
		assigned_name = preferred_name + " " + str(suffix)
		suffix += 1
	pets.append({"species": species, "name": assigned_name})
	_save_progress()
	return assigned_name

func _has_pet_name(value: String) -> bool:
	for pet_data in pets:
		if str(pet_data.get("name", "")) == value:
			return true
	return false

func _restore_saved_pets() -> void:
	for index in range(pets.size()):
		var pet_data: Dictionary = pets[index]
		var pet := ANIMAL_SCRIPT.new() as Node3D
		pet.set("species", str(pet_data.get("species", "dog")))
		pet.set("pet_name", str(pet_data.get("name", "Buddy")))
		pet.position = Vector3(1.5 + float(index % 3) * 0.8, 0.0, 1.8 + float(index / 3) * 0.8)
		add_child(pet)
		pet.call_deferred("set_tamed", self)

func perform_gesture(gesture: String) -> void:
	show_interaction_message("Gesture: " + gesture.replace("_", " ").capitalize())
	if right_arm == null:
		return
	right_arm.rotation = Vector3.ZERO
	var pose := Vector3(1.0, 0.0, -0.12)
	if gesture == "wave":
		pose = Vector3(0.85, 0.0, -0.65)
	elif gesture == "handshake":
		pose = Vector3(1.2, 0.0, -0.10)
	var tween := create_tween()
	tween.tween_property(right_arm, "rotation", pose, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_interval(0.55)
	tween.tween_property(right_arm, "rotation", Vector3.ZERO, 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func face_position(target: Vector3) -> void:
	var direction := target - global_position
	direction.y = 0.0
	if direction.length_squared() > 0.01:
		rotation.y = atan2(-direction.x, -direction.z)

func show_interaction_message(message: String) -> void:
	if interaction_label == null:
		interaction_label = Label3D.new()
		interaction_label.name = "InteractionMessage"
		interaction_label.position = Vector3(0, 2.45, 0)
		interaction_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		interaction_label.font_size = 28
		interaction_label.outline_size = 6
		add_child(interaction_label)
	interaction_label.text = message

func _physics_process(delta: float) -> void:
	if is_in_elevator or is_sitting or is_lying or (current_vehicle != null and current_vehicle.driver == self):
		velocity = Vector3.ZERO
		return
	if not is_on_floor():
		velocity.y -= gravity * delta
	if (Input.is_action_just_pressed("jump") or mobile_jump_requested) and is_on_floor():
		velocity.y = jump_velocity
	mobile_jump_requested = false

	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if mobile_move.length() > 0.08:
		input_dir = mobile_move
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if mobile_prone: direction *= 0.55
	var keyboard_sprint := Input.is_key_pressed(KEY_SHIFT)
	var target_speed := sprint_speed if keyboard_sprint or mobile_sprinting else walk_speed
	if mobile_crouching: target_speed *= 0.55
	if mobile_prone: target_speed *= 0.28
	if mobile_aiming: target_speed *= 0.78
	if direction:
		velocity.x = direction.x * target_speed
		velocity.z = direction.z * target_speed
		if not first_person:
			var target_angle := atan2(-direction.x, -direction.z)
			rotation.y = lerp_angle(rotation.y, target_angle, delta * 8.0)
	else:
		velocity.x = move_toward(velocity.x, 0, walk_speed * 5.0 * delta)
		velocity.z = move_toward(velocity.z, 0, walk_speed * 5.0 * delta)
	move_and_slide()
