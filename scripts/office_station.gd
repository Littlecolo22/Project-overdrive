extends Area3D
class_name OverdriveOfficeStation

@export_enum("computer", "meeting") var station_type := "computer"
@export var station_name := "Office station"
var active := false
var screen: MeshInstance3D

func _ready() -> void:
	add_to_group("world_interactable")
	monitoring = true
	if station_type == "computer":
		screen = get_node_or_null("Visual/Screen") as MeshInstance3D

func get_prompt() -> String:
	if station_type == "computer":
		return "Shut down %s" % station_name if active else "Use %s" % station_name
	return "Start meeting at %s" % station_name

func interact(actor: Node) -> void:
	active = not active
	if screen:
		var material := StandardMaterial3D.new()
		material.albedo_color = Color("#43c9ef") if active else Color("#102c3b")
		material.emission_enabled = active
		material.emission = Color("#1687b0")
		material.emission_energy_multiplier = 1.4 if active else 0.0
		screen.material_override = material
	var message := "%s %s" % [station_name, "is ready" if active else "has been closed"]
	if station_type == "meeting":
		message = "Meeting started: %s" % station_name if active else "Meeting ended: %s" % station_name
	if actor and actor.has_method("show_interaction_message"):
		actor.show_interaction_message(message)
