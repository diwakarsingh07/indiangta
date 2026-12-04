extends Control
## In-world phone: mission launcher, map, contacts, music, settings.
## Opens/closes via the phone button in GameHUD. Built in code.

const TABS := ["Missions", "Map", "Contacts", "Music", "Settings"]

var _tabs: Array[Button] = []
var _pages: Array[Control] = []
var _active_tab := 0
var _close_btn: Button

func _ready() -> void:
	name = "PhoneUI"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_frame()
	_build_tabs()
	_build_pages()
	_show_tab(0)

func _build_frame() -> void:
	# Dim backdrop
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed:
			close()
	)
	add_child(dim)

	# Phone frame
	var frame := Panel.new()
	frame.name = "Frame"
	frame.set_anchors_preset(Control.PRESET_CENTER)
	frame.offset_left = -200
	frame.offset_top = -360
	frame.offset_right = 200
	frame.offset_bottom = 360
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.07, 0.09, 0.96)
	sb.border_color = Color(0.95, 0.93, 0.86, 0.5)
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.corner_radius_top_left = 24
	sb.corner_radius_top_right = 24
	sb.corner_radius_bottom_left = 24
	sb.corner_radius_bottom_right = 24
	frame.add_theme_stylebox_override("panel", sb)
	add_child(frame)

	# Title bar
	var title := Label.new()
	title.text = "GULLY PHONE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	title.offset_top = 14
	title.offset_bottom = 44
	title.add_theme_font_size_override("font_size", 16)
	title.add_theme_color_override("font_color", Color(0.95, 0.93, 0.86))
	frame.add_child(title)

	_close_btn = Button.new()
	_close_btn.text = "✕"
	_close_btn.custom_minimum_size = Vector2(36, 36)
	_close_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_close_btn.offset_left = -44
	_close_btn.offset_top = 8
	_close_btn.offset_right = -8
	_close_btn.offset_bottom = 44
	_close_btn.pressed.connect(close)
	frame.add_child(_close_btn)

func _build_tabs() -> void:
	var frame := get_node("Frame")
	var tabbar := HBoxContainer.new()
	tabbar.name = "TabBar"
	tabbar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	tabbar.offset_top = 48
	tabbar.offset_bottom = 84
	tabbar.offset_left = 8
	tabbar.offset_right = -8
	tabbar.alignment = BoxContainer.ALIGNMENT_CENTER
	frame.add_child(tabbar)

	for i in TABS.size():
		var b := Button.new()
		b.text = TABS[i]
		b.custom_minimum_size = Vector2(72, 32)
		b.add_theme_font_size_override("font_size", 11)
		var idx := i
		b.pressed.connect(func(): _show_tab(idx))
		tabbar.add_child(b)
		_tabs.append(b)

func _build_pages() -> void:
	var frame := get_node("Frame")
	var content := Control.new()
	content.name = "Content"
	content.set_anchors_preset(Control.PRESET_FULL_RECT)
	content.offset_top = 90
	content.offset_bottom = -12
	content.offset_left = 8
	content.offset_right = -8
	frame.add_child(content)

	for i in TABS.size():
		var page := _make_page(TABS[i])
		page.visible = (i == 0)
		content.add_child(page)
		_pages.append(page)

func _make_page(title: String) -> Control:
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(vbox)

	var header := Label.new()
	header.text = title.to_upper()
	header.add_theme_font_size_override("font_size", 14)
	header.add_theme_color_override("font_color", Color(0.95, 0.93, 0.86))
	vbox.add_child(header)

	var sep := HSeparator.new()
	vbox.add_child(sep)

	match title:
		"Missions":
			_fill_missions(vbox)
		"Map":
			_fill_map(vbox)
		"Contacts":
			_fill_contacts(vbox)
		"Music":
			_fill_music(vbox)
		"Settings":
			_fill_settings(vbox)
	return scroll

func _fill_missions(vbox: VBoxContainer) -> void:
	var missions := [
		{"title": "Courier run — Chandni Chowk", "status": "ACTIVE", "reward": "₹2,000"},
		{"title": "Chase — escape ITO flyover", "status": "LOCKED", "reward": "₹5,000"},
		{"title": "Protect — delivery van", "status": "LOCKED", "reward": "₹3,500"},
	]
	for m in missions:
		var row := HBoxContainer.new()
		var lbl := Label.new()
		lbl.text = m["title"]
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 12)
		row.add_child(lbl)
		var st := Label.new()
		st.text = m["status"]
		st.add_theme_font_size_override("font_size", 11)
		st.add_theme_color_override("font_color", Color(0.4, 0.9, 0.5) if m["status"] == "ACTIVE" else Color(0.6, 0.6, 0.6))
		row.add_child(st)
		var rw := Label.new()
		rw.text = m["reward"]
		rw.add_theme_font_size_override("font_size", 11)
		rw.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
		row.add_child(rw)
		vbox.add_child(row)
		vbox.add_child(HSeparator.new())
	var hint := Label.new()
	hint.text = "Mission runtime + rewards land in M2."
	hint.add_theme_font_size_override("font_size", 10)
	hint.add_theme_color_override("font_color", Color(0.6, 0.6, 0.6))
	vbox.add_child(hint)

func _fill_map(vbox: VBoxContainer) -> void:
	var map_panel := Panel.new()
	map_panel.custom_minimum_size = Vector2(0, 220)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.12, 0.16, 0.14, 1.0)
	sb.corner_radius_top_left = 8
	sb.corner_radius_top_right = 8
	sb.corner_radius_bottom_left = 8
	sb.corner_radius_bottom_right = 8
	map_panel.add_theme_stylebox_override("panel", sb)
	vbox.add_child(map_panel)

	var lbl := Label.new()
	lbl.text = "DELHI MAP (placeholder)"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", Color(0.95, 0.93, 0.86, 0.7))
	map_panel.add_child(lbl)

	var districts := ["Connaught Place", "Chandni Chowk", "Karol Bagh", "ITO / Ring Road", "Dhaula Kuan", "Yamuna / Okhla"]
	for d in districts:
		var row := HBoxContainer.new()
		var dot := ColorRect.new()
		dot.color = Color(0.95, 0.30, 0.20, 1.0)
		dot.custom_minimum_size = Vector2(8, 8)
		row.add_child(dot)
		var name_lbl := Label.new()
		name_lbl.text = "  " + d
		name_lbl.add_theme_font_size_override("font_size", 12)
		row.add_child(name_lbl)
		vbox.add_child(row)

func _fill_contacts(vbox: VBoxContainer) -> void:
	var contacts := [
		{"name": "Munna (giver)", "role": "Courier boss"},
		{"name": "Kritika", "role": "Partner"},
		{"name": "Ranveer", "role": "Muscle"},
		{"name": "Auto stand", "role": "Fast travel"},
	]
	for c in contacts:
		var row := HBoxContainer.new()
		var avatar := Panel.new()
		avatar.custom_minimum_size = Vector2(32, 32)
		var asb := StyleBoxFlat.new()
		asb.bg_color = Color(0.95, 0.30, 0.20, 1.0)
		asb.corner_radius_top_left = 16
		asb.corner_radius_top_right = 16
		asb.corner_radius_bottom_left = 16
		asb.corner_radius_bottom_right = 16
		avatar.add_theme_stylebox_override("panel", asb)
		row.add_child(avatar)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var n := Label.new()
		n.text = c["name"]
		n.add_theme_font_size_override("font_size", 12)
		info.add_child(n)
		var r := Label.new()
		r.text = c["role"]
		r.add_theme_font_size_override("font_size", 10)
		r.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
		info.add_child(r)
		row.add_child(info)
		vbox.add_child(row)
		vbox.add_child(HSeparator.new())

func _fill_music(vbox: VBoxContainer) -> void:
	var stations := ["Radio Gully (desi hip-hop)", "Monsoon FM (lo-fi)", "Ring Road (electronic)"]
	for s in stations:
		var btn := Button.new()
		btn.text = "▶  " + s
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.custom_minimum_size = Vector2(0, 36)
		vbox.add_child(btn)
	var vol := Label.new()
	vol.text = "Volume"
	vol.add_theme_font_size_override("font_size", 12)
	vbox.add_child(vol)
	var slider := HSlider.new()
	slider.min_value = 0
	slider.max_value = 100
	slider.value = 80
	slider.custom_minimum_size = Vector2(0, 24)
	vbox.add_child(slider)
	var hint := Label.new()
	hint.text = "Radio + DJ stingers land in M2."
	hint.add_theme_font_size_override("font_size", 10)
	hint.add_theme_color_override("font_color", Color(0.6, 0.6, 0.6))
	vbox.add_child(hint)

func _fill_settings(vbox: VBoxContainer) -> void:
	var items := [
		["Graphics", "Low / Medium / High"],
		["Sensitivity", "Touch look speed"],
		["Vibration", "On / Off"],
		["Performance HUD", "Toggle (P)"],
		["Save slot", "Slot 1 (autosave on safehouse entry)"],
	]
	for it in items:
		var row := HBoxContainer.new()
		var k := Label.new()
		k.text = it[0]
		k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		k.add_theme_font_size_override("font_size", 12)
		row.add_child(k)
		var v := Label.new()
		v.text = it[1]
		v.add_theme_font_size_override("font_size", 11)
		v.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
		row.add_child(v)
		vbox.add_child(row)
		vbox.add_child(HSeparator.new())
	# Save slots
	var save_header := Label.new()
	save_header.text = "SAVE SLOTS"
	save_header.add_theme_font_size_override("font_size", 12)
	save_header.add_theme_color_override("font_color", Color(0.95, 0.93, 0.86))
	vbox.add_child(save_header)
	for slot in range(1, 4):
		var row := HBoxContainer.new()
		var lbl := Label.new()
		lbl.text = "Slot %d" % slot
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 12)
		row.add_child(lbl)
		var save_btn := Button.new()
		save_btn.text = "Save"
		save_btn.custom_minimum_size = Vector2(60, 28)
		var s := slot
		save_btn.pressed.connect(func(): SaveSystem.save(s))
		row.add_child(save_btn)
		var load_btn := Button.new()
		load_btn.text = "Load"
		load_btn.custom_minimum_size = Vector2(60, 28)
		load_btn.pressed.connect(func(): SaveSystem.load_slot(s))
		row.add_child(load_btn)
		vbox.add_child(row)

	var hint := Label.new()
	hint.text = "Settings persist via save slots. Autosave on safehouse entry."
	hint.add_theme_font_size_override("font_size", 10)
	hint.add_theme_color_override("font_color", Color(0.6, 0.6, 0.6))
	vbox.add_child(hint)

func _show_tab(idx: int) -> void:
	_active_tab = idx
	for i in _pages.size():
		_pages[i].visible = (i == idx)
	for i in _tabs.size():
		var b := _tabs[i]
		if i == idx:
			b.modulate = Color(1.0, 0.85, 0.4)
		else:
			b.modulate = Color(1, 1, 1)

func _unhandled_input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()

func open() -> void:
	visible = true

func close() -> void:
	visible = false

func toggle() -> void:
	visible = not visible