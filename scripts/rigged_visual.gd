extends Node3D
class_name OverdriveRiggedVisual
## Optional visual/animation adapter for imported GLB characters and animals.
## Keep gameplay behavior in the existing player, pedestrian and animal controllers.

@export_node_path("AnimationPlayer") var animation_player_path: NodePath = ^"AnimationPlayer"
@export var idle_animation: StringName = &""
@export var walk_animation: StringName = &""
@export var run_animation: StringName = &""
@export var sit_animation: StringName = &""
@export var pet_animation: StringName = &""
@export var play_animation: StringName = &""
@export var blend_time := 0.18
@export var minimum_playback_rate := 0.65
@export var maximum_playback_rate := 1.5

var _player: AnimationPlayer
var _current_locomotion: StringName = &""

func _ready() -> void:
	_player = get_node_or_null(animation_player_path) as AnimationPlayer
	if _player == null:
		push_warning("OverdriveRiggedVisual: AnimationPlayer was not found at %s" % animation_player_path)
		return
	_play_if_available(idle_animation, blend_time)

func play_locomotion(state: StringName, movement_speed: float = 1.0) -> void:
	var animation_name: StringName
	match state:
		&"run":
			animation_name = run_animation if _has_animation(run_animation) else walk_animation
		&"walk":
			animation_name = walk_animation
		_:
			animation_name = idle_animation
	if animation_name == &"" or not _has_animation(animation_name):
		return
	if _current_locomotion != animation_name:
		_current_locomotion = animation_name
	var rate := clampf(absf(movement_speed), minimum_playback_rate, maximum_playback_rate)
	if _player.current_animation != String(animation_name) or not _player.is_playing():
		_player.play(animation_name, blend_time, rate)
	else:
		_player.speed_scale = rate

func play_action(action: StringName) -> bool:
	var animation_name: StringName
	match action:
		&"sit":
			animation_name = sit_animation
		&"pet":
			animation_name = pet_animation
		&"play":
			animation_name = play_animation
		_:
			return false
	if not _has_animation(animation_name):
		return false
	_player.play(animation_name, blend_time)
	return true

func play_named(animation_name: StringName, playback_rate: float = 1.0) -> bool:
	if not _has_animation(animation_name):
		return false
	_player.play(animation_name, blend_time, clampf(playback_rate, minimum_playback_rate, maximum_playback_rate))
	return true

func stop_animation() -> void:
	if _player != null:
		_player.stop()
	_current_locomotion = &""

func has_clip(animation_name: StringName) -> bool:
	return _has_animation(animation_name)

func _has_animation(animation_name: StringName) -> bool:
	return _player != null and animation_name != &"" and _player.has_animation(animation_name)

func _play_if_available(animation_name: StringName, fade: float) -> void:
	if _has_animation(animation_name):
		_player.play(animation_name, fade)
