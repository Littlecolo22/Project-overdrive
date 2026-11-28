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
signal sensitivity_changed(value: float)

var joystick_touch := -1
var look_touch := -1
var layout_touch := -1
var joystick_center := Vector2(150, 0)
var joystick_value := Vector2.ZERO
var sprint_enabled := false
var edit_layout := false
var toolbar_expanded := false
var hud_scale := 1.0
var look_sensitivity := 0.004
var drag_control: Control
var drag_offset := Vector2.ZERO
var config := ConfigFile.new()
const CONFIG_PATH := "user://mobile_controls.cfg"
const CONTROL_KEYS := ["jump","camera","interact","shoot","aim","sprint","crouch","prone","reload"]
var jump_button: Button
var camera_button: Button
var sprint_button: Button
var interact_button: Button
var shoot_button: Button
var aim_button: Button
var crouch_button: Button
var prone_button: Button
var reload_button: Button
var toolbar: HBoxContainer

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
	aim_button.toggled.connect(func(on: bool): aim_changed.emit(on))
	sprint_button = _make_button("SPRINT", Vector2(0.27, 0.84), Vector2(94, 48))
	sprint_button.toggle_mode = true
	sprint_button.toggled.connect(func(on: bool):
		sprint_enabled = on
		sprint_changed.emit(on)
	)
	crouch_button = _make_button("CROUCH", Vector2(0.79, 0.80), Vector2(80, 46))
	crouch_button.pressed.connect(func(): crouch_pressed.emit())
	prone_button = _make_button("PRONE", Vector2(0.79, 0.91), Vector2(80, 46))
	prone_button.pressed.connect(func(): prone_pressed.emit())
	reload_button = _make_button("RELOAD", Vector2(0.91, 0.91), Vector2(84, 46))
	reload_button.visible = false
	reload_button.pressed.connect(func(): reload_pressed.emit())
	_build_toolbar()
	_load_settings()

func _build_toolbar() -> void:
	toolbar = HBoxContainer.new()
	toolbar.anchor_left = 0.5
	toolbar.anchor_right = 0.5
	toolbar.anchor_top = 0.02
	toolbar.anchor_bottom = 0.02
	toolbar.offset_left = -225
	toolbar.offset_right = 225
	toolbar.offset_top = 0
	toolbar.offset_bottom = 42
	toolbar.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(toolbar)
	_toolbar_button("EDIT HUD", func(): _edit_toggle())
	_toolbar_button("2 THUMB", func(): _preset_two_thumb())
	_toolbar_button("4 FINGER", func(): _preset_four_finger())
	_toolbar_button("SIZE -", func(): _scale_hud(0.9))
	_toolbar_button("SIZE +", func(): _scale_hud(1.1))
	_toolbar_button("SENS -", func(): _set_sensitivity(look_sensitivity - 0.0005))
	_toolbar_button("SENS +", func(): _set_sensitivity(look_sensitivity + 0.0005))
	_toolbar_button("SAVE", func(): _save_settings())
	_toolbar_button("DONE", func(): _set_edit(false))
	toolbar.visible = OS.has_feature("mobile")
	for idx in range(1, toolbar.get_child_count()):
		toolbar.get_child(idx).visible = false

func _toolbar_button(caption: String, callback: Callable) -> void:
	var b := Button.new()
	b.text = caption
	b.custom_minimum_size = Vector2(46, 36)
	b.add_theme_font_size_override("font_size", 9)
	b.pressed.connect(callback)
	toolbar.add_child(b)

func _edit_toggle() -> void:
	toolbar_expanded = not toolbar_expanded
	for idx in range(1, toolbar.get_child_count()):
		toolbar.get_child(idx).visible = toolbar_expanded
	_set_edit(toolbar_expanded)

func _set_edit(on: bool) -> void:
	edit_layout = on
	if not on:
		toolbar_expanded = false
		for idx in range(1, toolbar.get_child_count()):
			toolbar.get_child(idx).visible = false
	for c in _all_controls():
		if c and c.visible:
			c.modulate = Color(1.0, 0.83, 0.52) if on else Color.WHITE
	if toolbar and toolbar.get_child_count() > 0:
		toolbar.get_child(0).text = "DONE" if on else "HUD SETUP"

func _all_controls() -> Array:
	return [jump_button,camera_button,interact_button,shoot_button,aim_button,sprint_button,crouch_button,prone_button,reload_button]

func _preset_two_thumb() -> void:
	_apply_anchors([Vector2(0.91,0.78),Vector2(0.91,0.60),Vector2(0.73,0.68),Vector2(0.91,0.43),Vector2(0.79,0.43),Vector2(0.27,0.84),Vector2(0.79,0.80),Vector2(0.79,0.91),Vector2(0.91,0.91)])
	_save_settings()

func _preset_four_finger() -> void:
	_apply_anchors([Vector2(0.94,0.72),Vector2(0.91,0.58),Vector2(0.70,0.62),Vector2(0.20,0.23),Vector2(0.82,0.40),Vector2(0.25,0.79),Vector2(0.80,0.75),Vector2(0.80,0.89),Vector2(0.92,0.88)])
	_save_settings()

func _apply_anchors(anchors: Array) -> void:
	for i in range(mini(anchors.size(), CONTROL_KEYS.size())):
		var c: Control = get(CONTROL_KEYS[i] + "_button")
		if c: _set_anchor(c, anchors[i])

func _set_anchor(c: Control, a: Vector2) -> void:
	if not c: return
	c.anchor_left=a.x
	c.anchor_right=a.x
	c.anchor_top=a.y
	c.anchor_bottom=a.y
	c.offset_left=-c.size.x*0.5
	c.offset_right=c.size.x*0.5
	c.offset_top=-c.size.y*0.5
	c.offset_bottom=c.size.y*0.5

func _scale_hud(multiplier: float) -> void:
	hud_scale=clampf(hud_scale*multiplier,0.65,1.55)
	for c in _all_controls():
		if c:
			c.size=c.size*multiplier
			_set_anchor(c,Vector2(c.anchor_left,c.anchor_top))
	_save_settings()

func _set_sensitivity(value: float) -> void:
	look_sensitivity=clampf(value,0.001,0.012)
	sensitivity_changed.emit(look_sensitivity)
	_save_settings()

func _load_settings() -> void:
	if config.load(CONFIG_PATH)!=OK: return
	hud_scale=clampf(float(config.get_value("hud","scale",1.0)),0.65,1.55)
	look_sensitivity=clampf(float(config.get_value("hud","sensitivity",0.004)),0.001,0.012)
	for key in CONTROL_KEYS:
		var c: Control=get(key+"_button")
		if c==null: continue
		var anchor: Vector2=config.get_value("positions",key,Vector2(c.anchor_left,c.anchor_top))
		var base_size: Vector2=config.get_value("sizes",key,c.size)
		c.size=base_size*hud_scale
		_set_anchor(c,anchor)
	sensitivity_changed.emit(look_sensitivity)

func _save_settings() -> void:
	config.set_value("hud","scale",hud_scale)
	config.set_value("hud","sensitivity",look_sensitivity)
	for key in CONTROL_KEYS:
		var c: Control=get(key+"_button")
		if c==null: continue
		config.set_value("positions",key,Vector2(c.anchor_left,c.anchor_top))
		config.set_value("sizes",key,c.size/hud_scale)
	config.save(CONFIG_PATH)

func set_interaction_prompt(caption: String) -> void:
	if interact_button: interact_button.text=caption

func set_camera_prompt(caption: String) -> void:
	if camera_button: camera_button.text=caption

func set_weapon_available(available: bool) -> void:
	if shoot_button: shoot_button.visible=available
	if aim_button: aim_button.visible=available
	if reload_button: reload_button.visible=available

func _make_button(caption: String, anchor: Vector2, button_size: Vector2) -> Button:
	var b:=Button.new()
	b.text=caption
	b.size=button_size
	b.anchor_left=anchor.x
	b.anchor_right=anchor.x
	b.anchor_top=anchor.y
	b.anchor_bottom=anchor.y
	b.offset_left=-button_size.x*0.5
	b.offset_right=button_size.x*0.5
	b.offset_top=-button_size.y*0.5
	b.offset_bottom=button_size.y*0.5
	b.add_theme_font_size_override("font_size",14)
	b.add_theme_color_override("font_color",Color(0.95,0.98,1.0))
	b.add_theme_stylebox_override("normal",_button_style(Color(0.06,0.12,0.18,0.68)))
	b.add_theme_stylebox_override("pressed",_button_style(Color(0.10,0.42,0.58,0.86)))
	b.add_theme_stylebox_override("hover",_button_style(Color(0.12,0.28,0.38,0.8)))
	add_child(b)
	return b

func _button_style(fill: Color) -> StyleBoxFlat:
	var s:=StyleBoxFlat.new()
	s.bg_color=fill
	s.border_color=Color(0.68,0.84,0.96,0.65)
	s.set_border_width_all(2)
	s.set_corner_radius_all(18)
	s.content_margin_left=7
	s.content_margin_right=7
	s.content_margin_top=4
	s.content_margin_bottom=4
	return s

func _notification(what: int) -> void:
	if what==NOTIFICATION_RESIZED:
		joystick_center=Vector2(150,size.y-155)
		queue_redraw()

func _draw() -> void:
	if not OS.has_feature("mobile"): return
	draw_circle(joystick_center,78.0,Color(0.04,0.08,0.12,0.34))
	draw_arc(joystick_center,78.0,0.0,TAU,48,Color(0.75,0.88,0.95,0.65),3.0)
	draw_circle(joystick_center+joystick_value*52.0,29.0,Color(0.45,0.75,0.9,0.8))

func _is_button_at(point: Vector2) -> Control:
	for c in _all_controls():
		if c and c.visible and c.get_global_rect().has_point(point): return c
	return null

func _input(event: InputEvent) -> void:
	if not OS.has_feature("mobile"): return
	if edit_layout:
		if event is InputEventScreenTouch:
			if event.pressed:
				var hit:=_is_button_at(event.position)
				if hit:
					layout_touch=event.index
					drag_control=hit
					drag_offset=hit.get_global_rect().position-event.position
					get_viewport().set_input_as_handled()
					return
			elif event.index==layout_touch:
				layout_touch=-1
				drag_control=null
				_save_settings()
				get_viewport().set_input_as_handled()
				return
		elif event is InputEventScreenDrag and event.index==layout_touch and drag_control:
			var center:=event.position+drag_offset+drag_control.size*0.5
			_set_anchor(drag_control,Vector2(clampf(center.x/size.x,0.04,0.96),clampf(center.y/size.y,0.08,0.94)))
			get_viewport().set_input_as_handled()
			return
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x<size.x*0.42 and event.position.y>size.y*0.48:
				joystick_touch=event.index
				_update_joystick(event.position)
			elif event.position.x>size.x*0.45 and _is_button_at(event.position)==null:
				look_touch=event.index
		else:
			if event.index==joystick_touch:
				joystick_touch=-1
				joystick_value=Vector2.ZERO
				move_changed.emit(Vector2.ZERO)
				queue_redraw()
			if event.index==look_touch: look_touch=-1
	elif event is InputEventScreenDrag:
		if event.index==joystick_touch: _update_joystick(event.position)
		elif event.index==look_touch: look_changed.emit(event.relative)

func _update_joystick(position: Vector2) -> void:
	var offset:=position-joystick_center
	joystick_value=offset.limit_length(78.0)/78.0
	move_changed.emit(joystick_value)
	queue_redraw()
