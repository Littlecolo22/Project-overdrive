extends Area3D
class_name OverdriveInteriorInteractable

@export_enum("elevator", "bed", "exit") var action := "elevator"
@export var target_position := Vector3.ZERO
@export var floor_index := 0
@export var floor_count := 1
@export var elevator_controller_path: NodePath

func _ready() -> void:
	add_to_group("world_interactable")
	monitoring = true

func get_prompt() -> String:
	match action:
		"elevator":
			return "Call elevator - Floor %d" % (floor_index + 1)
		"bed":
			return "Lie down in bed"
		"exit":
			return "Exit building"
	return "Interact"

func interact(actor: Node) -> void:
	if actor == null or not actor is Node3D:
		return
	match action:
		"elevator":
			var controller := get_node_or_null(elevator_controller_path)
			if controller != null and controller.has_method("call_from_floor"):
				controller.call_from_floor(actor, floor_index)
			else:
				_feedback(actor, "Elevator is unavailable")

		"bed":
			if actor.has_method("lie_on_bed"):
				actor.lie_on_bed(target_position, 0.0)
		"exit":
			(actor as Node3D).global_position = target_position
			if actor is CharacterBody3D:
				(actor as CharacterBody3D).velocity = Vector3.ZERO
			_feedback(actor, "Exited building")

func _feedback(actor: Node, message: String) -> void:
	if actor.has_method("show_interaction_message"):
		actor.show_interaction_message(message)
