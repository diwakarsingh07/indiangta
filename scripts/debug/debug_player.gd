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

# Movement feel: the old controller snapped straight to max speed and stopped
# dead, which read as "controls nahi chal rahe". Now she accelerates, turns
# smoothly, and keeps a little momentum in the air.
const ACCEL := 16.0
const DECEL := 22.0
const AIR_CONTROL := 0.35

# Input forgiveness: a jump pressed just before landing still fires (buffer),
# and one pressed just after a ledge still fires (coyote time).
const JUMP_BUFFER := 0.15
const COYOTE_TIME := 0.10
const LOOK_SENS := 0.20

# A jump is a ballistic arc with a floor, never a free height stack.
const GRAVITY := 18.0
const JUMP_SPEED := 5.2
const GROUND_Y := 0.1

var camera: Camera3D

var health := 100.0
var max_health := 100.0

var _rigs: Array[CharacterRig] = []
var _active := 0
var _yaw := 0.0
var _pitch := 11.0
var _mouse_look := false

var _speed := 0.0
var _move_dir := Vector3.ZERO
var _vy := 0.0
var _grounded := true
var _jump_buffer := 0.0
var _coyote := 0.0

var _cam_yaw := 0.0
var _cam_pitch := 11.0

var _weapons: WeaponSystem


func attach(rigs: Array[CharacterRig], cam: Camera3D) -> void:
	_rigs = rigs
	camera = cam
	_cam_yaw = deg_to_rad(_yaw)
	_cam_pitch = _pitch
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


func active_rig() -> CharacterRig:
	if _rigs.is_empty():
		return null
	return _rigs[_active]


func equip_weapons(system: WeaponSystem) -> void:
	_weapons = system


func fire_weapon() -> void:
	if _weapons != null:
		_weapons.trigger_down()


func release_trigger() -> void:
	if _weapons != null:
		_weapons.trigger_up()


func reload_weapon() -> void:
	if _weapons != null:
		_weapons.start_reload()


func switch_weapon() -> String:
	return _weapons.switch_slot() if _weapons != null else ""


func weapon_name() -> String:
	return _weapons.weapon_name() if _weapons != null else ""


func ammo_text() -> String:
	return _weapons.ammo_text() if _weapons != null else ""


## Camera kick: identical to a thumb flick, so it goes through the same
## smoothing instead of snapping the view.
func add_recoil(pitch_kick: float, yaw_kick: float) -> void:
	_pitch = clampf(_pitch - pitch_kick, -12.0, 68.0)
	_yaw = fmod(_yaw + yaw_kick, 360.0)


func active_index() -> int:
	return _active


func apply_damage(amount: float) -> void:
	health = maxf(health - amount, 0.0)

func request_jump() -> void:
	# Buffered instead of edge-triggered: a tap in the last 150 ms before
	# touching down still jumps on landing, and mashing cannot stack height.
	_jump_buffer = JUMP_BUFFER

func is_grounded() -> bool:
	return _grounded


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
	var sprint_input := Input.is_physical_key_pressed(KEY_SHIFT) or j.length() > 0.92

	var direction := Vector3(ix, 0.0, iz)
	var input_len := minf(direction.length(), 1.0)
	var moving := input_len > 0.08
	var target_speed := 0.0
	if moving:
		direction = direction.normalized().rotated(Vector3.UP, deg_to_rad(_yaw))
		target_speed = (RUN_SPEED if sprint_input else WALK_SPEED) * input_len
		# Turn into the new direction instead of snapping to it.
		if _move_dir.length() < 0.01:
			_move_dir = direction
		else:
			_move_dir = _move_dir.lerp(direction, clampf(14.0 * delta, 0.0, 1.0)).normalized()

	var rate := (ACCEL if target_speed > _speed else DECEL) * (1.0 if _grounded else AIR_CONTROL)
	_speed = move_toward(_speed, target_speed, rate * delta)
	var speed_now := 0.0
	if _speed > 0.02 and _move_dir.length() > 0.01:
		speed_now = _speed
		position += _move_dir * _speed * delta
		var target_yaw := atan2(-_move_dir.x, -_move_dir.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, clampf(TURN_RATE * delta, 0.0, 1.0))

	# Keep the debug walker inside the test block; real collision arrives at M1.
	position.x = clampf(position.x, -14.0, 14.0)
	position.z = clampf(position.z, -74.0, 74.0)

	# Gravity returns her to the street; the ground is at a known height.
	_vy -= GRAVITY * delta
	position.y += _vy * delta
	if position.y <= GROUND_Y:
		position.y = GROUND_Y
		_vy = 0.0
		_grounded = true
	else:
		_grounded = false

	# Jump buffer + coyote window.
	_jump_buffer = maxf(_jump_buffer - delta, 0.0)
	_coyote = maxf(_coyote - delta, 0.0)
	if _grounded:
		_coyote = COYOTE_TIME
	if _jump_buffer > 0.0 and (_grounded or _coyote > 0.0):
		_jump_buffer = 0.0
		_coyote = 0.0
		_vy = JUMP_SPEED
		_grounded = false

	for rig in _rigs:
		if rig:
			rig.set_locomotion(speed_now)
			rig.set_airborne(not _grounded)
	_update_camera(delta)


func _process(delta: float) -> void:
	_update_camera(delta)


func _update_camera(delta := 0.016) -> void:
	if camera == null:
		return
	# The camera chases the look angle instead of snapping to it, so a thumb
	# flick glides to a stop rather than teleporting the view.
	var smooth := 1.0 - exp(-18.0 * delta)
	_cam_yaw = lerp_angle(_cam_yaw, deg_to_rad(_yaw), smooth)
	_cam_pitch = lerpf(_cam_pitch, _pitch, smooth)
	var focus := position + Vector3.UP * CAM_FOCUS_HEIGHT
	var pitch_r := deg_to_rad(_cam_pitch)
	var offset := Vector3(
		sin(_cam_yaw) * cos(pitch_r),
		sin(pitch_r),
		cos(_cam_yaw) * cos(pitch_r)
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
	elif event is InputEventKey and not event.pressed and event.keycode == KEY_F:
		release_trigger()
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
			KEY_F:
				fire_weapon()
			KEY_R:
				reload_weapon()
			KEY_Q:
				switch_weapon()


func _look(relative: Vector2) -> void:
	_yaw = fmod(_yaw - relative.x * LOOK_SENS, 360.0)
	_pitch = clampf(_pitch + relative.y * LOOK_SENS * 0.7, -12.0, 68.0)
