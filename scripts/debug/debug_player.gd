class_name DebugPlayer
extends CharacterBody3D
## Debug walker + orbit camera. It has a real capsule collider, so walls,
## buildings, cars and props stop it. No cover, no climbing yet.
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
const FOOTPATH_Y := 0.5
const ROAD_HALF := 6.0
const KERB_RAMP := 0.55

var camera: Camera3D

var health := 100.0
var max_health := 100.0

## World limits (x, z, width, depth). The 150 m lane clamps to a small box; the
## city map sets the whole 1.7 x 1.5 km world.
var bounds := Rect2(-14.0, -120.0, 28.0, 240.0)
## The lane has a kerb ramp; the city is flat or follows the terrain.
var use_kerb := true
var flat_ground := 0.1
## Optional ground height function: `func(x, z) -> float`.
var ground_sampler: Callable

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


func _ready() -> void:
	# Capsule with its bottom at the feet, so the body fits the 1.7 m rig.
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.32
	capsule.height = 1.62
	shape.shape = capsule
	shape.position = Vector3(0, 0.81, 0)
	add_child(shape)
	collision_layer = 1
	collision_mask = 1


## Ground height under the walker: road at 0.1 m, footpath at 0.5 m, with a
## short ramp over the kerb so no physics step-up code is needed.
func _ground_height() -> float:
	if ground_sampler.is_valid():
		return float(ground_sampler.call(position.x, position.z)) + 0.1
	if not use_kerb:
		return flat_ground
	var ax := absf(position.x)
	if ax <= ROAD_HALF:
		return GROUND_Y
	if ax >= ROAD_HALF + KERB_RAMP:
		return FOOTPATH_Y
	return lerpf(GROUND_Y, FOOTPATH_Y, (ax - ROAD_HALF) / KERB_RAMP)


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
	# Touch joystick (phone) — additive with keyboard. Looked up by path so the
	# script also compiles in a bare SceneTree test.
	var game := get_node_or_null("/root/Game")
	var j: Vector2 = game.joystick_dir if game != null else Vector2.ZERO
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
	velocity = Vector3.ZERO
	if _speed > 0.02 and _move_dir.length() > 0.01:
		speed_now = _speed
		velocity.x = _move_dir.x * _speed
		velocity.z = _move_dir.z * _speed
		var target_yaw := atan2(-_move_dir.x, -_move_dir.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, clampf(TURN_RATE * delta, 0.0, 1.0))

	# Horizontal collision: walls, buildings, cars, cows and poles stop her.
	move_and_slide()

	# Keep the walker inside the world bounds.
	position.x = clampf(position.x, bounds.position.x, bounds.end.x)
	position.z = clampf(position.z, bounds.position.y, bounds.end.y)

	# Vertical is manual, so the kerb and footpath are a small ramp instead of a
	# physics step the capsule cannot climb.
	var ground := _ground_height()
	if _grounded:
		position.y = ground
	else:
		_vy -= GRAVITY * delta
		position.y += _vy * delta
		if position.y <= ground:
			position.y = ground
			_vy = 0.0
			_grounded = true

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
				var game := get_node_or_null("/root/Game")
				if game != null:
					game.show_perf = not game.show_perf
			KEY_F:
				fire_weapon()
			KEY_R:
				reload_weapon()
			KEY_Q:
				switch_weapon()


func _look(relative: Vector2) -> void:
	_yaw = fmod(_yaw - relative.x * LOOK_SENS, 360.0)
	_pitch = clampf(_pitch + relative.y * LOOK_SENS * 0.7, -12.0, 68.0)
