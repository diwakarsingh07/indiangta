class_name CharacterSwitcher
extends CanvasLayer
## M0 debug UI: one button per playable character, so the cast is inspectable
## on a phone with no keyboard. Replaced by the phone's Contacts app at M2.

var _player: DebugPlayer
var _buttons: Array[Button] = []
var _caption: Label


func bind(player: DebugPlayer) -> void:
	_player = player
	_caption = Label.new()
	_caption.add_theme_font_size_override("font_size", 18 if OS.has_feature("mobile") else 15)
	_caption.add_theme_color_override("font_color", Color(0.95, 0.93, 0.86))
	_caption.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_caption.add_theme_constant_override("outline_size", 4)
	_caption.text = "tap a name, drag to look"
	add_child(_caption)
	_caption.position = Vector2(20, 0)

	var names := player.character_names()
	for i in names.size():
		var button := Button.new()
		button.text = names[i]
		button.custom_minimum_size = Vector2(0, 26 if not OS.has_feature("mobile") else 40)
		button.toggle_mode = true
		button.button_pressed = i == 0
		button.pressed.connect(_on_button.bind(i))
		add_child(button)
		_buttons.append(button)

	player.character_changed.connect(_on_character_changed)
	_layout()
	_on_character_changed(names[0] if names.size() > 0 else "")


func _on_button(index: int) -> void:
	if _player:
		_player.set_active(index)


func _on_character_changed(display_name: String) -> void:
	if _caption:
		var def: CharacterDef = _player.active_def() if _player else null
		_caption.text = "%s — %s" % [display_name, def.tagline] if def else display_name
	if _player:
		for i in _buttons.size():
			_buttons[i].button_pressed = i == _player.active_index()


func _layout() -> void:
	var viewport := get_viewport()
	if viewport == null:
		return
	var size := viewport.get_visible_rect().size
	var y := size.y - (150.0 if OS.has_feature("mobile") else 110.0)
	var total := 0.0
	for button in _buttons:
		total += 110.0 if OS.has_feature("mobile") else 80.0
	var x := (size.x - total) * 0.5
	for button in _buttons:
		var width := 110.0 if OS.has_feature("mobile") else 80.0
		button.position = Vector2(x, y)
		button.size = Vector2(width - 8.0, 40.0 if OS.has_feature("mobile") else 26.0)
		x += width
	if _caption:
		_caption.position = Vector2(20, size.y - 120.0 if OS.has_feature("mobile") else size.y - 92.0)
