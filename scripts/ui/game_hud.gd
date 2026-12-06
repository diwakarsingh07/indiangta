extends CanvasLayer
## In-game HUD for the M1 vertical slice: health, minimap, phone launcher,
## action buttons, mission objective. Built in code so it needs no scene file.
## Placeholder visuals — final art lands in M3.

const PHONE_ICON := "PHONE"
const BTN_SIZE := Vector2(72, 72)

var health := 100.0
var max_health := 100.0
var mission_text := ""

var _health_bar: ProgressBar
var _health_label: Label
var _minimap: Panel
var _phone_btn: Button
var _interact_btn: Button
var _jump_btn: Button
var _mission_label: Label
var _phone_open := false
var _phone_ui: Control
var _money_label: Label
var _wanted_label: Label

func _ready() -> void:
	layer = 50
	_build_health()
	_build_minimap()
	_build_phone()
	_build_phone_ui()
	_build_actions()
	_build_joystick()
	_build_stats()
	_build_mission()

func _build_health() -> void:
	var root := MarginContainer.new()
	root.name = "HealthRoot"
	root.set_anchors_preset(Control.PRESET_TOP_LEFT)
	root.offset_left = 16
	root.offset_top = 16
	root.offset_right = 260
	root.offset_bottom = 72
	add_child(root)

	var vbox := VBoxContainer.new()
	root.add_child(vbox)

	_health_label = Label.new()
	_health_label.text = "HEALTH"
	_health_label.add_theme_font_size_override("font_size", 12)
	_health_label.add_theme_color_override("font_color", Color(0.95, 0.93, 0.86))
	vbox.add_child(_health_label)

	_health_bar = ProgressBar.new()
	_health_bar.min_value = 0
	_health_bar.max_value = max_health
	_health_bar.value = health
	_health_bar.show_percentage = false
	_health_bar.custom_minimum_size = Vector2(220, 18)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.18, 0.12, 0.12, 0.85)
	sb.corner_radius_top_left = 4
	sb.corner_radius_top_right = 4
	sb.corner_radius_bottom_left = 4
	sb.corner_radius_bottom_right = 4
	_health_bar.add_theme_stylebox_override("background", sb)
	var sbf := StyleBoxFlat.new()
	sbf.bg_color = Color(0.85, 0.22, 0.22, 1.0)
	sbf.corner_radius_top_left = 4
	sbf.corner_radius_top_right = 4
	sbf.corner_radius_bottom_left = 4
	sbf.corner_radius_bottom_right = 4
	_health_bar.add_theme_stylebox_override("fill", sbf)
	vbox.add_child(_health_bar)

func _build_minimap() -> void:
	_minimap = Panel.new()
	_minimap.name = "Minimap"
	_minimap.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_minimap.offset_left = -176
	_minimap.offset_top = 16
	_minimap.offset_right = -16
	_minimap.offset_bottom = 176
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.10, 0.12, 0.75)
	sb.border_color = Color(0.95, 0.93, 0.86, 0.6)
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.corner_radius_top_left = 8
	sb.corner_radius_top_right = 8
	sb.corner_radius_bottom_left = 8
	sb.corner_radius_bottom_right = 8
	_minimap.add_theme_stylebox_override("panel", sb)
	add_child(_minimap)

	var lbl := Label.new()
	lbl.text = "MAP"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", Color(0.95, 0.93, 0.86, 0.7))
	_minimap.add_child(lbl)

	var dot := ColorRect.new()
	dot.color = Color(0.95, 0.30, 0.20, 1.0)
	dot.size = Vector2(6, 6)
	dot.position = Vector2(85, 77)
	_minimap.add_child(dot)

func _build_phone() -> void:
	_phone_btn = Button.new()
	_phone_btn.name = "PhoneButton"
	_phone_btn.text = PHONE_ICON
	_phone_btn.custom_minimum_size = BTN_SIZE
	_phone_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_phone_btn.offset_left = -96
	_phone_btn.offset_top = -96
	_phone_btn.offset_right = -24
	_phone_btn.offset_bottom = -24
	_phone_btn.add_theme_font_size_override("font_size", 13)
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.10, 0.12, 0.16, 0.92)
	psb.border_color = Color(1.0, 0.82, 0.30, 0.9)
	psb.border_width_left = 2
	psb.border_width_top = 2
	psb.border_width_right = 2
	psb.border_width_bottom = 2
	psb.corner_radius_top_left = 36
	psb.corner_radius_top_right = 36
	psb.corner_radius_bottom_left = 36
	psb.corner_radius_bottom_right = 36
	_phone_btn.add_theme_stylebox_override("normal", psb)
	var phover := psb.duplicate()
	phover.bg_color = Color(0.16, 0.18, 0.24, 0.95)
	_phone_btn.add_theme_stylebox_override("hover", phover)
	_phone_btn.pressed.connect(_on_phone_pressed)
	add_child(_phone_btn)

func _build_actions() -> void:
	# Right-hand stack, clear of the joystick and the phone button.
	_interact_btn = _make_action_button("E", "Interact", -196)
	_interact_btn.pressed.connect(_on_interact)
	add_child(_interact_btn)

	_jump_btn = _make_action_button("JUMP", "Jump", -288)
	_jump_btn.pressed.connect(_on_jump)
	add_child(_jump_btn)

func _make_action_button(glyph: String, tooltip: String, top: int) -> Button:
	var b := Button.new()
	b.text = glyph
	b.tooltip_text = tooltip
	b.custom_minimum_size = BTN_SIZE
	b.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	b.offset_left = -96
	b.offset_top = top
	b.offset_right = -24
	b.offset_bottom = top + int(BTN_SIZE.y)
	b.add_theme_font_size_override("font_size", 20 if glyph.length() <= 2 else 12)
	return b

func _build_mission() -> void:
	_mission_label = Label.new()
	_mission_label.name = "MissionObjective"
	_mission_label.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_mission_label.offset_left = 16
	_mission_label.offset_top = 80
	_mission_label.offset_right = 520
	_mission_label.offset_bottom = 120
	_mission_label.add_theme_font_size_override("font_size", 15)
	_mission_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.55))
	_mission_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_mission_label.add_theme_constant_override("outline_size", 3)
	_mission_label.text = "Mission: walk to the stall (orange roof)"
	add_child(_mission_label)

func _build_phone_ui() -> void:
	_phone_ui = preload("res://scripts/ui/phone_ui.gd").new()
	_phone_ui.name = "PhoneUI"
	add_child(_phone_ui)

func _on_phone_pressed() -> void:
	_phone_open = not _phone_open
	_phone_btn.modulate = Color(1, 0.85, 0.4) if _phone_open else Color(1, 1, 1)
	if _phone_ui:
		if _phone_open:
			_phone_ui.open()
		else:
			_phone_ui.close()

func _on_interact() -> void:
	# Enter/exit the car (the same path as the physical E key).
	var world := get_tree().current_scene
	if world and world.has_method("interact"):
		world.interact()

func _on_jump() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player and player.has_method("request_jump"):
		player.request_jump()

func set_health(value: float) -> void:
	health = clampf(value, 0.0, max_health)
	if _health_bar:
		_health_bar.value = health

func _process(_delta: float) -> void:
	# Sync health bar from the player.
	var player := get_tree().get_first_node_in_group("player")
	if player and "health" in player:
		set_health(player.health)
	# Sync money + wanted stars.
	if _money_label:
		_money_label.text = "₹%d" % Game.money
	if _wanted_label:
		var stars := ""
		for i in Game.wanted_level:
			stars += "★"
		_wanted_label.text = stars
	if _phone_ui:
		var now_open := _phone_ui.visible
		if now_open != _phone_open:
			_phone_open = now_open
			_phone_btn.modulate = Color(1, 0.85, 0.4) if _phone_open else Color(1, 1, 1)
	# Jump dims until she is back on the ground, so a mid-air tap is visibly a
	# no-op instead of looking broken.
	if _jump_btn and player and player.has_method("is_grounded"):
		var grounded: bool = player.is_grounded()
		_jump_btn.disabled = not grounded
		_jump_btn.modulate = Color(1, 1, 1, 1) if grounded else Color(1, 1, 1, 0.45)

	# The E button only lights up when there is actually something to interact
	# with, and says EXIT while driving, so it is not a dead button any more.
	if _interact_btn:
		var world := get_tree().current_scene
		var near := false
		var driving := false
		if world and world.has_method("can_interact"):
			near = world.can_interact()
			if world.has_method("in_car"):
				driving = world.in_car()
		_interact_btn.disabled = not near
		_interact_btn.modulate = Color(1, 1, 1, 1) if near else Color(1, 1, 1, 0.45)
		var label := "EXIT" if driving else "E"
		if _interact_btn.text != label:
			_interact_btn.text = label
			_interact_btn.add_theme_font_size_override("font_size", 13 if driving else 20)

func _build_joystick() -> void:
	var joy := preload("res://scripts/ui/virtual_joystick.gd").new()
	joy.name = "VirtualJoystick"
	joy.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	joy.offset_left = 24
	joy.offset_top = -184
	joy.offset_right = 184
	joy.offset_bottom = -24
	add_child(joy)

func _build_stats() -> void:
	_money_label = Label.new()
	_money_label.text = "₹0"
	_money_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_money_label.offset_left = -176
	_money_label.offset_top = 182
	_money_label.offset_right = -92
	_money_label.offset_bottom = 210
	_money_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_money_label.add_theme_font_size_override("font_size", 14)
	_money_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
	add_child(_money_label)

	_wanted_label = Label.new()
	_wanted_label.text = ""
	_wanted_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_wanted_label.offset_left = -92
	_wanted_label.offset_top = 182
	_wanted_label.offset_right = -16
	_wanted_label.offset_bottom = 210
	_wanted_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_wanted_label.add_theme_font_size_override("font_size", 14)
	_wanted_label.add_theme_color_override("font_color", Color(1.0, 0.3, 0.3))
	add_child(_wanted_label)

func set_mission(text: String) -> void:
	mission_text = text
	if _mission_label:
		_mission_label.text = text