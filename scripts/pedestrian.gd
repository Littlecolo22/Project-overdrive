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
@export var hit_knockback_speed := 2.2
@export var enable_ragdoll_on_death := false
@export var death_fall_angle := 1.25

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
var _procedural_visual_root: Node3D
var _ragdoll_simulator: PhysicalBoneSimulator3D
var _last_impact_position := Vector3.ZERO
var _walk_phase := 0.0
var _legs: Array[Node3D] = []
var _arms: Array[Node3D] = []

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
	_walk_phase += delta * 7.2
	_update_procedural_gait()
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
		_last_impact_position = impact_world_position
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
	if not _play_clip(clip) and not _play_clip(hit_fallback_clip):
		_play_procedural_hit_reaction()
	var knockback := global_position - impact_world_position
	knockback.y = 0.0
	if knockback.length_squared() < 0.001:
		knockback = -global_transform.basis.z
	knockback = knockback.normalized()
	velocity.x = knockback.x * hit_knockback_speed
	velocity.z = knockback.z * hit_knockback_speed
	velocity.y = 0.35
	_reaction_lock = maxf(0.0, hit_reaction_lock_seconds)

## Stops patrol movement and plays a non-graphic collapse/death animation.
func die() -> void:
	if is_dead:
		return
	is_dead = true
	health = 0.0
	velocity = Vector3.ZERO
	collision_layer = 0
	if enable_ragdoll_on_death and _ragdoll_simulator != null:
		if _animation_player != null:
			_animation_player.stop()
		_ragdoll_simulator.physical_bones_start_simulation()
	elif not _play_clip(death_clip):
		_play_procedural_death_fall()

func revive(new_health: float = -1.0) -> void:
	if not is_dead:
		return
	is_dead = false
	health = max_health if new_health <= 0.0 else new_health
	collision_layer = 1
	_reaction_lock = 0.0
	if _ragdoll_simulator != null:
		_ragdoll_simulator.physical_bones_stop_simulation()
	if _procedural_visual_root != null:
		_procedural_visual_root.rotation = Vector3.ZERO
		_procedural_visual_root.position = Vector3.ZERO
	if _rigged_root != null:
		_rigged_root.rotation = Vector3.ZERO
		_rigged_root.position = Vector3.ZERO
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
	_ragdoll_simulator = _find_ragdoll_simulator(_rigged_root)
	if _animation_player == null:
		push_warning("OverdrivePedestrian: no AnimationPlayer found; keeping procedural fallback.")
		_rigged_root.queue_free()
		_rigged_root = null
		return
	if _procedural_visual_root != null:
		_procedural_visual_root.visible = false


func _find_ragdoll_simulator(node: Node) -> PhysicalBoneSimulator3D:
	if node is PhysicalBoneSimulator3D:
		return node as PhysicalBoneSimulator3D
	for child in node.get_children():
		var found := _find_ragdoll_simulator(child)
		if found != null:
			return found
	return null

func _play_procedural_hit_reaction() -> void:
	var visual := _rigged_root if _rigged_root != null else _procedural_visual_root
	if visual == null:
		return
	var tween := create_tween()
	tween.tween_property(visual, "rotation:x", -0.16, 0.07)
	tween.tween_property(visual, "rotation:x", 0.0, 0.18)

func _play_procedural_death_fall() -> void:
	var visual := _rigged_root if _rigged_root != null else _procedural_visual_root
	if visual == null:
		return
	var away := global_position - _last_impact_position
	away.y = 0.0
	var local_away := global_transform.basis.inverse() * away.normalized() if away.length_squared() > 0.001 else Vector3.BACK
	var fall_property := "rotation:z" if absf(local_away.x) > absf(local_away.z) else "rotation:x"
	var fall_sign := signf(local_away.x) if fall_property == "rotation:z" else signf(local_away.z)
	if is_zero_approx(fall_sign):
		fall_sign = 1.0
	var tween := create_tween()
	tween.tween_property(visual, fall_property, death_fall_angle * fall_sign, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(visual, "position:y", -0.45, 0.42)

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
	_procedural_visual_root = Node3D.new()
	_procedural_visual_root.name = "ProceduralPedestrianVisual"
	add_child(_procedural_visual_root)
	var shirt := StandardMaterial3D.new()
	shirt.albedo_color = [Color("#547b9a"),Color("#8b5c48"),Color("#657b55"),Color("#765d88"),Color("#9b9c70"),Color("#353f52")][randi()%6]
	shirt.roughness=0.78
	var pants_mat:=StandardMaterial3D.new()
	pants_mat.albedo_color=[Color("#293542"),Color("#45474a"),Color("#5c4939"),Color("#354d42")][randi()%4]
	var shoe_mat:=StandardMaterial3D.new()
	shoe_mat.albedo_color=Color("#242529")
	var skin:=StandardMaterial3D.new()
	skin.albedo_color=[Color("#f0c9a5"),Color("#d9a883"),Color("#bd8c6b"),Color("#946348"),Color("#6f4b36")][randi()%5]
	var hair_mat:=StandardMaterial3D.new()
	hair_mat.albedo_color=[Color("#1c1b1a"),Color("#463127"),Color("#6b4c2f"),Color("#a17a4a")][randi()%4]
	_torso=MeshInstance3D.new()
	var torso_mesh:=CapsuleMesh.new()
	torso_mesh.radius=0.28
	torso_mesh.height=1.0
	_torso.mesh=torso_mesh
	_torso.position.y=0.98
	_torso.material_override=shirt
	_procedural_visual_root.add_child(_torso)
	_head=MeshInstance3D.new()
	var head_mesh:=SphereMesh.new()
	head_mesh.radius=0.19
	head_mesh.height=0.38
	_head.mesh=head_mesh
	_head.position.y=1.62
	_head.material_override=skin
	_procedural_visual_root.add_child(_head)
	var hair:=MeshInstance3D.new()
	var hair_mesh:=SphereMesh.new()
	hair_mesh.radius=0.205
	hair_mesh.height=0.18
	hair.mesh=hair_mesh
	hair.position.y=1.80
	hair.material_override=hair_mat
	_procedural_visual_root.add_child(hair)
	for side in [-1.0,1.0]:
		var leg:=Node3D.new()
		leg.name="Leg_L" if side<0 else "Leg_R"
		leg.position=Vector3(side*0.14,0.58,0.0)
		_procedural_visual_root.add_child(leg)
		var leg_mesh:=MeshInstance3D.new()
		var leg_box:=BoxMesh.new()
		leg_box.size=Vector3(0.19,0.58,0.22)
		leg_mesh.mesh=leg_box
		leg_mesh.position.y=-0.25
		leg_mesh.material_override=pants_mat
		leg.add_child(leg_mesh)
		var shoe:=MeshInstance3D.new()
		var shoe_box:=BoxMesh.new()
		shoe_box.size=Vector3(0.23,0.13,0.34)
		shoe.mesh=shoe_box
		shoe.position=Vector3(0,-0.55,-0.05)
		shoe.material_override=shoe_mat
		leg.add_child(shoe)
		_legs.append(leg)
		var arm:=Node3D.new()
		arm.name="Arm_L" if side<0 else "Arm_R"
		arm.position=Vector3(side*0.34,1.20,0)
		_procedural_visual_root.add_child(arm)
		var sleeve:=MeshInstance3D.new()
		var sleeve_mesh:=CapsuleMesh.new()
		sleeve_mesh.radius=0.12
		sleeve_mesh.height=0.54
		sleeve.mesh=sleeve_mesh
		sleeve.position.y=-0.25
		sleeve.material_override=shirt
		arm.add_child(sleeve)
		var hand:=MeshInstance3D.new()
		var hand_mesh:=SphereMesh.new()
		hand_mesh.radius=0.09
		hand.mesh=hand_mesh
		hand.position.y=-0.54
		hand.material_override=skin
		arm.add_child(hand)
		_arms.append(arm)
	# Random backpack creates a recognizable silhouette for some pedestrians.
	if randi()%5==0:
		var bag:=MeshInstance3D.new()
		var bag_mesh:=BoxMesh.new()
		bag_mesh.size=Vector3(0.42,0.55,0.22)
		bag.mesh=bag_mesh
		bag.position=Vector3(0,1.05,0.30)
		bag.material_override=pants_mat
		_procedural_visual_root.add_child(bag)
	var collision:=CollisionShape3D.new()
	var shape:=CapsuleShape3D.new()
	shape.radius=0.28
	shape.height=1.8
	collision.shape=shape
	collision.position.y=0.9
	add_child(collision)

func _update_procedural_gait() -> void:
	if _procedural_visual_root==null or _rigged_root!=null or is_dead:
		return
	var moving:=absf(velocity.x)+absf(velocity.z)>0.1 and _reaction_lock<=0.0
	var stride:=sin(_walk_phase)*0.45 if moving else 0.0
	for i in range(_legs.size()):
		_legs[i].rotation.x=stride if i==0 else -stride
	for i in range(_arms.size()):
		_arms[i].rotation.x=-stride if i==0 else stride
