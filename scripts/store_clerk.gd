extends CharacterBody3D
class_name OverdriveStoreClerk

var character_name := "Jordan"
var relationship := 0
var greeted := false
var handshake_count := 0
var conversation_count := 0
var player_ref: Node3D
var message_tag: Label3D
var health := 100.0
var is_dead := false
var _death_tween: Tween

func _ready() -> void:
	add_to_group("interactable_npc")
	add_to_group("world_interactable")
	add_to_group("pedestrians")
	_build_name_tag()


func apply_damage(amount: float, impact_world_position: Vector3, fatal: bool = false) -> void:
	if is_dead or amount <= 0.0:
		return
	health = maxf(0.0, health - amount)
	if fatal or health <= 0.0:
		die(impact_world_position)
		return
	var away := global_position - impact_world_position
	away.y = 0.0
	if away.length_squared() > 0.001:
		var shove := away.normalized() * 1.1
		var tween := create_tween()
		tween.tween_property(self, "position", position + shove, 0.12)
		tween.tween_property(self, "position", position, 0.22)
	rotation.x = -0.12
	var flinch := create_tween()
	flinch.tween_property(self, "rotation:x", 0.0, 0.22)

func die(impact_world_position: Vector3 = Vector3.ZERO) -> void:
	if is_dead:
		return
	is_dead = true
	health = 0.0
	collision_layer = 0
	var away := global_position - impact_world_position
	var fall_rotation := 1.2 if away.z >= 0.0 else -1.2
	_death_tween = create_tween()
	_death_tween.tween_property(self, "rotation:x", fall_rotation, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_death_tween.parallel().tween_property(self, "position:y", -0.45, 0.42)
	if message_tag:
		message_tag.visible = false

func revive(new_health: float = 100.0) -> void:
	if not is_dead:
		return
	is_dead = false
	health = maxf(1.0, new_health)
	collision_layer = 1
	rotation = Vector3.ZERO
	position.y = 0.0
	if message_tag:
		message_tag.visible = true

func get_prompt() -> String:
	if is_dead:
		return ""
	if not greeted:
		return "Greet Jordan"
	if handshake_count == 0:
		return "Shake hands"
	return "Talk to Jordan"

	
func interact(actor: Node) -> void:
	if actor == null or is_dead:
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
