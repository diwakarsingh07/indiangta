extends Control
## GTA-style in-world phone. Home screen = app grid (Missions, Map, Contacts,
## Music, Settings). Tapping an app opens its page; back returns home.
## Opens/closes from the phone button in GameHUD. Built in code.

const APPS := [
	{"id": "missions", "label": "Missions", "color": Color(0.90, 0.28, 0.18)},
	{"id": "map", "label": "Map", "color": Color(0.18, 0.50, 0.92)},
	{"id": "contacts", "label": "Contacts", "color": Color(0.16, 0.66, 0.40)},
	{"id": "music", "label": "Music", "color": Color(0.70, 0.36, 0.88)},
	{"id": "settings", "label": "Settings", "color": Color(0.42, 0.45, 0.52)},
]

const ACCENT := Color(1.0, 0.82, 0.30)

var _frame: Panel
var _home: Control
var _app_root: Control
var _app_title: Label
var _app_content: VBoxContainer
var _current_app := ""

func _ready() -> void:
	name = "PhoneUI"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build()

func _build() -> void:
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = Color(0, 0, 0, 0.62)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed:
			close()
	)
	add_child(dim)

	_frame = Panel.new()
	_frame.name = "Frame"
	_frame.set_anchors_preset(Control.PRESET_CENTER)
	_frame.offset_left = -190
	_frame.offset_top = -350
	_frame.offset_right = 190
	_frame.offset_bottom = 350
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.045, 0.055, 0.075, 0.98)
	sb.border_color = Color(0.28, 0.30, 0.36)
	sb.border_width_left = 3
	sb.border_width_top = 3
	sb.border_width_right = 3
	sb.border_width_bottom = 3
	sb.corner_radius_top_left = 32
	sb.corner_radius_top_right = 32
	sb.corner_radius_bottom_left = 32
	sb.corner_radius_bottom_right = 32
	_frame.add_theme_stylebox_override("panel", sb)
	add_child(_frame)

	# Wallpaper wash.
	var wall := ColorRect.new()
	wall.color = Color(0.09, 0.13, 0.20, 1.0)
	wall.set_anchors_preset(Control.PRESET_FULL_RECT)
	wall.offset_left = 3
	wall.offset_top = 3
	wall.offset_right = -3
	wall.offset_bottom = -3
	_frame.add_child(wall)

	_build_status_bar()

	var close_btn := Button.new()
	close_btn.text = "✕"
	close_btn.custom_minimum_size = Vector2(34, 34)
	close_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	close_btn.offset_left = -42
	close_btn.offset_top = 8
	close_btn.offset_right = -8
	close_btn.offset_bottom = 42
	close_btn.add_theme_font_size_override("font_size", 14)
	close_btn.pressed.connect(close)
	_frame.add_child(close_btn)

	_build_home()
	_build_app_root()

func _build_status_bar() -> void:
	var bar := HBoxContainer.new()
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar.offset_left = 18
	bar.offset_right = -50
	bar.offset_top = 10
	bar.offset_bottom = 36
	_frame.add_child(bar)

	var carrier := Label.new()
	carrier.text = "GULLY"
	carrier.add_theme_font_size_override("font_size", 12)
	carrier.add_theme_color_override("font_color", Color(0.75, 0.80, 0.88))
	carrier.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(carrier)

	var clock := Label.new()
	clock.text = Time.get_time_string_from_system()
	clock.add_theme_font_size_override("font_size", 12)
	clock.add_theme_color_override("font_color", Color(0.75, 0.80, 0.88))
	bar.add_child(clock)

	var batt := Label.new()
	batt.text = "   5G  87%"
	batt.add_theme_font_size_override("font_size", 12)
	batt.add_theme_color_override("font_color", Color(0.75, 0.80, 0.88))
	bar.add_child(batt)

func _build_home() -> void:
	_home = Control.new()
	_home.name = "Home"
	_home.set_anchors_preset(Control.PRESET_FULL_RECT)
	_home.offset_top = 40
	_frame.add_child(_home)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	grid.set_anchors_preset(Control.PRESET_CENTER)
	grid.offset_left = -157
	grid.offset_right = 157
	grid.offset_top = -110
	grid.offset_bottom = 220
	_home.add_child(grid)

	for app in APPS:
		var b := Button.new()
		b.text = app["label"]
		b.custom_minimum_size = Vector2(150, 96)
		b.add_theme_font_size_override("font_size", 17)
		b.add_theme_color_override("font_color", Color(1, 1, 1))
		var normal := StyleBoxFlat.new()
		normal.bg_color = app["color"]
		normal.corner_radius_top_left = 18
		normal.corner_radius_top_right = 18
		normal.corner_radius_bottom_left = 18
		normal.corner_radius_bottom_right = 18
		b.add_theme_stylebox_override("normal", normal)
		var hover := normal.duplicate()
		hover.bg_color = app["color"].lightened(0.12)
		b.add_theme_stylebox_override("hover", hover)
		var pressed := normal.duplicate()
		pressed.bg_color = app["color"].darkened(0.18)
		b.add_theme_stylebox_override("pressed", pressed)
		var id: String = app["id"]
		b.pressed.connect(func(): _open_app(id))
		grid.add_child(b)

	var hint := Label.new()
	hint.text = "Tap an app"
	hint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	hint.offset_top = -46
	hint.offset_bottom = -20
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 11)
	hint.add_theme_color_override("font_color", Color(0.55, 0.60, 0.68))
	_home.add_child(hint)

func _build_app_root() -> void:
	_app_root = Control.new()
	_app_root.name = "AppView"
	_app_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_app_root.offset_top = 40
	_app_root.visible = false
	_frame.add_child(_app_root)

	var header := HBoxContainer.new()
	header.set_anchors_preset(Control.PRESET_TOP_WIDE)
	header.offset_left = 12
	header.offset_right = -12
	header.offset_top = 4
	header.offset_bottom = 40
	_app_root.add_child(header)

	var back := Button.new()
	back.text = "◀"
	back.custom_minimum_size = Vector2(40, 32)
	back.add_theme_font_size_override("font_size", 15)
	back.pressed.connect(_go_home)
	header.add_child(back)

	_app_title = Label.new()
	_app_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_app_title.add_theme_font_size_override("font_size", 16)
	_app_title.add_theme_color_override("font_color", ACCENT)
	header.add_child(_app_title)

	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = 14
	scroll.offset_right = -14
	scroll.offset_top = 48
	scroll.offset_bottom = -14
	_app_root.add_child(scroll)

	_app_content = VBoxContainer.new()
	_app_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_app_content.add_theme_constant_override("separation", 8)
	scroll.add_child(_app_content)

func _open_app(id: String) -> void:
	_current_app = id
	_home.visible = false
	_app_root.visible = true
	_app_title.text = id.capitalize()
	for c in _app_content.get_children():
		_app_content.remove_child(c)
		c.queue_free()
	match id:
		"missions":
			_fill_missions()
		"map":
			_fill_map()
		"contacts":
			_fill_contacts()
		"music":
			_fill_music()
		"settings":
			_fill_settings()

func _go_home() -> void:
	_current_app = ""
	_app_root.visible = false
	_home.visible = true

# --- app content -------------------------------------------------------------

func _label(text: String, size := 12, colour := Color(0.92, 0.93, 0.95), bold := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	if bold:
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.5))
	return l

func _card() -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.11, 0.13, 0.18)
	sb.corner_radius_top_left = 10
	sb.corner_radius_top_right = 10
	sb.corner_radius_bottom_left = 10
	sb.corner_radius_bottom_right = 10
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	p.add_theme_stylebox_override("panel", sb)
	return p

func _fill_missions() -> void:
	var missions := [
		{"title": "Courier run — Chandni Chowk", "status": "ACTIVE", "reward": "₹2,000"},
		{"title": "Chase — escape ITO flyover", "status": "LOCKED", "reward": "₹5,000"},
		{"title": "Protect — delivery van", "status": "LOCKED", "reward": "₹3,500"},
	]
	for m in missions:
		var card := _card()
		var v := VBoxContainer.new()
		card.add_child(v)
		var row := HBoxContainer.new()
		var t := _label(m["title"], 12)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(t)
		var st: String = m["status"]
		row.add_child(_label(st, 10, Color(0.35, 0.90, 0.50) if st == "ACTIVE" else Color(0.55, 0.58, 0.62)))
		v.add_child(row)
		var rw := _label("Reward  " + m["reward"], 11, ACCENT)
		v.add_child(rw)
		_app_content.add_child(card)
	var hint := _label("Mission runtime + rewards land in M2.", 10, Color(0.55, 0.58, 0.62))
	_app_content.add_child(hint)

func _fill_map() -> void:
	var map_panel := Panel.new()
	map_panel.custom_minimum_size = Vector2(0, 210)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.10, 0.15, 0.13)
	sb.corner_radius_top_left = 10
	sb.corner_radius_top_right = 10
	sb.corner_radius_bottom_left = 10
	sb.corner_radius_bottom_right = 10
	map_panel.add_theme_stylebox_override("panel", sb)
	_app_content.add_child(map_panel)
	var lbl := _label("DELHI MAP — placeholder", 12, Color(0.85, 0.87, 0.90, 0.7))
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	map_panel.add_child(lbl)

	for d in ["Connaught Place", "Chandni Chowk", "Karol Bagh", "ITO / Ring Road", "Dhaula Kuan", "Yamuna / Okhla"]:
		var row := HBoxContainer.new()
		var dot := ColorRect.new()
		dot.color = Color(0.95, 0.30, 0.20)
		dot.custom_minimum_size = Vector2(8, 8)
		row.add_child(dot)
		row.add_child(_label("  " + d, 12))
		_app_content.add_child(row)

func _fill_contacts() -> void:
	for c in [
		{"name": "Munna", "role": "Courier boss"},
		{"name": "Kritika", "role": "Partner"},
		{"name": "Ranveer", "role": "Muscle"},
		{"name": "Auto stand", "role": "Fast travel"},
	]:
		var row := HBoxContainer.new()
		var avatar := Panel.new()
		avatar.custom_minimum_size = Vector2(34, 34)
		var asb := StyleBoxFlat.new()
		asb.bg_color = Color(0.90, 0.28, 0.18)
		asb.corner_radius_top_left = 17
		asb.corner_radius_top_right = 17
		asb.corner_radius_bottom_left = 17
		asb.corner_radius_bottom_right = 17
		avatar.add_theme_stylebox_override("panel", asb)
		row.add_child(avatar)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_child(_label(c["name"], 12))
		info.add_child(_label(c["role"], 10, Color(0.62, 0.66, 0.72)))
		row.add_child(info)
		_app_content.add_child(row)

func _fill_music() -> void:
	for s in ["Radio Gully (desi hip-hop)", "Monsoon FM (lo-fi)", "Ring Road (electronic)"]:
		var b := Button.new()
		b.text = "▶  " + s
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(0, 38)
		b.add_theme_font_size_override("font_size", 12)
		_app_content.add_child(b)
	_app_content.add_child(_label("Volume", 12))
	var slider := HSlider.new()
	slider.min_value = 0
	slider.max_value = 100
	slider.value = 80
	slider.custom_minimum_size = Vector2(0, 24)
	_app_content.add_child(slider)
	_app_content.add_child(_label("Radio + DJ stingers land in M2.", 10, Color(0.55, 0.58, 0.62)))

func _fill_settings() -> void:
	for it in [
		["Graphics", "Low / Medium / High"],
		["Sensitivity", "Touch look speed"],
		["Vibration", "On / Off"],
		["Performance HUD", "Toggle (P)"],
		["Autosave", "On safehouse entry"],
	]:
		var row := HBoxContainer.new()
		var k := _label(it[0], 12)
		k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(k)
		row.add_child(_label(it[1], 11, Color(0.62, 0.66, 0.72)))
		_app_content.add_child(row)

	_app_content.add_child(_label("SAVE SLOTS", 11, ACCENT))
	for slot in range(1, 4):
		var row := HBoxContainer.new()
		var lbl := _label("Slot %d" % slot, 12)
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(lbl)
		var s := slot
		var save_btn := Button.new()
		save_btn.text = "Save"
		save_btn.custom_minimum_size = Vector2(60, 28)
		save_btn.pressed.connect(func(): SaveSystem.save(s))
		row.add_child(save_btn)
		var load_btn := Button.new()
		load_btn.text = "Load"
		load_btn.custom_minimum_size = Vector2(60, 28)
		load_btn.pressed.connect(func(): SaveSystem.load_slot(s))
		row.add_child(load_btn)
		_app_content.add_child(row)

	_app_content.add_child(_label("Settings persist via save slots.", 10, Color(0.55, 0.58, 0.62)))

# --- open / close ------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if _current_app != "":
			_go_home()
		else:
			close()
		get_viewport().set_input_as_handled()

func open() -> void:
	visible = true
	_go_home()

func close() -> void:
	visible = false
	_current_app = ""

func toggle() -> void:
	if visible:
		close()
	else:
		open()