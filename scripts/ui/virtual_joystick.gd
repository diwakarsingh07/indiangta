extends Control
## Virtual joystick for touch movement. Outputs a normalized Vector2 to
## `Game.joystick_dir` so the player controller can read it without coupling.

@export var max_radius := 60.0

var _touch_index := -1
var _center := Vector2.ZERO
var _knob_offset := Vector2.ZERO
var _base: Panel
var _knob: Panel

func _ready() -> void:
	name = "VirtualJoystick"
	custom_minimum_size = Vector2(160, 160)
	size = Vector2(160, 160)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_visuals()
	_center = size * 0.5

func _build_visuals() -> void:
	_base = Panel.new()
	# Visual only. A Control child defaults to MOUSE_FILTER_STOP, which ate every
	# touch before it reached _gui_input — the stick was completely dead on a
	# phone. Children must PASS/IGNORE input to the joystick itself.
	_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_base.set_anchors_preset(Control.PRESET_FULL_RECT)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 1, 1, 0.12)
	sb.border_color = Color(1, 1, 1, 0.35)
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.corner_radius_top_left = 80
	sb.corner_radius_top_right = 80
	sb.corner_radius_bottom_left = 80
	sb.corner_radius_bottom_right = 80
	_base.add_theme_stylebox_override("panel", sb)
	add_child(_base)

	_knob = Panel.new()
	_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_knob.custom_minimum_size = Vector2(56, 56)
	_knob.size = Vector2(56, 56)
	_knob.position = size * 0.5 - Vector2(28, 28)
	var ksb := StyleBoxFlat.new()
	ksb.bg_color = Color(0.95, 0.30, 0.20, 0.85)
	ksb.corner_radius_top_left = 28
	ksb.corner_radius_top_right = 28
	ksb.corner_radius_bottom_left = 28
	ksb.corner_radius_bottom_right = 28
	_knob.add_theme_stylebox_override("panel", ksb)
	add_child(_knob)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if _touch_index == -1:
				_touch_index = event.index
				_update_from_pos(event.position)
		else:
			if event.index == _touch_index:
				_reset()
				accept_event()
	elif event is InputEventScreenDrag:
		if event.index == _touch_index:
			_update_from_pos(event.position)
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_touch_index = -2  # mouse sentinel
				_update_from_pos(event.position)
			else:
				if _touch_index == -2:
					_reset()
	elif event is InputEventMouseMotion:
		if _touch_index == -2 and (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
			_update_from_pos(event.position)
			accept_event()

func _update_from_pos(pos: Vector2) -> void:
	var delta := pos - _center
	if delta.length() > max_radius:
		delta = delta.normalized() * max_radius
	_knob_offset = delta
	_knob.position = _center + delta - Vector2(28, 28)
	# Dead zone so a resting thumb does not creep the character forward.
	var dir := delta / max_radius
	if dir.length() < 0.12:
		dir = Vector2.ZERO
	Game.joystick_dir = dir

func _reset() -> void:
	_touch_index = -1
	_knob_offset = Vector2.ZERO
	_knob.position = _center - Vector2(28, 28)
	Game.joystick_dir = Vector2.ZERO