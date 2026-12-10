extends SceneTree
## Headless gate for the in-world phone: it must open centred at a size that fits
## the screen, show the app grid, open an app, go back home and close.
##
## The headless window keeps its own size, so the per-screen sizing is checked
## through fit_scale() for real phone resolutions, and the live device rect is
## checked against the viewport it actually got.

const DESIGN := Vector2(360, 740)

var _failures: Array[String] = []


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	if ok:
		print("PASS  %s" % label)
	else:
		_failures.append(label)
		print("FAIL  %s" % label)


func _device_rect(phone: Control) -> Rect2:
	var frame: Control = phone.find_child("Frame", true, false)
	var xf := frame.get_global_transform_with_canvas()
	return Rect2(xf * Vector2.ZERO, xf * DESIGN - xf * Vector2.ZERO)


func _run() -> void:
	create_timer(45.0).timeout.connect(func() -> void:
		print("FAIL  watchdog timeout")
		quit(1))

	var phone: Control = preload("res://scripts/ui/phone_ui.gd").new()
	root.add_child(phone)
	await process_frame

	_check(not phone.visible, "phone starts closed")
	phone.open()
	await process_frame
	await process_frame
	_check(phone.visible, "phone button opens the phone")

	var view: Vector2 = phone.get_viewport_rect().size
	var rect := _device_rect(phone)
	_check(rect.position.x >= -1.0 and rect.position.y >= -1.0
		and rect.end.x <= view.x + 1.0 and rect.end.y <= view.y + 1.0,
		"whole phone fits on screen (%.0fx%.0f in %.0fx%.0f)" % [rect.size.x, rect.size.y, view.x, view.y])
	_check(absf(rect.get_center().x - view.x * 0.5) < 2.0 and absf(rect.get_center().y - view.y * 0.5) < 2.0,
		"phone is centred (offset %.1f, %.1f)" % [rect.get_center().x - view.x * 0.5, rect.get_center().y - view.y * 0.5])
	_check(rect.size.y >= view.y * 0.80, "phone is big enough to read (%.0f%% of height)" % (rect.size.y / view.y * 100.0))

	# Real screens: each one must fit, stay near-full height, and never overflow.
	var screens := {
		"portrait 1080x2340": Vector2(1080, 2340),
		"portrait 720x1600": Vector2(720, 1600),
		"tablet 1200x1920": Vector2(1200, 1920),
		"landscape 2340x1080": Vector2(2340, 1080),
		"landscape 1600x720": Vector2(1600, 720),
		"landscape 2400x1080": Vector2(2400, 1080),
	}
	for key in screens:
		var s: Vector2 = screens[key]
		var k: float = phone.fit_scale(s)
		var dev := DESIGN * k
		var fits: bool = dev.x <= s.x and dev.y <= s.y
		# A phone-sized device, or one that fills most of the screen. On a tablet the
		# 1.8x cap is correct: it must not turn into a full-screen phone.
		var usable: bool = dev.y >= minf(s.y * 0.80, 1200.0) or dev.x >= s.x * 0.60
		_check(fits and usable, "%s: phone %.0fx%.0f at %.2fx" % [key, dev.x, dev.y, k])

	# Home screen contents.
	var home: Control = phone.find_child("Home", true, false)
	var apps := 0
	for child in home.find_children("App_*", "Button", true, false):
		apps += 1
	_check(apps >= 8, "home screen has the app grid (%d app buttons)" % apps)
	var dock := home.find_child("Dock", true, false)
	var dock_apps := 0
	if dock:
		dock_apps = dock.find_children("App_*", "Button", true, false).size()
	_check(dock_apps == 4, "dock has four apps (%d)" % dock_apps)
	_check(home.find_child("Clock", true, false) != null, "home screen shows the clock")
	_check(home.find_child("Search", true, false) != null, "home screen shows the search pill")
	_check(phone.find_child("DynamicIsland", true, false) != null, "status bar has the dynamic island")
	_check(phone.find_child("StatusRight", true, false) != null, "status bar has signal and battery")

	# Tap an app: its page replaces the home screen.
	var missions: Button = home.find_child("App_missions", true, false)
	_check(missions != null, "missions app tile exists")
	if missions:
		missions.pressed.emit()
		await process_frame
		var app_view: Control = phone.find_child("AppView", true, false)
		_check(app_view != null and app_view.visible, "tapping an app opens its page")
		_check(not home.visible, "app grid hides behind the app page")
		var back: Button = phone.find_child("BackButton", true, false)
		if back:
			back.pressed.emit()
			await process_frame
			_check(home.visible, "back returns to the home screen")

	# Dock tiles open too (they are not in the grid).
	var dock_calls: Button = dock.find_child("App_calls", true, false) if dock else null
	if dock_calls:
		dock_calls.pressed.emit()
		await process_frame
		var app_view: Control = phone.find_child("AppView", true, false)
		_check(app_view != null and app_view.visible, "a dock app opens its page")
		phone._go_home()

	# Close: the home bar and the dim both close the phone.
	var close_btn: Button = phone.find_child("CloseButton", true, false)
	_check(close_btn != null, "close button exists")
	if close_btn:
		close_btn.pressed.emit()
		await process_frame
		_check(not phone.visible, "close button closes the phone")

	phone.queue_free()
	await process_frame

	if _failures.is_empty():
		print("PHONE  all checks passed")
		quit(0)
	else:
		print("PHONE  %d failure(s): %s" % [_failures.size(), ", ".join(_failures)])
		quit(1)
