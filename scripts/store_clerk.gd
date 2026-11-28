extends CharacterBody3D
class_name OverdriveStoreClerk

var character_name := "Jordan"
var relationship := 0
var greeted := false
var handshake_count := 0
var conversation_count := 0
var player_ref: Node3D
var message_tag: Label3D

func _ready() -> void:
	add_to_group("interactable_npc")
	add_to_group("world_interactable")
	_build_name_tag()

func get_prompt() -> String:
	if not greeted:
		return "Greet Jordan"
	if handshake_count == 0:
		return "Shake hands"
	return "Talk to Jordan"

func interact(actor: Node) -> void:
	if actor == null:
		return
	player_ref = actor as Node3D
	if player_ref:
		player_ref.face_position(global_position)
		face_position(player_ref.global_position)
	if not greeted:
		greeted = true
		relationship += 1
		_respond(actor, "Hey there. Welcome in.")
		return
	if handshake_count == 0:
		handshake_count += 1
		relationship += 2
		if actor.has_method("perform_gesture"):
			actor.perform_gesture("handshake")
		_respond(actor, "Good to meet you. I'm Jordan.")
		return
	conversation_count += 1
	if conversation_count % 3 == 1:
		_respond(actor, "Quiet day so far. Need help finding anything?")
	elif conversation_count % 3 == 2:
		_respond(actor, "I work here most evenings. What brings you around?")
	else:
		_respond(actor, "All right, I'll let you get back to it.")

func face_position(target: Vector3) -> void:
	var direction := target - global_position
	direction.y = 0.0
	if direction.length_squared() > 0.01:
		rotation.y = atan2(-direction.x, -direction.z)

func _respond(actor: Node, words: String) -> void:
	if actor.has_method("show_interaction_message"):
		actor.show_interaction_message(character_name + ": " + words)
	if message_tag:
		message_tag.text = words

func _build_name_tag() -> void:
	message_tag = Label3D.new()
	message_tag.name = "ClerkDialogue"
	message_tag.text = character_name + "  •  Store Clerk"
	message_tag.position = Vector3(0, 2.35, 0)
	message_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	message_tag.font_size = 24
	message_tag.outline_size = 5
	add_child(message_tag)
