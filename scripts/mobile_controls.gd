extends Control
class_name OverdriveMobileControls

signal move_changed(value: Vector2)
signal look_changed(delta: Vector2)
signal jump_pressed
signal camera_pressed
signal sprint_changed(enabled: bool)
signal interact_pressed
signal shoot_pressed

var joystick_touch := -1
var look_touch := -1
var joystick_center := Vector2(145, 0)
var joystick_value := Vector2.ZERO
var sprint_enabled := false
var jump_button: Button
var camera_button: Button
var sprint_button: Button
var interact_button: Button
var shoot_button: Button

func _ready() -> void:
	add_to_group("mobile_controls")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not OS.has_feature("mobile"):
		visible = false
	jump_button = _make_button("JUMP", Vector2(0.88, 0.78), Vector2(94, 58))
	jump_button.pressed.connect(func(): jump_pressed.emit())
	camera_button = _make_button("VIEW: THIRD", Vector2(0.88, 0.61), Vector2(112, 52))
	camera_button.pressed.connect(func(): camera_pressed.emit())
	interact_button = _make_button("ENTER / EXIT", Vector2(0.73, 0.65), Vector2(116, 48))
	interact_button.pressed.connect(func(): interact_pressed.emit())
	shoot_button = _make_button("FIRE", Vector2(0.88, 0.43), Vector2(104, 52))
	shoot_button.pressed.connect(func(): shoot_pressed.emit())
	shoot_button.visible = false
	sprint_button = _make_button("SPRINT", Vector2(0.73, 0.82), Vector2(104, 52))
	sprint_button.toggle_mode = true
	sprint_button.toggled.connect(func(enabled: bool):
		sprint_enabled = enabled
		sprint_changed.emit(enabled)
	)

func set_interaction_prompt(caption: String) -> void:
	if interact_button:
		interact_button.text = caption

func set_camera_prompt(caption: String) -> void:
	if camera_button:
		camera_button.text = caption

func set_weapon_available(available: bool) -> void:
	if shoot_button:
		shoot_button.visible = available

func _make_button(caption: String, anchor: Vector2, button_size: Vector2) -> Button:
	var button := Button.new()
	button.text = caption
	button.size = button_size
	button.anchor_left = anchor.x
	button.anchor_right = anchor.x
	button.anchor_top = anchor.y
	button.anchor_bottom = anchor.y
	button.offset_left = -button_size.x * 0.5
	button.offset_right = button_size.x * 0.5
	button.offset_top = -button_size.y * 0.5
	button.offset_bottom = button_size.y * 0.5
	button.add_theme_font_size_override("font_size", 16)
	add_child(button)
	return button

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		joystick_center = Vector2(145, size.y - 150)
		queue_redraw()

func _draw() -> void:
	if not OS.has_feature("mobile"):
		return
	draw_circle(joystick_center, 82.0, Color(0.04, 0.08, 0.12, 0.34))
	draw_arc(joystick_center, 82.0, 0.0, TAU, 48, Color(0.75, 0.88, 0.95, 0.65), 3.0)
	draw_circle(joystick_center + joystick_value * 55.0, 31.0, Color(0.45, 0.75, 0.9, 0.8))

func _input(event: InputEvent) -> void:
	if not OS.has_feature("mobile"):
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x < size.x * 0.42 and event.position.y > size.y * 0.48:
				joystick_touch = event.index
				_update_joystick(event.position)
			elif event.position.x > size.x * 0.42 and event.position.x < size.x * 0.65 and event.position.y < size.y - 175:
				look_touch = event.index
		else:
			if event.index == joystick_touch:
				joystick_touch = -1
				joystick_value = Vector2.ZERO
				move_changed.emit(Vector2.ZERO)
				queue_redraw()
			if event.index == look_touch:
				look_touch = -1
	elif event is InputEventScreenDrag:
		if event.index == joystick_touch:
			_update_joystick(event.position)
		elif event.index == look_touch:
			look_changed.emit(event.relative)

func _update_joystick(position: Vector2) -> void:
	var offset := position - joystick_center
	joystick_value = offset.limit_length(82.0) / 82.0
	move_changed.emit(joystick_value)
	queue_redraw()
