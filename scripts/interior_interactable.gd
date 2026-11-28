extends Area3D
class_name OverdriveInteriorInteractable

@export_enum("elevator", "bed", "exit") var action := "elevator"
@export var target_position := Vector3.ZERO
@export var floor_index := 0
@export var floor_count := 1

func _ready() -> void:
	add_to_group("world_interactable")
	monitoring = true

func get_prompt() -> String:
	match action:
		"elevator":
			return "Elevator - Floor %d" % (floor_index + 1)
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
			var next_floor := (floor_index + 1) % maxi(1, floor_count)
			var destination := target_position
			destination.y += float(next_floor) * 4.5 + 1.0
			(actor as Node3D).global_position = destination
			if actor is CharacterBody3D:
				(actor as CharacterBody3D).velocity = Vector3.ZERO
			_feedback(actor, "Elevator: Floor %d" % (next_floor + 1))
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
