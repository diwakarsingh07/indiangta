extends Control
## In-world phone. Home screen = app grid (Missions, Map, Contacts, Music,
## Settings + a few "soon" apps); tapping an app opens its page, back returns
## home. Opens/closes from the phone button in GameHUD. Built in code.
##
## Look reference: sky-systems/sky_phone (GPL-3.0 FiveM/Vue phone). That is a web
## UI and cannot load in Godot, so no code or art is copied — only the layout
## ideas: dark glass, squircle app icons, status bar, dynamic island and dock.
## See docs/ASSET_SOURCES.md.
##
## The whole device is laid out at DESIGN size and then scaled to fit whatever
## screen asks for it, so the phone always opens dead centre at a readable size
## instead of running off a phone screen or hiding under the HUD buttons.

const DESIGN := Vector2(360, 740)
const INSET := 6.0
const SCREEN := DESIGN - Vector2(INSET, INSET) * 2.0
const MAX_SCALE := 1.8
const MIN_SCALE := 0.45

const ACCENT := Color(1.0, 0.82, 0.30)
const INK := Color(0.96, 0.97, 1.0)

const APPS := [
	{"id": "missions", "label": "Missions", "icon": "star", "color": Color(0.88, 0.33, 0.20)},
	{"id": "map", "label": "Map", "icon": "pin", "color": Color(0.20, 0.52, 0.92)},
	{"id": "contacts", "label": "Contacts", "icon": "person", "color": Color(0.18, 0.66, 0.42)},
	{"id": "music", "label": "Music", "icon": "note", "color": Color(0.66, 0.34, 0.90)},
	{"id": "settings", "label": "Settings", "icon": "gear", "color": Color(0.44, 0.48, 0.56)},
	{"id": "messages", "label": "Messages", "icon": "bubble", "color": Color(0.24, 0.76, 0.66)},
	{"id": "camera", "label": "Camera", "icon": "camera", "color": Color(0.30, 0.34, 0.42)},
	{"id": "gallery", "label": "Gallery", "icon": "photo", "color": Color(0.94, 0.55, 0.24)},
]
const DOCK := ["calls", "messages", "camera", "gallery"]
const SOON := {
	"calls": {"label": "Calls", "icon": "call", "color": Color(0.28, 0.72, 0.40)},
	"messages": {"label": "Messages", "icon": "bubble", "color": Color(0.24, 0.76, 0.66)},
	"camera": {"label": "Camera", "icon": "camera", "color": Color(0.30, 0.34, 0.42)},
	"gallery": {"label": "Gallery", "icon": "photo", "color": Color(0.94, 0.55, 0.24)},
}


## Tiny vector icon: no icon font, no texture, so nothing can go missing on a
## phone build. Fills its own rect.
class SkyIcon extends Control:
	var kind := "star"
	var tint := Color(1, 1, 1)
	var bg := Color(0, 0, 0, 0)

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _rrect(rect: Rect2, rad: float, col: Color) -> void:
		var r := minf(rad, minf(rect.size.x, rect.size.y) * 0.5)
		draw_rect(Rect2(rect.position + Vector2(r, 0), Vector2(rect.size.x - r * 2.0, rect.size.y)), col)
		draw_rect(Rect2(rect.position + Vector2(0, r), Vector2(rect.size.x, rect.size.y - r * 2.0)), col)
		for p in [Vector2(r, r), Vector2(rect.size.x - r, r), Vector2(r, rect.size.y - r), Vector2(rect.size.x - r, rect.size.y - r)]:
			draw_circle(rect.position + p, r, col)

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.30
		match kind:
			"star":
				var pts := PackedVector2Array()
				for i in 10:
					var a := -PI * 0.5 + float(i) * PI / 5.0
					var rad := r * (1.05 if i % 2 == 0 else 0.46)
					pts.append(c + Vector2(cos(a), sin(a)) * rad)
				draw_colored_polygon(pts, tint)
			"pin":
				draw_circle(c + Vector2(0, -r * 0.28), r * 0.82, tint)
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(-r * 0.78, -r * 0.18),
					c + Vector2(r * 0.78, -r * 0.18),
					c + Vector2(0, r * 1.25),
				]), tint)
				draw_circle(c + Vector2(0, -r * 0.28), r * 0.33, bg)
			"person":
				draw_circle(c + Vector2(0, -r * 0.42), r * 0.46, tint)
				draw_arc(c + Vector2(0, r * 0.95), r * 0.72, PI, TAU, 20, tint, r * 0.44, true)
			"note":
				draw_circle(c + Vector2(-r * 0.5, r * 0.72), r * 0.32, tint)
				draw_circle(c + Vector2(r * 0.58, r * 0.5), r * 0.32, tint)
				draw_line(c + Vector2(-r * 0.18, r * 0.72), c + Vector2(-r * 0.18, -r * 0.85), tint, r * 0.16)
				draw_line(c + Vector2(r * 0.9, r * 0.5), c + Vector2(r * 0.9, -r * 1.05), tint, r * 0.16)
				draw_line(c + Vector2(-r * 0.18, -r * 0.85), c + Vector2(r * 0.9, -r * 1.05), tint, r * 0.16)
			"gear":
				draw_arc(c, r * 0.58, 0.0, TAU, 22, tint, r * 0.34, true)
				draw_circle(c, r * 0.28, bg)
				for i in 8:
					var a := float(i) * TAU / 8.0
					var d := Vector2(cos(a), sin(a))
					draw_line(c + d * r * 0.64, c + d * r * 1.02, tint, r * 0.30, true)
			"bubble":
				_rrect(Rect2(c - Vector2(r * 1.3, r * 1.0), Vector2(r * 2.6, r * 1.75)), r * 0.5, tint)
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(-r * 0.7, r * 0.7),
					c + Vector2(-r * 0.2, r * 0.7),
					c + Vector2(-r * 0.85, r * 1.35),
				]), tint)
				draw_circle(c + Vector2(-r * 0.55, 0), r * 0.16, bg)
				draw_circle(c, r * 0.16, bg)
				draw_circle(c + Vector2(r * 0.55, 0), r * 0.16, bg)
			"camera":
				_rrect(Rect2(c - Vector2(r * 0.45, r * 1.25), Vector2(r * 0.9, r * 0.34)), r * 0.12, tint)
				_rrect(Rect2(c - Vector2(r * 1.35, r * 1.0), Vector2(r * 2.7, r * 1.95)), r * 0.35, tint)
				draw_circle(c, r * 0.62, bg)
				draw_arc(c, r * 0.62, 0.0, TAU, 20, tint, r * 0.22, true)
			"photo":
				_rrect(Rect2(c - Vector2(r * 1.35, r * 1.0), Vector2(r * 2.7, r * 2.0)), r * 0.35, tint)
				draw_circle(c + Vector2(-r * 0.6, -r * 0.35), r * 0.22, bg)
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(-r * 1.05, r * 0.8),
					c + Vector2(-r * 0.2, -r * 0.35),
					c + Vector2(r * 0.35, r * 0.3),
					c + Vector2(r * 0.75, r * 0.05),
					c + Vector2(r * 1.1, r * 0.8),
				]), bg)
			"call":
				draw_arc(c + Vector2(0, r * 0.35), r * 1.0, PI * 1.12, PI * 1.88, 22, tint, r * 0.46, true)
				draw_circle(c + Vector2(-r * 0.93, -r * 0.28), r * 0.30, tint)
				draw_circle(c + Vector2(r * 0.93, -r * 0.28), r * 0.30, tint)
			"search":
				draw_arc(c + Vector2(-r * 0.2, -r * 0.2), r * 0.72, 0.0, TAU, 20, tint, r * 0.24, true)
				draw_line(c + Vector2(r * 0.35, r * 0.35), c + Vector2(r * 0.95, r * 0.95), tint, r * 0.26, true)
			_:
				draw_circle(c, r, tint)


var _holder: Control
var _frame: Panel
var _screen: Control
var _home: Control
var _app_root: Control
var _app_title: Label
var _app_content: VBoxContainer
var _clock_label: Label
var _status_time: Label
var _current_app := ""
var _app_defs := {}


func _ready() -> void:
	name = "PhoneUI"
	# Anchors stay at zero: _layout() takes the viewport size itself, so this also
	# works when the phone is parented to a CanvasLayer (no Control parent).
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	for a in APPS:
		_app_defs[a["id"]] = a
	for id in SOON:
		_app_defs[id] = SOON[id]
	_build()
	resized.connect(_layout)
	get_viewport().size_changed.connect(_layout)
	_layout()


func _build() -> void:
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = Color(0, 0, 0, 0.66)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed:
			close()
	)
	add_child(dim)

	_holder = Control.new()
	_holder.name = "Holder"
	_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_holder.set_anchors_preset(Control.PRESET_CENTER)
	_holder.offset_left = -DESIGN.x * 0.5
	_holder.offset_top = -DESIGN.y * 0.5
	_holder.offset_right = DESIGN.x * 0.5
	_holder.offset_bottom = DESIGN.y * 0.5
	_holder.pivot_offset = DESIGN * 0.5
	add_child(_holder)

	_frame = Panel.new()
	_frame.name = "Frame"
	_frame.size = DESIGN
	var fsb := StyleBoxFlat.new()
	fsb.bg_color = Color(0.02, 0.03, 0.045, 1.0)
	fsb.border_color = Color(0.18, 0.20, 0.25)
	fsb.border_width_left = 3
	fsb.border_width_top = 3
	fsb.border_width_right = 3
	fsb.border_width_bottom = 3
	fsb.set_corner_radius_all(46)
	_frame.add_theme_stylebox_override("panel", fsb)
	_holder.add_child(_frame)

	_screen = Panel.new()
	_screen.name = "Screen"
	_screen.position = Vector2(INSET, INSET)
	_screen.size = SCREEN
	_screen.clip_contents = true
	var ssb := StyleBoxFlat.new()
	ssb.bg_color = Color(0.043, 0.055, 0.078)
	ssb.set_corner_radius_all(41)
	_screen.add_theme_stylebox_override("panel", ssb)
	_frame.add_child(_screen)

	_build_wallpaper(_screen)
	_build_status_bar(_screen)
	_build_home()
	_build_app_root()
	_build_home_indicator()


## Scale that fits the 360x740 device on a screen of this size.
func fit_scale(view: Vector2) -> float:
	if view.x <= 1.0 or view.y <= 1.0:
		return 1.0
	return clampf(minf(view.x * 0.92 / DESIGN.x, view.y * 0.94 / DESIGN.y), MIN_SCALE, MAX_SCALE)


## Fixed-size phone scaled to the screen, always centred.
func _layout() -> void:
	if not _holder:
		return
	var view := get_viewport_rect().size
	if view.x <= 1.0 or view.y <= 1.0:
		return
	# This node can be parented to a CanvasLayer, where no Control parent drives
	# its rect (it stayed 0x0 and the device landed in a corner). Take the screen
	# size directly instead of relying on anchors.
	if size != view:
		position = Vector2.ZERO
		size = view
	var k := fit_scale(view)
	_holder.pivot_offset = DESIGN * 0.5
	_holder.scale = Vector2(k, k)


func _build_wallpaper(parent: Control) -> void:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	g.colors = PackedColorArray([
		Color(0.11, 0.14, 0.24),
		Color(0.07, 0.09, 0.14),
		Color(0.035, 0.045, 0.07),
	])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill_from = Vector2(0.5, 0.0)
	tex.fill_to = Vector2(0.5, 1.0)
	tex.width = 8
	tex.height = 256
	var bg := TextureRect.new()
	bg.name = "Wallpaper"
	bg.texture = tex
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(bg)

	var violet := _glow(Color(0.52, 0.26, 0.92, 0.34))
	violet.position = Vector2(-130, -160)
	violet.size = Vector2(400, 400)
	parent.add_child(violet)

	var amber := _glow(Color(1.0, 0.60, 0.22, 0.20))
	amber.position = Vector2(70, 430)
	amber.size = Vector2(360, 360)
	parent.add_child(amber)


func _glow(colour: Color) -> TextureRect:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 1.0])
	g.colors = PackedColorArray([colour, Color(colour.r, colour.g, colour.b, 0.0)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 128
	tex.height = 128
	var r := TextureRect.new()
	r.texture = tex
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func _build_status_bar(parent: Control) -> void:
	var island := Panel.new()
	island.name = "DynamicIsland"
	island.position = Vector2((SCREEN.x - 76.0) * 0.5, 9.0)
	island.size = Vector2(76, 21)
	var isb := StyleBoxFlat.new()
	isb.bg_color = Color(0.01, 0.01, 0.02)
	isb.set_corner_radius_all(11)
	island.add_theme_stylebox_override("panel", isb)
	island.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(island)

	var lens := Panel.new()
	lens.position = Vector2(56, 6)
	lens.size = Vector2(9, 9)
	var lsb := StyleBoxFlat.new()
	lsb.bg_color = Color(0.10, 0.13, 0.20)
	lsb.set_corner_radius_all(5)
	lens.add_theme_stylebox_override("panel", lsb)
	lens.mouse_filter = Control.MOUSE_FILTER_IGNORE
	island.add_child(lens)

	_status_time = _label("9:41", 13, Color(0.94, 0.95, 1.0, 0.95))
	_status_time.name = "StatusTime"
	_status_time.position = Vector2(24, 12)
	_status_time.size = Vector2(70, 18)
	parent.add_child(_status_time)

	var right := HBoxContainer.new()
	right.name = "StatusRight"
	right.alignment = BoxContainer.ALIGNMENT_END
	right.add_theme_constant_override("separation", 6)
	right.position = Vector2(0, 14)
	right.size = Vector2(SCREEN.x - 24.0, 14)
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(right)

	var bars := Control.new()
	bars.custom_minimum_size = Vector2(16, 11)
	bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in 4:
		var bar := ColorRect.new()
		bar.color = Color(0.94, 0.95, 1.0, 0.92 if i < 3 else 0.32)
		bar.position = Vector2(i * 4.0, 11.0 - (4.0 + i * 2.0))
		bar.size = Vector2(3, 4 + i * 2)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bars.add_child(bar)
	right.add_child(bars)

	right.add_child(_label("5G", 10, Color(0.94, 0.95, 1.0, 0.9)))

	var batt := Panel.new()
	batt.custom_minimum_size = Vector2(25, 12)
	batt.size = Vector2(25, 12)
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = Color(0, 0, 0, 0)
	bsb.border_color = Color(0.94, 0.95, 1.0, 0.65)
	bsb.set_border_width_all(1)
	bsb.set_corner_radius_all(3)
	batt.add_theme_stylebox_override("panel", bsb)
	batt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := Panel.new()
	fill.name = "BatteryFill"
	fill.position = Vector2(2, 2)
	fill.size = Vector2(15, 8)
	var fill_sb := StyleBoxFlat.new()
	fill_sb.bg_color = Color(0.93, 0.95, 1.0)
	fill_sb.set_corner_radius_all(2)
	fill.add_theme_stylebox_override("panel", fill_sb)
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	batt.add_child(fill)
	var nub := ColorRect.new()
	nub.color = Color(0.94, 0.95, 1.0, 0.65)
	nub.position = Vector2(25, 4)
	nub.size = Vector2(2, 4)
	nub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	batt.add_child(nub)
	right.add_child(batt)


func _build_home() -> void:
	_home = Control.new()
	_home.name = "Home"
	_home.set_anchors_preset(Control.PRESET_FULL_RECT)
	_home.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.add_child(_home)

	_clock_label = _label("9:41", 62, Color(1, 1, 1, 0.96))
	_clock_label.name = "Clock"
	_clock_label.position = Vector2(0, 58)
	_clock_label.size = Vector2(SCREEN.x, 76)
	_clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_home.add_child(_clock_label)

	var date := _label(_date_text(), 13, Color(0.92, 0.94, 1.0, 0.70))
	date.position = Vector2(0, 134)
	date.size = Vector2(SCREEN.x, 18)
	date.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_home.add_child(date)

	# Search pill.
	var pill := Panel.new()
	pill.name = "Search"
	pill.position = Vector2(24, 172)
	pill.size = Vector2(SCREEN.x - 48.0, 36)
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(1, 1, 1, 0.10)
	psb.border_color = Color(1, 1, 1, 0.08)
	psb.set_border_width_all(1)
	psb.set_corner_radius_all(18)
	pill.add_theme_stylebox_override("panel", psb)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_home.add_child(pill)

	var mag := SkyIcon.new()
	mag.kind = "search"
	mag.tint = Color(1, 1, 1, 0.55)
	mag.size = Vector2(14, 14)
	mag.position = Vector2(15, 11)
	pill.add_child(mag)
	var hint := _label("Search apps", 12, Color(1, 1, 1, 0.55))
	hint.position = Vector2(36, 9)
	hint.size = Vector2(200, 18)
	pill.add_child(hint)

	# App grid: 4 columns, squircle icons, labels underneath.
	var cols := 4
	var cell_w := (SCREEN.x - 44.0) / float(cols)
	var cell_h := 82.0
	for i in APPS.size():
		var app: Dictionary = APPS[i]
		var row := floori(float(i) / float(cols))
		var col := i % cols
		var x := 22.0 + float(col) * cell_w
		var y := 230.0 + float(row) * cell_h
		var b := _app_button(str(app["id"]), app, 58.0, 17.0, 58.0)
		b.position = Vector2(x + (cell_w - 58.0) * 0.5, y)
		_home.add_child(b)
		var lbl := _label(str(app["label"]), 10, Color(0.96, 0.97, 1.0, 0.92))
		lbl.position = Vector2(x, y + 61.0)
		lbl.size = Vector2(cell_w, 14)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.clip_text = true
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_home.add_child(lbl)

	# Now-playing widget.
	var card := Panel.new()
	card.name = "NowPlaying"
	card.position = Vector2(22, 424)
	card.size = Vector2(SCREEN.x - 44.0, 96)
	var csb := StyleBoxFlat.new()
	csb.bg_color = Color(1, 1, 1, 0.075)
	csb.border_color = Color(1, 1, 1, 0.07)
	csb.set_border_width_all(1)
	csb.set_corner_radius_all(20)
	card.add_theme_stylebox_override("panel", csb)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_home.add_child(card)

	var kicker := _label("NOW PLAYING", 9, Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.95))
	kicker.position = Vector2(18, 13)
	kicker.size = Vector2(200, 14)
	card.add_child(kicker)
	var track := _label("Radio Gully", 16, INK)
	track.position = Vector2(18, 28)
	track.size = Vector2(220, 22)
	card.add_child(track)
	card.add_child(_mini("desi hip-hop  ·  live", Vector2(18, 52), Vector2(200, 16)))

	var track_bg := ColorRect.new()
	track_bg.color = Color(1, 1, 1, 0.14)
	track_bg.position = Vector2(18, 78)
	track_bg.size = Vector2(SCREEN.x - 96.0, 3)
	track_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(track_bg)
	var track_fill := ColorRect.new()
	track_fill.color = Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.9)
	track_fill.position = Vector2(18, 78)
	track_fill.size = Vector2((SCREEN.x - 96.0) * 0.36, 3)
	track_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(track_fill)

	# Page dots.
	for i in 2:
		var dot := Panel.new()
		dot.position = Vector2(SCREEN.x * 0.5 - 13.0 + float(i) * 14.0, 592)
		dot.size = Vector2(6, 6)
		var dsb := StyleBoxFlat.new()
		dsb.bg_color = Color(1, 1, 1, 0.85 if i == 0 else 0.28)
		dsb.set_corner_radius_all(3)
		dot.add_theme_stylebox_override("panel", dsb)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_home.add_child(dot)

	# Dock.
	var dock := Panel.new()
	dock.name = "Dock"
	dock.position = Vector2(20, SCREEN.y - 96.0)
	dock.size = Vector2(SCREEN.x - 40.0, 76)
	var dsb2 := StyleBoxFlat.new()
	dsb2.bg_color = Color(1, 1, 1, 0.10)
	dsb2.border_color = Color(1, 1, 1, 0.08)
	dsb2.set_border_width_all(1)
	dsb2.set_corner_radius_all(26)
	dock.add_theme_stylebox_override("panel", dsb2)
	dock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_home.add_child(dock)

	var slot := 0
	for id in DOCK:
		var app: Dictionary = _app_defs.get(id, {"label": id.capitalize(), "icon": "star", "color": Color(0.4, 0.45, 0.55)})
		var b := _app_button(str(id), app, 52.0, 15.0, 52.0)
		b.position = Vector2(20.0 + float(slot) * 72.0, 12.0)
		dock.add_child(b)
		slot += 1


func _build_home_indicator() -> void:
	var bar := Panel.new()
	bar.name = "HomeBar"
	bar.position = Vector2((SCREEN.x - 104.0) * 0.5, SCREEN.y - 14.0)
	bar.size = Vector2(104, 4)
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = Color(1, 1, 1, 0.55)
	bsb.set_corner_radius_all(2)
	bar.add_theme_stylebox_override("panel", bsb)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.add_child(bar)

	var tap := Button.new()
	tap.name = "CloseButton"
	tap.flat = true
	tap.tooltip_text = "Close phone"
	tap.focus_mode = Control.FOCUS_NONE
	tap.position = Vector2((SCREEN.x - 140.0) * 0.5, SCREEN.y - 26.0)
	tap.size = Vector2(140, 26)
	tap.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	tap.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	tap.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	tap.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	tap.pressed.connect(close)
	_screen.add_child(tap)


func _build_app_root() -> void:
	_app_root = Control.new()
	_app_root.name = "AppView"
	_app_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_app_root.visible = false
	_app_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.add_child(_app_root)

	var back := Button.new()
	back.name = "BackButton"
	back.text = "◀"
	back.position = Vector2(16, 42)
	back.size = Vector2(36, 32)
	back.focus_mode = Control.FOCUS_NONE
	back.add_theme_font_size_override("font_size", 14)
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = Color(1, 1, 1, 0.10)
	bsb.set_corner_radius_all(10)
	back.add_theme_stylebox_override("normal", bsb)
	var bh := bsb.duplicate()
	bh.bg_color = Color(1, 1, 1, 0.18)
	back.add_theme_stylebox_override("hover", bh)
	back.add_theme_stylebox_override("pressed", bh)
	back.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	back.pressed.connect(_go_home)
	_app_root.add_child(back)

	_app_title = _label("", 19, ACCENT)
	_app_title.position = Vector2(60, 44)
	_app_title.size = Vector2(SCREEN.x - 76.0, 30)
	_app_root.add_child(_app_title)

	var scroll := ScrollContainer.new()
	scroll.name = "AppScroll"
	scroll.position = Vector2(16, 88)
	scroll.size = Vector2(SCREEN.x - 32.0, SCREEN.y - 128.0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_app_root.add_child(scroll)

	_app_content = VBoxContainer.new()
	_app_content.name = "AppContent"
	_app_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_app_content.add_theme_constant_override("separation", 8)
	scroll.add_child(_app_content)


func _app_button(id: String, app: Dictionary, box: float, radius: float, icon_size: float) -> Button:
	var b := Button.new()
	b.name = "App_" + id
	b.custom_minimum_size = Vector2(box, box)
	b.size = Vector2(box, box)
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = str(app["label"])
	var col: Color = app["color"]
	b.add_theme_stylebox_override("normal", _squircle(col, radius))
	b.add_theme_stylebox_override("hover", _squircle(col.lightened(0.14), radius))
	b.add_theme_stylebox_override("pressed", _squircle(col.darkened(0.20), radius))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var ic := SkyIcon.new()
	ic.kind = str(app["icon"])
	ic.tint = Color(1, 1, 1, 0.96)
	ic.bg = col
	ic.size = Vector2(icon_size, icon_size)
	ic.position = Vector2((box - icon_size) * 0.5, (box - icon_size) * 0.5)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(ic)
	b.pressed.connect(func() -> void: _open_app(id))
	return b


func _squircle(colour: Color, radius: float) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = colour
	sb.set_corner_radius_all(int(radius))
	sb.shadow_color = Color(0, 0, 0, 0.28)
	sb.shadow_size = 3
	sb.shadow_offset = Vector2(0, 2)
	return sb


# --- app content -------------------------------------------------------------

func _label(text: String, size := 12, colour := Color(0.92, 0.93, 0.95)) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	return l


func _mini(text: String, pos: Vector2, dim: Vector2) -> Label:
	var l := _label(text, 11, Color(1, 1, 1, 0.60))
	l.position = pos
	l.size = dim
	return l


func _card(height := 0.0) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 1, 1, 0.07)
	sb.border_color = Color(1, 1, 1, 0.06)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	p.add_theme_stylebox_override("panel", sb)
	if height > 0.0:
		p.custom_minimum_size = Vector2(0, height)
	return p


func _open_app(id: String) -> void:
	_current_app = id
	_home.visible = false
	_app_root.visible = true
	_app_title.text = str(_app_defs.get(id, {}).get("label", id.capitalize()))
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
		_:
			_fill_soon(id)


func _go_home() -> void:
	_current_app = ""
	_app_root.visible = false
	_home.visible = true


func _fill_soon(id: String) -> void:
	var app: Dictionary = _app_defs.get(id, {})
	var card := _card()
	var v := VBoxContainer.new()
	card.add_child(v)
	v.add_child(_label(str(app.get("label", id.capitalize())), 16))
	v.add_child(_label("Lands in M2. Calls, camera and gallery need the mission runtime.", 11, Color(1, 1, 1, 0.55)))
	_app_content.add_child(card)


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
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(t)
		var st: String = m["status"]
		row.add_child(_label(st, 10, Color(0.35, 0.90, 0.50) if st == "ACTIVE" else Color(0.55, 0.58, 0.62)))
		v.add_child(row)
		v.add_child(_label("Reward  " + m["reward"], 11, ACCENT))
		_app_content.add_child(card)
	_app_content.add_child(_label("Mission runtime + rewards land in M2.", 10, Color(1, 1, 1, 0.45)))


func _fill_map() -> void:
	var map_panel := Panel.new()
	map_panel.custom_minimum_size = Vector2(0, 210)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.12, 0.10)
	sb.set_corner_radius_all(14)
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
		asb.bg_color = Color(0.88, 0.33, 0.20)
		asb.set_corner_radius_all(17)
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
	_app_content.add_child(_label("Radio + DJ stingers land in M2.", 10, Color(1, 1, 1, 0.45)))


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
		save_btn.pressed.connect(func() -> void: _save_slot(s))
		row.add_child(save_btn)
		var load_btn := Button.new()
		load_btn.text = "Load"
		load_btn.custom_minimum_size = Vector2(60, 28)
		load_btn.pressed.connect(func() -> void: _load_slot(s))
		row.add_child(load_btn)
		_app_content.add_child(row)

	_app_content.add_child(_label("Settings persist via save slots.", 10, Color(1, 1, 1, 0.45)))


# --- clock / open / close ----------------------------------------------------

# Looked up by path, not by global name: the SaveSystem autoload is not visible at
# compile time when a headless `--script` test loads this file.
func _save_slot(slot: int) -> void:
	var saves := get_node_or_null("/root/SaveSystem")
	if saves and saves.has_method("save"):
		saves.save(slot)


func _load_slot(slot: int) -> void:
	var saves := get_node_or_null("/root/SaveSystem")
	if saves and saves.has_method("load_slot"):
		saves.load_slot(slot)

func _date_text() -> String:
	var d := Time.get_date_dict_from_system()
	var days := ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
	var months := ["January", "February", "March", "April", "May", "June", "July",
		"August", "September", "October", "November", "December"]
	var wd: int = clampi(int(d["weekday"]), 0, 6)
	var mo: int = clampi(int(d["month"]) - 1, 0, 11)
	return "%s, %d %s" % [days[wd], int(d["day"]), months[mo]]


func _process(_delta: float) -> void:
	if not visible:
		return
	var t := Time.get_time_string_from_system()
	if t.length() >= 5:
		t = t.substr(0, 5)
	if _clock_label and _clock_label.text != t:
		_clock_label.text = t
	if _status_time and _status_time.text != t:
		_status_time.text = t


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
	# The screen can change size between opens (rotation, window resize).
	_layout.call_deferred()


func close() -> void:
	visible = false
	_current_app = ""


func toggle() -> void:
	if visible:
		close()
	else:
		open()
