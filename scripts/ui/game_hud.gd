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
var _territory_label: Label
var _ammo_label: Label
var _weapon_label: Label
var _fire_btn: Button
var _reload_btn: Button
var _switch_btn: Button
var _crosshair: Label
var _speed_label: Label

func _ready() -> void:
	layer = 50
	_build_speedometer()
	_build_health()
	_build_minimap()
	_build_phone()
	_build_phone_ui()
	_build_actions()
	_build_joystick()
	_build_stats()
	_build_mission()
	_build_combat()

func _build_speedometer() -> void:
	_speed_label = Label.new()
	_speed_label.name = "Speedometer"
	_speed_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_speed_label.offset_left = -140
	_speed_label.offset_top = -84
	_speed_label.offset_right = 140
	_speed_label.offset_bottom = -24
	_speed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_speed_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_speed_label.add_theme_font_size_override("font_size", 26)
	_speed_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.62))
	_speed_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_speed_label.add_theme_constant_override("outline_size", 5)
	_speed_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_speed_label.visible = false
	add_child(_speed_label)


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

func _build_combat() -> void:
	# Crosshair: the fire button is a raycast from the camera centre, so the
	# player needs to see where that centre is.
	_crosshair = Label.new()
	_crosshair.name = "Crosshair"
	_crosshair.text = "+"
	_crosshair.set_anchors_preset(Control.PRESET_CENTER)
	_crosshair.offset_left = -14
	_crosshair.offset_top = -22
	_crosshair.offset_right = 14
	_crosshair.offset_bottom = 22
	_crosshair.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_crosshair.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_crosshair.add_theme_font_size_override("font_size", 26)
	_crosshair.add_theme_color_override("font_color", Color(1, 1, 1, 0.75))
	_crosshair.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_crosshair.add_theme_constant_override("outline_size", 4)
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_crosshair)

	_weapon_label = Label.new()
	_weapon_label.name = "WeaponName"
	_weapon_label.text = "PISTOL ×2"
	_weapon_label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_weapon_label.offset_left = -232
	_weapon_label.offset_top = -250
	_weapon_label.offset_right = -24
	_weapon_label.offset_bottom = -222
	_weapon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_weapon_label.add_theme_font_size_override("font_size", 13)
	_weapon_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.45))
	_weapon_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_weapon_label.add_theme_constant_override("outline_size", 3)
	_weapon_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_weapon_label)

	_ammo_label = Label.new()
	_ammo_label.name = "Ammo"
	_ammo_label.text = "12 + 12  |  96"
	_ammo_label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_ammo_label.offset_left = -232
	_ammo_label.offset_top = -222
	_ammo_label.offset_right = -24
	_ammo_label.offset_bottom = -192
	_ammo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_ammo_label.add_theme_font_size_override("font_size", 18)
	_ammo_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.92))
	_ammo_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_ammo_label.add_theme_constant_override("outline_size", 4)
	_ammo_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ammo_label)

	_fire_btn = Button.new()
	_fire_btn.name = "FireButton"
	_fire_btn.text = "FIRE"
	_fire_btn.custom_minimum_size = Vector2(96, 96)
	_fire_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_fire_btn.offset_left = -120
	_fire_btn.offset_top = -216
	_fire_btn.offset_right = -24
	_fire_btn.offset_bottom = -120
	_fire_btn.add_theme_font_size_override("font_size", 15)
	var fire_sb := StyleBoxFlat.new()
	fire_sb.bg_color = Color(0.55, 0.12, 0.10, 0.92)
	fire_sb.border_color = Color(1.0, 0.55, 0.30, 0.9)
	fire_sb.border_width_left = 2
	fire_sb.border_width_top = 2
	fire_sb.border_width_right = 2
	fire_sb.border_width_bottom = 2
	fire_sb.corner_radius_top_left = 48
	fire_sb.corner_radius_top_right = 48
	fire_sb.corner_radius_bottom_left = 48
	fire_sb.corner_radius_bottom_right = 48
	_fire_btn.add_theme_stylebox_override("normal", fire_sb)
	var fire_press := fire_sb.duplicate()
	fire_press.bg_color = Color(0.80, 0.25, 0.15, 0.95)
	_fire_btn.add_theme_stylebox_override("pressed", fire_press)
	_fire_btn.button_down.connect(_on_fire_down)
	_fire_btn.button_up.connect(_on_fire_up)
	add_child(_fire_btn)

	_reload_btn = _make_action_button("RELOAD", "Reload", -216)
	_reload_btn.offset_left = -200
	_reload_btn.offset_right = -128
	_reload_btn.add_theme_font_size_override("font_size", 10)
	_reload_btn.pressed.connect(_on_reload)
	add_child(_reload_btn)

	_switch_btn = _make_action_button("SWAP", "Switch weapon", -120)
	_switch_btn.offset_left = -200
	_switch_btn.offset_right = -128
	_switch_btn.add_theme_font_size_override("font_size", 11)
	_switch_btn.pressed.connect(_on_switch)
	add_child(_switch_btn)


func _on_fire_down() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player and player.has_method("fire_weapon"):
		player.fire_weapon()


func _on_fire_up() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player and player.has_method("release_trigger"):
		player.release_trigger()


func _on_reload() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player and player.has_method("reload_weapon"):
		player.reload_weapon()


func _on_switch() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player and player.has_method("switch_weapon"):
		player.switch_weapon()
		if _weapon_label:
			_weapon_label.text = _weapon_text(player)


func _weapon_text(player: Node) -> String:
	var name: String = player.weapon_name()
	if name == "Pistol":
		return "PISTOL ×2"
	return name.to_upper()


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
	# Action buttons, the joystick and the crosshair are added after this node, so
	# without a z_index the phone would open underneath them and stay unreadable.
	_phone_ui.z_index = 100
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
	if _territory_label:
		_territory_label.text = Game.territory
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

	# Speedometer: only while driving, so the walking HUD stays clean.
	if _speed_label:
		var world := get_tree().current_scene
		var speed := ""
		var gear := ""
		if world and world.has_method("vehicle_speed_text"):
			speed = world.vehicle_speed_text()
			gear = world.vehicle_gear_text()
		_speed_label.visible = speed != ""
		if speed != "":
			_speed_label.text = "%s   %s" % [speed, gear]

	# Live ammo / weapon readout.
	if _ammo_label and player and player.has_method("ammo_text"):
		_ammo_label.text = player.ammo_text()
	if _weapon_label and player and player.has_method("weapon_name"):
		_weapon_label.text = _weapon_text(player)
		var reloading: bool = player.has_method("is_reloading") and player.is_reloading()
		_reload_btn.disabled = reloading if _reload_btn else false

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

	_territory_label = Label.new()
	_territory_label.name = "Territory"
	_territory_label.text = ""
	_territory_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_territory_label.offset_left = -300
	_territory_label.offset_top = 212
	_territory_label.offset_right = -16
	_territory_label.offset_bottom = 236
	_territory_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_territory_label.add_theme_font_size_override("font_size", 12)
	_territory_label.add_theme_color_override("font_color", Color(1.0, 0.55, 0.45))
	_territory_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_territory_label.add_theme_constant_override("outline_size", 3)
	add_child(_territory_label)

func set_mission(text: String) -> void:
	mission_text = text
	if _mission_label:
		_mission_label.text = text