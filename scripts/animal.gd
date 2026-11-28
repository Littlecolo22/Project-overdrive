extends Area3D
class_name OverdriveAnimal

@export_enum("bird", "cat", "dog") var species := "dog"
@export var pet_name := ""
@export var wander_radius := 7.0
## Optional imported GLB scene. Empty keeps the procedural fallback.
@export var rigged_model_scene: PackedScene
@export var rigged_idle_clip: StringName = &""
@export var rigged_walk_clip: StringName = &""
@export var rigged_run_clip: StringName = &""
@export var rigged_fly_clip: StringName = &""
@export var rigged_sit_clip: StringName = &""
@export var rigged_play_clip: StringName = &""
@export var rigged_pet_clip: StringName = &""

var is_tamed := false
var has_been_petted := false
var is_staying := false
var is_sitting_pet := false
var is_playing := false
var command_index := -1
var pet_owner: Node3D
var home_position := Vector3.ZERO
var roam_target := Vector3.ZERO
var roam_clock := 0.0
var animation_clock := 0.0
var body_root: Node3D
var tail: Node3D
var wings: Array[Node3D] = []
var label: Label3D
var rigged_model_root: Node3D
var rigged_animation_player: AnimationPlayer
var _last_rigged_clip: StringName = &""
var _reaction_time_remaining := 0.0

func _ready() -> void:
	add_to_group("world_interactable")
	monitoring = true
	collision_layer = 0
	collision_mask = 0
	var shape_node := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 2.4
	shape_node.shape = sphere
	add_child(shape_node)
	home_position = global_position
	roam_target = home_position
	_build_model()
	_load_rigged_model()
	_update_label()

func get_prompt() -> String:
	if is_tamed:
		return "Pet " + pet_name
	if has_been_petted:
		return "Adopt " + _species_label()
	return "Approach and pet " + _species_label()

func interact(actor: Node) -> void:
	if actor == null:
		return
	if is_tamed:
		if actor == pet_owner:
			command_index = (command_index + 1) % 4
			match command_index:
				0:
					is_staying = false
					is_sitting_pet = false
					is_playing = false
					if actor.has_method("show_interaction_message"):
						actor.show_interaction_message(pet_name + ": Come with me")
				1:
					is_staying = true
					is_sitting_pet = false
					is_playing = false
					if actor.has_method("show_interaction_message"):
						actor.show_interaction_message(pet_name + ": Stay here")
				2:
					is_staying = true
					is_sitting_pet = true
					is_playing = false
					if actor.has_method("show_interaction_message"):
						actor.show_interaction_message(pet_name + ": Sit")
				3:
					is_staying = false
					is_sitting_pet = false
					is_playing = true
					if actor.has_method("show_interaction_message"):
						actor.show_interaction_message(pet_name + " wants to play")
			_play_reaction()
		return
	if not has_been_petted:
		has_been_petted = true
		_play_reaction()
		if actor.has_method("perform_gesture"):
			actor.perform_gesture("wave")
		if actor.has_method("show_interaction_message"):
			actor.show_interaction_message("You gently pet the " + species + ". Interact again to adopt")
		_update_label()
		return
	if actor.has_method("add_pet"):
		var assigned_name := str(actor.add_pet(species, _default_pet_name()))
		if not assigned_name.is_empty():
			pet_name = assigned_name
			set_tamed(actor as Node3D)
			if actor.has_method("show_interaction_message"):
				actor.show_interaction_message(pet_name + " joined your pets")
			_update_label()

func set_tamed(owner: Node3D) -> void:
	is_tamed = true
	_build_pet_collar()
	pet_owner = owner
	has_been_petted = true
	if is_instance_valid(owner):
		var scene := get_tree().current_scene
		if scene != null and get_parent() != scene:
			reparent(scene, true)
		global_position = owner.global_position + Vector3(1.4, 0.0 if species != "bird" else 1.8, 1.8)
	_update_label()

func _process(delta: float) -> void:
	animation_clock += delta
	if is_tamed and is_instance_valid(pet_owner):
		if not is_staying:
			_follow_owner(delta)
	elif species == "bird":
		_fly_wild(delta)
	else:
		_roam_wild(delta)
	_animate_body()
	_reaction_time_remaining = maxf(0.0, _reaction_time_remaining - delta)
	_update_rigged_animation()

func _load_rigged_model() -> void:
	if rigged_model_scene == null:
		return
	var instance := rigged_model_scene.instantiate()
	if not (instance is Node3D):
		push_warning("OverdriveAnimal: rigged scene root must be Node3D; using procedural fallback.")
		instance.queue_free()
		return
	rigged_model_root = instance as Node3D
	rigged_model_root.name = "RiggedAnimalModel"
	add_child(rigged_model_root)
	rigged_animation_player = _find_animation_player(rigged_model_root)
	if rigged_animation_player == null:
		push_warning("OverdriveAnimal: no AnimationPlayer found; using procedural fallback.")
		rigged_model_root.queue_free()
		rigged_model_root = null
		return
	if body_root != null:
		body_root.visible = false
	_play_rigged_clip(rigged_idle_clip)

func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for child in node.get_children():
		var found := _find_animation_player(child)
		if found != null:
			return found
	return null

func _update_rigged_animation() -> void:
	if rigged_animation_player == null or not is_instance_valid(rigged_animation_player):
		return
	if _reaction_time_remaining > 0.0 and rigged_pet_clip != &"":
		return
	var clip := rigged_idle_clip
	var moving := false
	if is_sitting_pet:
		clip = rigged_sit_clip if rigged_sit_clip != &"" else rigged_idle_clip
	elif is_playing:
		clip = rigged_play_clip if rigged_play_clip != &"" else rigged_run_clip
		moving = true
	elif is_tamed and is_instance_valid(pet_owner):
		moving = global_position.distance_to(pet_owner.global_position) > 0.35
	elif species == "bird":
		moving = true
	else:
		moving = global_position.distance_to(roam_target) > 0.35
	if species == "bird" and moving and rigged_fly_clip != &"":
		clip = rigged_fly_clip
	elif moving:
		clip = rigged_run_clip if is_playing and rigged_run_clip != &"" else rigged_walk_clip
		if clip == &"":
			clip = rigged_run_clip
	if clip != &"":
		_play_rigged_clip(clip)

func _play_rigged_clip(clip: StringName) -> void:
	if rigged_animation_player == null or clip == &"":
		return
	if not rigged_animation_player.has_animation(clip):
		return
	if _last_rigged_clip == clip and rigged_animation_player.is_playing():
		return
	_last_rigged_clip = clip
	rigged_animation_player.play(clip, 0.18)

func _follow_owner(delta: float) -> void:
	var height := 1.65 if species == "bird" else 0.0
	var side := 1.5 if species != "bird" else 1.1
	var play_bounce := sin(animation_clock * 5.0) * 0.8 if is_playing and species != "bird" else 0.0
	var play_side := sin(animation_clock * 2.5) * 1.4 if is_playing else 0.0
	var follow_target := pet_owner.global_position + pet_owner.global_transform.basis * Vector3(side + play_side, height + absf(play_bounce) * 0.18, 2.0)
	var distance := global_position.distance_to(follow_target)
	if distance > 18.0:
		global_position = follow_target
	elif distance > 2.0:
		global_position = global_position.move_toward(follow_target, delta * (7.0 if species == "dog" else 5.0))
	if species != "bird" and distance > 0.25:
		_look_at_flat(follow_target)

func _roam_wild(delta: float) -> void:
	roam_clock -= delta
	if roam_clock <= 0.0 or global_position.distance_to(roam_target) < 0.7:
		var angle := randf() * TAU
		var radius := randf_range(2.0, wander_radius)
		roam_target = home_position + Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)
		roam_clock = randf_range(2.0, 5.0)
	global_position = global_position.move_toward(roam_target, delta * (1.5 if species == "cat" else 2.2))
	if global_position.distance_to(roam_target) > 0.25:
		_look_at_flat(roam_target)

func _fly_wild(delta: float) -> void:
	var angle := animation_clock * 0.22 + float(get_instance_id() % 100) * 0.03
	var target := home_position + Vector3(cos(angle) * wander_radius, 3.5 + sin(animation_clock * 1.7) * 0.7, sin(angle) * wander_radius)
	global_position = global_position.lerp(target, clampf(delta * 0.65, 0.0, 1.0))
	_look_at_flat(target)

func _look_at_flat(target: Vector3) -> void:
	var direction := target - global_position
	direction.y = 0.0
	if direction.length_squared() > 0.02:
		rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), 0.12)

func _animate_body() -> void:
	if body_root:
		body_root.position.y = 0.08 + sin(animation_clock * (12.0 if species == "dog" else 8.0)) * (0.035 if not is_tamed else 0.02)
	if body_root:
		var target_pose := -0.32 if is_sitting_pet and species != "bird" else (sin(animation_clock * 9.0) * 0.08 if is_playing else 0.0)
		body_root.rotation.x = lerpf(body_root.rotation.x, target_pose, 0.12)
	if tail:
		tail.rotation.x = sin(animation_clock * 5.0) * 0.25
		tail.rotation.z = sin(animation_clock * (10.0 if is_playing else 4.0)) * (0.58 if species == "dog" else 0.3)
	for index in range(wings.size()):
		wings[index].rotation.z = sin(animation_clock * 15.0) * 0.55 * (1.0 if index == 0 else -1.0)

	
func _play_reaction() -> void:
	if rigged_animation_player != null and rigged_pet_clip != &"":
		_reaction_time_remaining = 0.9
		_play_rigged_clip(rigged_pet_clip)
	if body_root == null:
		return
	var bounce := create_tween()
	bounce.tween_property(body_root, "scale", Vector3(1.12, 1.12, 1.12), 0.12)
	bounce.tween_property(body_root, "scale", Vector3.ONE, 0.2)

func _build_model() -> void:
	body_root = Node3D.new()
	body_root.name = "AnimalModel"
	add_child(body_root)
	var fur := StandardMaterial3D.new()
	var dark := StandardMaterial3D.new()
	var light := StandardMaterial3D.new()
	if species == "dog":
		fur.albedo_color = [Color("#a9794d"),Color("#d3b68a"),Color("#4b423b"),Color("#b2b4b8")][randi()%4]
		dark.albedo_color = Color("#38271e")
		light.albedo_color = Color("#e5c9a3")
	elif species == "cat":
		fur.albedo_color = [Color("#777d85"),Color("#d5c6a7"),Color("#383a3f"),Color("#b88b68")][randi()%4]
		dark.albedo_color = Color("#30343b")
		light.albedo_color = Color("#d8d2c7")
	else:
		fur.albedo_color = [Color("#547f9b"),Color("#b9a26c"),Color("#4d4d58"),Color("#d2d5d7")][randi()%4]
		dark.albedo_color = Color("#273c4c")
		light.albedo_color = Color("#dce8ed")
	if species == "bird":
		_add_sphere(body_root, Vector3(0, 0.0, 0), Vector3(0.42, 0.32, 0.55), fur)
		_add_sphere(body_root, Vector3(0, 0.18, -0.38), Vector3(0.28, 0.28, 0.28), fur)
		_add_sphere(body_root, Vector3(0, 0.12, -0.64), Vector3(0.18, 0.12, 0.18), light)
		for side in [-1.0, 1.0]:
			var wing := Node3D.new()
			wing.position = Vector3(side * 0.3, 0.08, 0.0)
			body_root.add_child(wing)
			_add_sphere(wing, Vector3(side * 0.3, 0, 0), Vector3(0.42, 0.09, 0.24), dark)
			wings.append(wing)
		_add_sphere(body_root, Vector3(0, 0.0, 0.55), Vector3(0.12, 0.08, 0.24), dark)
	else:
		var body_size := Vector3(0.52, 0.48, 0.9) if species == "dog" else Vector3(0.48, 0.42, 0.72)
		_add_sphere(body_root, Vector3(0, 0.55, 0), body_size, fur)
		_add_sphere(body_root, Vector3(0, 0.88, -0.43), Vector3(0.34, 0.34, 0.34), fur)
		for side in [-1.0, 1.0]:
			_add_sphere(body_root, Vector3(side * 0.22, 1.18, -0.53), Vector3(0.12, 0.24 if species == "cat" else 0.15, 0.12), dark)
			_add_sphere(body_root, Vector3(side * 0.13, 0.93, -0.72), Vector3(0.055, 0.055, 0.045), light)
			_add_sphere(body_root, Vector3(side * 0.19, 0.28, -0.05), Vector3(0.12, 0.3, 0.13), dark)
			_add_sphere(body_root, Vector3(side * 0.19, 0.28, 0.42), Vector3(0.12, 0.3, 0.13), dark)
		tail = Node3D.new()
		tail.position = Vector3(0, 0.66, 0.48)
		body_root.add_child(tail)
		_add_sphere(tail, Vector3(0, 0.25, 0.24), Vector3(0.13, 0.16, 0.42), fur)
		if species == "dog":
			_add_sphere(body_root, Vector3(0, 0.82, -0.73), Vector3(0.18, 0.12, 0.18), light)
		else:
			var whisker_mat := StandardMaterial3D.new()
			whisker_mat.albedo_color = Color("#d7d5ce")
			for side in [-1.0,1.0]:
				for whisker_index in range(3):
					var whisker := MeshInstance3D.new()
					var whisker_mesh := BoxMesh.new()
					whisker_mesh.size = Vector3(0.28,0.012,0.012)
					whisker.mesh = whisker_mesh
					whisker.position = Vector3(side*0.14,0.88+float(whisker_index)*0.04,-0.72)
					whisker.rotation.y = side*0.18
					whisker.material_override = whisker_mat
					body_root.add_child(whisker)
	_update_label()

func _build_pet_collar() -> void:
	if species=="bird" or body_root==null:
		return
	var collar_material:=StandardMaterial3D.new()
	collar_material.albedo_color=Color("#2d66b1") if species=="dog" else Color("#9a4f85")
	collar_material.metallic=0.18
	var collar_band:=MeshInstance3D.new()
	var band_mesh:=BoxMesh.new()
	band_mesh.size=Vector3(0.46,0.07,0.36)
	collar_band.mesh=band_mesh
	collar_band.position=Vector3(0,0.79,-0.43)
	collar_band.material_override=collar_material
	body_root.add_child(collar_band)
	var tag:=MeshInstance3D.new()
	var tag_mesh:=BoxMesh.new()
	tag_mesh.size=Vector3(0.11,0.15,0.05)
	tag.mesh=tag_mesh
	tag.position=Vector3(0,0.72,-0.64)
	tag.material_override=StandardMaterial3D.new()
	tag.material_override.albedo_color=Color("#d9c27a")
	body_root.add_child(tag)

func _add_sphere(parent: Node3D, center: Vector3, dimensions: Vector3, material: Material) -> void:
	var mesh_node := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh_node.mesh = mesh
	mesh_node.position = center
	mesh_node.scale = dimensions
	mesh_node.material_override = material
	parent.add_child(mesh_node)

func _species_label() -> String:
	return "bird" if species == "bird" else ("cat" if species == "cat" else "dog")

func _default_pet_name() -> String:
	match species:
		"bird":
			return "Bluebird"
		"cat":
			return "Whiskers"
		_:
			return "Buddy"

func _update_label() -> void:
	if label == null:
		label = Label3D.new()
		label.position = Vector3(0, 1.75, 0)
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.font_size = 22
		add_child(label)
	label.text = pet_name if is_tamed else _species_label().capitalize()
