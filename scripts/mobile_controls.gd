extends Control
class_name OverdriveMobileControls

signal move_changed(value: Vector2)
signal look_changed(delta: Vector2)
signal jump_pressed
signal camera_pressed
signal sprint_changed(enabled: bool)
signal interact_pressed
signal shoot_pressed
signal aim_changed(enabled: bool)
signal crouch_pressed
signal prone_pressed
signal reload_pressed

var joystick_touch := -1
var look_touch := -1
var joystick_center := Vector2(150, 0)
var joystick_value := Vector2.ZERO
var sprint_enabled := false
var jump_button: Button
var camera_button: Button
var sprint_button: Button
var interact_button: Button
var shoot_button: Button
var aim_button: Button
var crouch_button: Button
var prone_button: Button
var reload_button: Button

func _ready() -> void:
	add_to_group("mobile_controls")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not OS.has_feature("mobile"):
		visible = false
	jump_button = _make_button("JUMP", Vector2(0.91, 0.78), Vector2(84, 58))
	jump_button.pressed.connect(func(): jump_pressed.emit())
	camera_button = _make_button("VIEW", Vector2(0.91, 0.60), Vector2(84, 48))
	camera_button.pressed.connect(func(): camera_pressed.emit())
	interact_button = _make_button("INTERACT", Vector2(0.73, 0.68), Vector2(106, 48))
	interact_button.pressed.connect(func(): interact_pressed.emit())
	shoot_button = _make_button("FIRE", Vector2(0.91, 0.43), Vector2(92, 60))
	shoot_button.pressed.connect(func(): shoot_pressed.emit())
	shoot_button.visible = false
	aim_button = _make_button("AIM", Vector2(0.79, 0.43), Vector2(76, 48))
	aim_button.toggle_mode = true
	aim_button.visible = false
	aim_button.toggled.connect(func(enabled: bool): aim_changed.emit(enabled))
	sprint_button = _make_button("SPRINT", Vector2(0.27, 0.84), Vector2(94, 48))
	sprint_button.toggle_mode = true
	sprint_button.toggled.connect(func(enabled: bool):
		sprint_enabled = enabled
		sprint_changed.emit(enabled)
	)
	crouch_button = _make_button("CROUCH", Vector2(0.79, 0.80), Vector2(80, 46))
	crouch_button.pressed.connect(func(): crouch_pressed.emit())
	prone_button = _make_button("PRONE", Vector2(0.79, 0.91), Vector2(80, 46))
	prone_button.pressed.connect(func(): prone_pressed.emit())
	reload_button = _make_button("RELOAD", Vector2(0.91, 0.91), Vector2(84, 46))
	reload_button.visible = false
	reload_button.pressed.connect(func(): reload_pressed.emit())

func set_interaction_prompt(caption: String) -> void:
	if interact_button: interact_button.text = caption

func set_camera_prompt(caption: String) -> void:
	if camera_button: camera_button.text = caption

func set_weapon_available(available: bool) -> void:
	if shoot_button: shoot_button.visible = available
	if aim_button: aim_button.visible = available
	if reload_button: reload_button.visible = available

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
	button.add_theme_font_size_override("font_size", 14)
	button.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0))
	button.add_theme_stylebox_override("normal", _button_style(Color(0.06, 0.12, 0.18, 0.68)))
	button.add_theme_stylebox_override("pressed", _button_style(Color(0.10, 0.42, 0.58, 0.86)))
	button.add_theme_stylebox_override("hover", _button_style(Color(0.12, 0.28, 0.38, 0.8)))
	add_child(button)
	return button

func _button_style(fill: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = Color(0.68, 0.84, 0.96, 0.65)
	style.set_border_width_all(2)
	style.set_corner_radius_all(18)
	style.content_margin_left = 7
	style.content_margin_right = 7
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	return style

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		joystick_center = Vector2(150, size.y - 155)
		queue_redraw()

func _draw() -> void:
	if not OS.has_feature("mobile"): return
	draw_circle(joystick_center, 78.0, Color(0.04, 0.08, 0.12, 0.34))
	draw_arc(joystick_center, 78.0, 0.0, TAU, 48, Color(0.75, 0.88, 0.95, 0.65), 3.0)
	draw_circle(joystick_center + joystick_value * 52.0, 29.0, Color(0.45, 0.75, 0.9, 0.8))

func _is_control_zone(point: Vector2) -> bool:
	for control in [jump_button, camera_button, interact_button, shoot_button, aim_button, sprint_button, crouch_button, prone_button, reload_button]:
		if control and control.visible and control.get_global_rect().has_point(point):
			return true
	return false

func _input(event: InputEvent) -> void:
	if not OS.has_feature("mobile"): return
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x < size.x * 0.42 and event.position.y > size.y * 0.48:
				joystick_touch = event.index
				_update_joystick(event.position)
			elif event.position.x > size.x * 0.45 and not _is_control_zone(event.position):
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
	joystick_value = offset.limit_length(78.0) / 78.0
	move_changed.emit(joystick_value)
	queue_redraw()
