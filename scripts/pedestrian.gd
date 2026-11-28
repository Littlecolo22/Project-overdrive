extends CharacterBody3D
class_name OverdrivePedestrian

@export var walk_speed := 1.35
@export var patrol_distance := 12.0
@export var patrol_axis := Vector3(1, 0, 0)
@export var max_health := 100.0
@export var rigged_model_scene: PackedScene
@export var rigged_model_scale := Vector3.ONE
@export var idle_clip: StringName = &""
@export var walk_clip: StringName = &""
@export var hit_front_clip: StringName = &""
@export var hit_back_clip: StringName = &""
@export var hit_left_clip: StringName = &""
@export var hit_right_clip: StringName = &""
@export var hit_fallback_clip: StringName = &""
@export var death_clip: StringName = &""
@export var animation_blend := 0.12
@export var hit_reaction_lock_seconds := 0.55

var origin := Vector3.ZERO
var normalized_axis := Vector3.RIGHT
var direction := 1.0
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var health := 100.0
var is_dead := false
var _reaction_lock := 0.0
var _rigged_root: Node3D
var _animation_player: AnimationPlayer
var _torso: MeshInstance3D
var _head: MeshInstance3D

func _ready() -> void:
	add_to_group("pedestrians")
	health = max_health
	origin = global_position
	normalized_axis = patrol_axis.normalized()
	if normalized_axis.length_squared() < 0.001:
		normalized_axis = Vector3.RIGHT
	rotation.y = atan2(-normalized_axis.x, -normalized_axis.z)
	_build_person()
	_load_rigged_model()
	_play_clip(idle_clip)

func _physics_process(delta: float) -> void:
	if is_dead:
		velocity.x = move_toward(velocity.x, 0.0, walk_speed * 5.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, walk_speed * 5.0 * delta)
		if not is_on_floor():
			velocity.y -= gravity * delta
		else:
			velocity.y = -0.1
		move_and_slide()
		return

	if _reaction_lock > 0.0:
		_reaction_lock = maxf(0.0, _reaction_lock - delta)
		velocity.x = move_toward(velocity.x, 0.0, walk_speed * 8.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, walk_speed * 8.0 * delta)
	else:
		var travelled := (global_position - origin).dot(normalized_axis)
		if absf(travelled) >= patrol_distance:
			direction *= -1.0
			rotation.y = atan2(-normalized_axis.x * direction, -normalized_axis.z * direction)
		velocity.x = normalized_axis.x * direction * walk_speed
		velocity.z = normalized_axis.z * direction * walk_speed
		if absf(velocity.x) + absf(velocity.z) > 0.05:
			_play_clip(walk_clip)

	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = -0.1
	move_and_slide()

## Call this from the game's weapon/projectile damage system.
## impact_world_position is the world-space point where the hit landed.
func apply_damage(amount: float, impact_world_position: Vector3, fatal: bool = false) -> void:
	if is_dead or amount <= 0.0:
		return
	health = maxf(0.0, health - amount)
	if fatal or health <= 0.0:
		die()
		return
	_play_hit_reaction(impact_world_position)

func _play_hit_reaction(impact_world_position: Vector3) -> void:
	var local_impact := global_transform.basis.inverse() * (impact_world_position - global_position)
	var clip := hit_fallback_clip
	if absf(local_impact.x) > absf(local_impact.z):
		clip = hit_right_clip if local_impact.x > 0.0 else hit_left_clip
	else:
		clip = hit_front_clip if local_impact.z < 0.0 else hit_back_clip
	if not _play_clip(clip):
		_play_clip(hit_fallback_clip)
	_reaction_lock = maxf(0.0, hit_reaction_lock_seconds)

## Stops patrol movement and plays a non-graphic collapse/death animation.
func die() -> void:
	if is_dead:
		return
	is_dead = true
	health = 0.0
	velocity = Vector3.ZERO
	collision_layer = 0
	_play_clip(death_clip)

func revive(new_health: float = -1.0) -> void:
	if not is_dead:
		return
	is_dead = false
	health = max_health if new_health <= 0.0 else new_health
	collision_layer = 1
	_reaction_lock = 0.0
	_play_clip(idle_clip)

func _load_rigged_model() -> void:
	if rigged_model_scene == null:
		return
	var instance := rigged_model_scene.instantiate()
	if not (instance is Node3D):
		push_warning("OverdrivePedestrian: rigged model root must be Node3D; keeping procedural fallback.")
		instance.queue_free()
		return
	_rigged_root = instance as Node3D
	_rigged_root.name = "RiggedPedestrianVisual"
	_rigged_root.scale = rigged_model_scale
	add_child(_rigged_root)
	_animation_player = _find_animation_player(_rigged_root)
	if _animation_player == null:
		push_warning("OverdrivePedestrian: no AnimationPlayer found; keeping procedural fallback.")
		_rigged_root.queue_free()
		_rigged_root = null
		return
	if _torso != null:
		_torso.visible = false
	if _head != null:
		_head.visible = false

func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for child in node.get_children():
		var found := _find_animation_player(child)
		if found != null:
			return found
	return null

func _play_clip(clip: StringName) -> bool:
	if _animation_player == null or not is_instance_valid(_animation_player) or clip == &"":
		return false
	if not _animation_player.has_animation(clip):
		return false
	if _animation_player.current_animation != clip:
		_animation_player.play(clip, animation_blend)
	return true

func _build_person() -> void:
	var shirt := StandardMaterial3D.new()
	shirt.albedo_color = [Color("#547b9a"), Color("#8b5c48"), Color("#657b55"), Color("#765d88")][randi() % 4]
	_torso = MeshInstance3D.new()
	var torso_mesh := CapsuleMesh.new()
	torso_mesh.radius = 0.28
	torso_mesh.height = 1.0
	_torso.mesh = torso_mesh
	_torso.position.y = 0.95
	_torso.material_override = shirt
	add_child(_torso)
	_head = MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.19
	head_mesh.height = 0.38
	_head.mesh = head_mesh
	_head.position.y = 1.62
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color("#bd8c6b")
	_head.material_override = skin
	add_child(_head)
	var collision := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.28
	shape.height = 1.8
	collision.shape = shape
	collision.position.y = 0.9
	add_child(collision)
