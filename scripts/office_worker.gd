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
@export_enum("standing", "seated", "roaming") var work_mode := "standing"
var walk_points: Array[Vector3] = []
var walk_target_index := 0
var walk_pause := 0.0
var typing_time := 0.0

const CHARACTER_ROOT := "res://assets/characters/maya_office/models/"
const CHARACTER_MODELS := {"Maya": "av_maya.glb", "Jordan": "Business_Female_02.glb", "Alex": "Business_Male_01.glb"}

func _ready() -> void:
	add_to_group("world_interactable")
	add_to_group("interactable_npc")
	_build_worker()
	if work_mode == "roaming":
		walk_points = [global_position, global_position + Vector3(2.2, 0, -0.8), global_position + Vector3(1.2, 0, -2.8), global_position]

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
	if left_arm:
		var gesture := create_tween()
		gesture.tween_property(left_arm, "rotation:x", -0.85, 0.18)
		gesture.tween_property(left_arm, "rotation:x", 0.0, 0.3)
		gesture.tween_callback(func(): talking = false)
	else:
		get_tree().create_timer(0.8).timeout.connect(func(): talking = false)

func _physics_process(delta: float) -> void:
	idle_time += delta
	if visual_root:
		visual_root.position.y = 0.0
	if not talking and left_arm and right_arm:
		if work_mode == "seated":
			typing_time += delta
			left_arm.rotation.x = -0.58 + sin(typing_time * 8.0) * 0.055
			right_arm.rotation.x = -0.58 + cos(typing_time * 8.0) * 0.055
			left_arm.rotation.z = -0.12
			right_arm.rotation.z = 0.12
		else:
			left_arm.rotation.x = sin(idle_time * 1.3) * 0.035
			right_arm.rotation.x = -sin(idle_time * 1.3) * 0.035
	if work_mode == "roaming" and not talking and walk_points.size() > 1:
		if walk_pause > 0.0:
			walk_pause -= delta
		else:
			var target := walk_points[walk_target_index]
			var offset := target - global_position
			offset.y = 0.0
			if offset.length() < 0.18:
				walk_target_index = (walk_target_index + 1) % walk_points.size()
				walk_pause = 1.8
			else:
				var step := offset.normalized()
				global_position += step * minf(1.05 * delta, offset.length())
				rotation.y = atan2(-step.x, -step.z)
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
	add_child(visual_root)
	var model_file: String = String(CHARACTER_MODELS.get(display_name, "Business_Male_01.glb"))
	var model_resource := load(CHARACTER_ROOT + model_file)
	if model_resource is PackedScene:
		var model := (model_resource as PackedScene).instantiate()
		model.name = "MayaOfficeCharacter_" + display_name
		visual_root.add_child(model)
	else:
		push_warning("Maya's Office character model could not be loaded: " + model_file)
		var fallback := MeshInstance3D.new()
		var fallback_mesh := CapsuleMesh.new()
		fallback_mesh.radius = 0.28
		fallback_mesh.height = 1.7
		fallback.mesh = fallback_mesh
		visual_root.add_child(fallback)
	var tag := Label3D.new()
	tag.text = "%s  •  %s" % [display_name, role]
	tag.position.y = 2.05
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.font_size = 22
	tag.outline_size = 4
	visual_root.add_child(tag)
	var collision := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.3
	shape.height = 1.8
	collision.shape = shape
	collision.position.y = 0.9
	add_child(collision)
