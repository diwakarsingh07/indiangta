class_name DebugPlayer
extends Node3D
## M0 debug walker + orbit camera. NOT the M1 on-foot system: no collision,
## no cover, no climbing, no animation blending. It exists so the cast can be
## inspected at street level on a phone.
##
## Keyboard: WASD move, Shift run, 1/2 pick character, Tab cycle, P toggle perf.
## Touch: drag to look, tap a name button in the switcher to swap.

signal character_changed(display_name: String)

const WALK_SPEED := 2.4
const RUN_SPEED := 4.8
const TURN_RATE := 12.0
const CAM_DISTANCE := 4.4
const CAM_FOCUS_HEIGHT := 1.22

var camera: Camera3D

var health := 100.0
var max_health := 100.0

var _rigs: Array[CharacterRig] = []
var _active := 0
var _yaw := 0.0
var _pitch := 11.0
var _mouse_look := false


func attach(rigs: Array[CharacterRig], cam: Camera3D) -> void:
	_rigs = rigs
	camera = cam
	if _rigs.is_empty():
		push_warning("DebugPlayer: no character rigs attached")
		return
	set_active(0)
	_update_camera()


func character_names() -> PackedStringArray:
	var names := PackedStringArray()
	for rig in _rigs:
		if rig and rig.def:
			names.append(rig.def.display_name)
	return names


func set_active(index: int) -> void:
	if _rigs.is_empty():
		return
	_active = clampi(index, 0, _rigs.size() - 1)
	for i in _rigs.size():
		_rigs[i].visible = i == _active
	var rig := _rigs[_active]
	if rig and rig.def:
		character_changed.emit(rig.def.display_name)


func active_index() -> int:
	return _active


func apply_damage(amount: float) -> void:
	health = maxf(health - amount, 0.0)

func request_jump() -> void:
	# M1 vertical slice: simple hop. Full physics arrives with the on-foot system.
	position.y += 0.6

func active_def() -> CharacterDef:
	if _rigs.is_empty():
		return null
	return _rigs[_active].def


func _physics_process(delta: float) -> void:
	var ix := 0.0
	var iz := 0.0
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		iz -= 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		iz += 1.0
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		ix -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		ix += 1.0
	# Touch joystick (phone) — additive with keyboard.
	var j := Game.joystick_dir
	ix += j.x
	iz += j.y
	# Pushing the touch stick to the rim sprints, so the run cycle is reachable
	# on a phone (no Shift key there).
	var sprint_input := Input.is_physical_key_pressed(KEY_SHIFT) or j.length() > 0.80

	var direction := Vector3(ix, 0.0, iz)
	var input_len := minf(direction.length(), 1.0)
	var moving := input_len > 0.05
	var speed_now := 0.0
	if moving:
		direction = direction.normalized().rotated(Vector3.UP, deg_to_rad(_yaw))
		var speed := RUN_SPEED if sprint_input else WALK_SPEED
		speed_now = speed * input_len
		position += direction * speed_now * delta
		# Keep the debug walker inside the test block; real collision arrives at M1.
		position.x = clampf(position.x, -14.0, 14.0)
		position.z = clampf(position.z, -74.0, 74.0)
		var target_yaw := atan2(-direction.x, -direction.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, clampf(TURN_RATE * delta, 0.0, 1.0))

	for rig in _rigs:
		if rig:
			rig.set_locomotion(speed_now)
	_update_camera()


func _process(_delta: float) -> void:
	_update_camera()


func _update_camera() -> void:
	if camera == null:
		return
	var focus := position + Vector3.UP * CAM_FOCUS_HEIGHT
	var yaw_r := deg_to_rad(_yaw)
	var pitch_r := deg_to_rad(_pitch)
	var offset := Vector3(
		sin(yaw_r) * cos(pitch_r),
		sin(pitch_r),
		cos(yaw_r) * cos(pitch_r)
	) * CAM_DISTANCE
	camera.global_position = focus + offset
	camera.look_at(focus, Vector3.UP)


func _unhandled_input(event: InputEvent) -> void:
	# Drag to look (mouse held / touch). Never capture the mouse: capturing it
	# made HUD and phone buttons unclickable, which is why the GUI felt dead.
	if event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
		_look(event.relative)
	elif event is InputEventScreenDrag:
		_look(event.relative)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1:
				set_active(0)
			KEY_2:
				set_active(1)
			KEY_TAB:
				set_active((_active + 1) % maxi(_rigs.size(), 1))
			KEY_P:
				Game.show_perf = not Game.show_perf


func _look(relative: Vector2) -> void:
	_yaw = fmod(_yaw - relative.x * 0.18, 360.0)
	_pitch = clampf(_pitch + relative.y * 0.12, -10.0, 65.0)
