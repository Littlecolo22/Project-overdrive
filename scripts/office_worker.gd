extends CharacterBody3D
class_name OverdriveOfficeWorker

@export var display_name := "Office team member"
@export var role := "Team member"
var player_ref: Node3D
var dialogue_index := 0
var visual_root: Node3D
var left_arm: MeshInstance3D
var right_arm: MeshInstance3D
var idle_time := 0.0
var talking := false

func _ready() -> void:
	add_to_group("world_interactable")
	add_to_group("interactable_npc")
	_build_worker()

func get_prompt() -> String:
	return "Talk to %s" % display_name

func interact(actor: Node) -> void:
	if actor is Node3D:
		player_ref = actor as Node3D
		_face_player()
	var lines := [
		"Welcome to the office. What can I help you with?",
		"I'm reviewing today's project schedule.",
		"The meeting room is just past the lounge.",
		"Feel free to use any available workstation."
	]
	var message := "%s: %s" % [display_name, lines[dialogue_index % lines.size()]]
	dialogue_index += 1
	if actor.has_method("show_interaction_message"):
		actor.show_interaction_message(message)
	talking = true
	var gesture := create_tween()
	gesture.tween_property(left_arm, "rotation:x", -0.85, 0.18)
	gesture.tween_property(left_arm, "rotation:x", 0.0, 0.3)
	gesture.tween_callback(func(): talking = false)

func _physics_process(delta: float) -> void:
	idle_time += delta
	if visual_root:
		visual_root.position.y = 0.92 + sin(idle_time * 1.8) * 0.025
	if not talking and left_arm and right_arm:
		left_arm.rotation.x = sin(idle_time * 1.3) * 0.035
		right_arm.rotation.x = -sin(idle_time * 1.3) * 0.035
	if player_ref and is_instance_valid(player_ref):
		var distance := global_position.distance_to(player_ref.global_position)
		if distance < 4.0:
			_face_player()

func _face_player() -> void:
	if not player_ref:
		return
	var direction := player_ref.global_position - global_position
	direction.y = 0
	if direction.length_squared() > 0.05:
		rotation.y = atan2(-direction.x, -direction.z)

func _part(parent: Node3D, label: String, mesh: PrimitiveMesh, at: Vector3, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = mesh
	node.position = at
	node.material_override = material
	parent.add_child(node)
	return node

func _build_worker() -> void:
	visual_root = Node3D.new()
	visual_root.name = "WorkerVisual"
	visual_root.position.y = 0.92
	add_child(visual_root)
	var clothing := StandardMaterial3D.new()
	clothing.albedo_color = Color("#344e68") if role == "Manager" else Color("#536b78")
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color("#bd8b68")
	var pants := StandardMaterial3D.new()
	pants.albedo_color = Color("#303b48")
	var torso_mesh := CapsuleMesh.new()
	torso_mesh.radius = 0.28
	torso_mesh.height = 0.9
	_part(visual_root, "Torso", torso_mesh, Vector3(0, 0.0, 0), clothing)
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.205
	head_mesh.height = 0.41
	_part(visual_root, "Head", head_mesh, Vector3(0, 0.66, 0), skin)
	var hair_mat := StandardMaterial3D.new()
	hair_mat.albedo_color = Color("#30251f")
	var hair_mesh := SphereMesh.new()
	hair_mesh.radius = 0.21
	hair_mesh.height = 0.16
	_part(visual_root, "Hair", hair_mesh, Vector3(0, 0.81, 0), hair_mat)
	for side in [-1.0, 1.0]:
		var arm_mesh := CapsuleMesh.new()
		arm_mesh.radius = 0.085
		arm_mesh.height = 0.68
		var arm := _part(visual_root, "Arm", arm_mesh, Vector3(side * 0.34, -0.02, 0), clothing)
		arm.rotation.z = side * -0.12
		if side < 0:
			left_arm = arm
		else:
			right_arm = arm
		var leg_mesh := CapsuleMesh.new()
		leg_mesh.radius = 0.105
		leg_mesh.height = 0.72
		_part(visual_root, "Leg", leg_mesh, Vector3(side * 0.14, -0.67, 0), pants)
	var tag := Label3D.new()
	tag.text = "%s  •  %s" % [display_name, role]
	tag.position.y = 1.25
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.font_size = 22
	tag.outline_size = 4
	visual_root.add_child(tag)
	var collision := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.3
	shape.height = 1.8
	collision.shape = shape
	collision.position.y = 0.92
	add_child(collision)
