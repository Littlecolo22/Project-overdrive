extends Area3D
class_name OverdriveInteractable

@export_enum("door", "seat", "cash_register", "weapon_pickup", "handshake", "computer", "subway_exit") var interaction_type := "door"
@export var prompt := "Interact"
@export var one_time := false
@export var cash_reward := 250
@export var weapon_name := "Assault Rifle"
@export var seat_height := 0.48
@export var hinge_angle_degrees := 92.0
@export var exit_destination := Vector3.ZERO

var used := false
var opened := false
var powered_on := false

func _ready() -> void:
	add_to_group("world_interactable")
	monitoring = true

func get_prompt() -> String:
	if interaction_type == "door":
		return "Close door" if opened else "Open door"
	if interaction_type == "seat":
		return "Sit down"
	if interaction_type == "cash_register":
		return "Take cash" if not used else "Empty register"
	if interaction_type == "weapon_pickup":
		return "Pick up " + weapon_name if not used else "Collected"
	if interaction_type == "handshake":
		return "Shake hands"
	if interaction_type == "computer":
		return "Turn off computer" if powered_on else "Use computer"
	if interaction_type == "subway_exit":
		return "Return to street"
	return prompt

func interact(actor: Node) -> void:
	if actor == null:
		return
	match interaction_type:
		"door":
			opened = not opened
			var target_rotation := rotation.y + deg_to_rad(-hinge_angle_degrees if opened else hinge_angle_degrees)
			var tween := create_tween()
			tween.tween_property(self, "rotation:y", target_rotation, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			_feedback(actor, "Door opened" if opened else "Door closed")
		"seat":
			if actor.has_method("sit_at"):
				actor.sit_at(global_transform * Vector3(0, seat_height, 0), global_rotation.y)
		"cash_register":
			if used:
				_feedback(actor, "The register is empty")
			else:
				used = true
				if actor.has_method("add_cash"):
					actor.add_cash(cash_reward)
				_feedback(actor, "Cash taken: $%d" % cash_reward)
		"weapon_pickup":
			if used:
				_feedback(actor, "Already collected")
			else:
				used = true
				if actor.has_method("add_weapon"):
					actor.add_weapon(weapon_name)
				visible = false
				monitoring = false
				_feedback(actor, weapon_name + " added to inventory")
		"handshake":
			if actor.has_method("perform_gesture"):
				actor.perform_gesture("handshake")
			_feedback(actor, "Handshake")
		"computer":
			powered_on = not powered_on
			_update_computer_screen()
			_feedback(actor, "Computer powered on" if powered_on else "Computer shut down")
		"subway_exit":
			if actor is Node3D:
				(actor as Node3D).global_position = exit_destination
				if actor is CharacterBody3D:
					(actor as CharacterBody3D).velocity = Vector3.ZERO
				_feedback(actor, "Back on the street")

func _feedback(actor: Node, message: String) -> void:
	if actor.has_method("show_interaction_message"):
		actor.show_interaction_message(message)

func _update_computer_screen() -> void:
	var screen := get_node_or_null("Visual/Screen") as MeshInstance3D
	if screen == null:
		return
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#3aa9d6") if powered_on else Color("#101b24")
	material.emission_enabled = powered_on
	material.emission = Color("#176b91")
	material.emission_energy_multiplier = 1.25 if powered_on else 0.0
	screen.material_override = material
