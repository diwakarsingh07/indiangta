class_name PerfHUD
extends CanvasLayer
## On-device performance readout — the numbers behind the gates in
## docs/PERFORMANCE_BUDGET.md. Auto-on for debug builds and every mobile build
## (Game.show_perf), toggle with P.

const SAMPLE_WINDOW := 0.5

var _label: Label
var _accum := 0.0
var _frames := 0
var _min_fps := 999
var _peak_draws := 0
var _peak_prims := 0
var _since_reset := 0.0


func _ready() -> void:
	layer = 100
	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.position = Vector2(16, 16)
	panel.modulate = Color(1, 1, 1, 0.88)
	add_child(panel)

	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_%s" % side, 8)
	panel.add_child(margin)

	_label = Label.new()
	_label.name = "Readout"
	_label.add_theme_font_size_override("font_size", 18 if OS.has_feature("mobile") else 14)
	_label.add_theme_color_override("font_color", Color(0.95, 0.93, 0.86))
	_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_label.add_theme_constant_override("outline_size", 4)
	margin.add_child(_label)

	visible = Game.show_perf


func _process(delta: float) -> void:
	visible = Game.show_perf
	if not visible:
		return

	var fps := Engine.get_frames_per_second()
	var draws := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var prims := int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	var mem_mb := Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))

	_accum += delta
	_frames += 1
	_since_reset += delta
	_min_fps = mini(_min_fps, fps)
	_peak_draws = maxi(_peak_draws, draws)
	_peak_prims = maxi(_peak_prims, prims)

	if _accum >= SAMPLE_WINDOW:
		_accum = 0.0
		_frames = 0

	_label.text = "%s\nfps %d  min %d  |  %.1f ms\n" % [
		Game.version_string(),
		fps,
		_min_fps,
		1000.0 / maxf(fps, 1.0),
	]
	_label.text += "draws %d / 300  |  prims %s / 250k\n" % [
		draws,
		_short(prims),
	]
	_label.text += "mem %.0f MB  |  nodes %d\n" % [mem_mb, nodes]
	_label.text += "peaks  draws %d  prims %s   (tap P to reset)" % [_peak_draws, _short(_peak_prims)]

	# Keep peaks meaningful: reset them every 30 s so a long idle does not hide
	# a spike from the reviewer.
	if _since_reset > 30.0:
		_reset_peaks()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R:
		_reset_peaks()


func _reset_peaks() -> void:
	_min_fps = 999
	_peak_draws = 0
	_peak_prims = 0
	_since_reset = 0.0


func _short(value: int) -> String:
	if value >= 1000:
		return "%.1fk" % (value / 1000.0)
	return str(value)
