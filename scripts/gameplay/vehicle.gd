class_name Vehicle
extends VehicleBody3D
## Drivable car: real suspension, tyre grip, engine torque, 5-speed gearbox,
## speed-sensitive steering, handbrake, opening doors and spinning wheels.
##
## Physics is Godot's VehicleBody3D (raycast suspension + friction per wheel),
## so the body rolls, squats and slides instead of sliding as a box. The engine
## model is a torque curve through a gearbox, not a constant push: each gear
## pulls to the redline, the box shifts up, and top speed comes from drag.
##
## Controls: W/S throttle + brake/reverse, A/D steer, Space brake, Shift
## handbrake, E enter/exit (handled by the world), H horn.

signal entered(vehicle: Vehicle)
signal exited(vehicle: Vehicle)

const GEAR_RATIOS := [3.35, 2.10, 1.48, 1.10, 0.86]
const FINAL_DRIVE := 3.55
const IDLE_RPM := 850.0
const REDLINE_RPM := 6800.0
const UPSHIFT_RPM := 6250.0
const DOWNSHIFT_RPM := 1850.0
const MAX_STEER := 0.62
const REST_LENGTH := 0.16

@export var spec_id := "muscle"
@export var paint := Color(0.70, 0.07, 0.07)

var spec: Dictionary = {}
var model: CarModel
var occupied := false
var gear := 1
var rpm := IDLE_RPM
var speed_kmh := 0.0
var door_open := false

var _throttle := 0.0
var _steer_input := 0.0
var _steering := 0.0
var _brake_input := 0.0
var _handbrake := false
var _door_t := 0.0
var _door_target := 0.0
var _close_timer := 0.0
var _camera: Camera3D
var _headlights: Array[SpotLight3D] = []
var _wheel_radius := 0.34
var _traction_count := 2
var _visual_wheels: Array[Dictionary] = []
var _horn_cooldown := 0.0

## Automation hook: when true, the car reads these values instead of the
## keyboard. Used by tools/verify_vehicles.gd and by scripted chases.
var input_override := false
var override_throttle := 0.0
var override_steer := 0.0


func _ready() -> void:
	spec = (CarModel.SPECS.get(spec_id, CarModel.SPECS["sedan"]) as Dictionary).duplicate()
	_wheel_radius = spec["wheel_radius"]
	mass = spec["mass"]
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, 0.42, 0)
	_build_collision()
	_build_model()
	_build_wheels()
	_build_camera()
	_build_lights()
	add_to_group("vehicles")


func _build_collision() -> void:
	var L: float = spec["length"]
	var W: float = spec["width"]
	var H: float = spec["height"]
	var R: float = spec["wheel_radius"]
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(W * 0.92, H * 0.52, L * 0.94)
	shape.shape = box
	shape.position = Vector3(0, R * 0.52 + H * 0.28, 0)
	add_child(shape)


func _build_model() -> void:
	model = CarModel.build(spec_id, paint)
	add_child(model)


func _build_wheels() -> void:
	var L: float = spec["length"]
	var W: float = spec["width"]
	var WB: float = spec["wheelbase"]
	var T: float = spec["track"]
	var R: float = spec["wheel_radius"]
	var drive: String = spec["drive"]
	var front_drive := drive == "fwd" or drive == "awd"
	var rear_drive := drive == "rwd" or drive == "awd"
	_traction_count = (2 if front_drive else 0) + (2 if rear_drive else 0)

	for i in 4:
		var front := i < 2
		var side := -1.0 if i % 2 == 0 else 1.0
		var z := -WB * 0.5 if front else WB * 0.5

		var wheel := VehicleWheel3D.new()
		wheel.name = "Wheel%s%s" % ["F" if front else "R", "L" if side < 0.0 else "R"]
		wheel.position = Vector3(side * T * 0.5, R + REST_LENGTH, z)
		wheel.wheel_radius = R
		wheel.wheel_rest_length = REST_LENGTH
		wheel.suspension_travel = 0.20
		wheel.suspension_stiffness = 42.0
		wheel.suspension_max_force = 16000.0
		wheel.damping_compression = 0.65
		wheel.damping_relaxation = 0.95
		wheel.wheel_friction_slip = 2.7
		wheel.use_as_steering = front
		wheel.use_as_traction = (front and front_drive) or (not front and rear_drive)
		add_child(wheel)

		# Visual wheel: steer pivot -> spin pivot -> mesh. The mesh sits down by
		# the rest length so the tyre centre lands on the hub height.
		var steer := Node3D.new()
		steer.name = "Visual%s" % wheel.name
		# The chassis settles about 0.6 x rest length under its own weight, so
		# the visual hub sits at that height and the tyre lands on the road.
		steer.position = Vector3(side * T * 0.5, R + REST_LENGTH * 0.6, z)
		add_child(steer)
		var spin := Node3D.new()
		steer.add_child(spin)
		var mesh := CarModel.wheel_mesh(R)
		spin.add_child(mesh)
		_visual_wheels.append({"steer": steer, "spin": spin, "front": front, "radius": R})

	# A little negative camber and a wider rear track read as "planted".
	for w in _visual_wheels:
		if not w["front"]:
			(w["steer"] as Node3D).position.x *= 1.01


func _build_camera() -> void:
	_camera = Camera3D.new()
	_camera.name = "Camera3D"
	_camera.fov = 64.0
	_camera.near = 0.1
	_camera.far = 400.0
	_camera.position = Vector3(0, 2.55, 6.6)
	_camera.rotation_degrees = Vector3(-13.0, 0, 0)
	_camera.current = false
	add_child(_camera)


func _build_lights() -> void:
	var L: float = spec["length"]
	var W: float = spec["width"]
	var H: float = spec["height"]
	for side in [-1.0, 1.0]:
		var lamp := SpotLight3D.new()
		lamp.position = Vector3(side * W * 0.30, H * 0.55, -L * 0.48)
		lamp.rotation_degrees = Vector3(-4.0, 0, 0)
		lamp.light_color = Color(1.0, 0.95, 0.82)
		lamp.light_energy = 2.4
		lamp.spot_range = 34.0
		lamp.spot_angle = 32.0
		lamp.shadow_enabled = false
		lamp.visible = false
		add_child(lamp)
		_headlights.append(lamp)


# --- public API -------------------------------------------------------------

func enter() -> void:
	if occupied:
		return
	occupied = true
	_camera.current = true
	for lamp in _headlights:
		lamp.visible = true
	set_door(true)
	_close_timer = 0.0
	entered.emit(self)


func exit() -> void:
	if not occupied:
		return
	occupied = false
	_camera.current = false
	for lamp in _headlights:
		lamp.visible = false
	set_door(true)
	_close_timer = 1.2
	exited.emit(self)


func is_occupied() -> bool:
	return occupied


func set_door(open: bool) -> void:
	door_open = open
	_door_target = 1.0 if open else 0.0


func toggle_door() -> void:
	set_door(not door_open)


func speed_text() -> String:
	return "%d km/h" % int(round(speed_kmh))


func gear_text() -> String:
	if gear == 0:
		return "R"
	return str(gear)


func rpm_text() -> String:
	return "%d rpm" % int(rpm)


func exit_position() -> Vector3:
	# Left-hand door, one step out, so the player never spawns inside the body.
	var left := -global_transform.basis.x.normalized()
	return global_position + left * 1.9 + Vector3.UP * 0.1


# --- physics ----------------------------------------------------------------

func _physics_process(delta: float) -> void:
	speed_kmh = linear_velocity.length() * 3.6
	if not occupied:
		_throttle = 0.0
		_steer_input = 0.0
		_brake_input = 0.0
		_handbrake = false
		engine_force = 0.0
		brake = 12.0
		steering = move_toward(steering, 0.0, delta * 2.0)
		_update_visuals(delta)
		return

	_read_input()
	_update_gearbox(delta)
	_apply_engine(delta)
	_apply_steering(delta)
	_apply_brakes(delta)
	_update_visuals(delta)


func _read_input() -> void:
	if input_override:
		_throttle = clampf(override_throttle, -1.0, 1.0)
		_steer_input = clampf(override_steer, -1.0, 1.0)
		_handbrake = false
		return
	_throttle = 0.0
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		_throttle += 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		_throttle -= 1.0
	_steer_input = 0.0
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		_steer_input -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		_steer_input += 1.0
	_handbrake = Input.is_physical_key_pressed(KEY_SHIFT)

	# Touch: the same stick that walks. Up is forward (stick Y is negative up).
	# Looked up by path so the script also compiles in a bare SceneTree test.
	var game := get_node_or_null("/root/Game")
	if game != null:
		var j: Vector2 = game.joystick_dir
		if j.length() > 0.12:
			_throttle = clampf(_throttle - j.y, -1.0, 1.0)
			_steer_input = clampf(_steer_input + j.x, -1.0, 1.0)


func _update_gearbox(delta: float) -> void:
	var wheel_rpm := (absf(linear_velocity.length()) / (TAU * _wheel_radius)) * 60.0
	var ratio: float = GEAR_RATIOS[maxi(gear - 1, 0)] * FINAL_DRIVE
	var target_rpm := maxf(IDLE_RPM, wheel_rpm * ratio)
	if _throttle > 0.05:
		target_rpm = maxf(target_rpm, IDLE_RPM + 900.0)
	rpm = move_toward(rpm, clampf(target_rpm, IDLE_RPM, REDLINE_RPM), delta * 4200.0)

	if gear > 0 and rpm > UPSHIFT_RPM and gear < GEAR_RATIOS.size():
		gear += 1
	elif gear > 1 and rpm < DOWNSHIFT_RPM:
		gear -= 1
	# Reverse only from a near stop.
	if _throttle < -0.1 and linear_velocity.length() < 1.2:
		gear = 0
	elif gear == 0 and _throttle > 0.1:
		gear = 1


func _apply_engine(_delta: float) -> void:
	if gear == 0:
		engine_force = -_throttle * 2600.0 if _throttle < 0.0 else 0.0
		return
	var ratio: float = GEAR_RATIOS[gear - 1] * FINAL_DRIVE
	var torque: float = spec["torque"] * _torque_curve(rpm)
	var force := torque * ratio / _wheel_radius * _throttle
	# Drag: force falls away as the car nears its top speed.
	var top: float = spec["top_speed"]
	force *= clampf(1.0 - linear_velocity.length() / top, 0.0, 1.0)
	engine_force = force / maxf(_traction_count, 1)


func _torque_curve(at_rpm: float) -> float:
	var x := (at_rpm - 4200.0) / 4200.0
	return clampf(1.0 - x * x * 0.55, 0.30, 1.0)


func _apply_steering(delta: float) -> void:
	var speed := linear_velocity.length()
	# Less lock at speed: full lock at a crawl, about a third at 120 km/h.
	var lock := lerpf(1.0, 0.34, clampf(speed / 33.0, 0.0, 1.0))
	var target := _steer_input * MAX_STEER * lock
	_steering = move_toward(_steering, target, delta * 3.2)
	steering = _steering


func _apply_brakes(delta: float) -> void:
	var target_brake := 0.0
	if _throttle < -0.05 and linear_velocity.length() > 1.2:
		target_brake = 26.0
	if _handbrake:
		target_brake = 70.0
	_brake_input = move_toward(_brake_input, target_brake, delta * 90.0)
	brake = _brake_input
	# Handbrake locks the rear axle: less rear grip, so the tail steps out.
	for wheel in get_children():
		if wheel is VehicleWheel3D and not wheel.use_as_steering:
			wheel.wheel_friction_slip = 1.1 if _handbrake else 2.7


func _update_visuals(delta: float) -> void:
	var speed := linear_velocity.length()
	var spin := speed * delta / maxf(_wheel_radius, 0.01)
	for w in _visual_wheels:
		var spin_node: Node3D = w["spin"]
		spin_node.rotation.x -= spin
		if w["front"]:
			(w["steer"] as Node3D).rotation.y = _steering

	# Doors ease open and shut on their hinges.
	_door_t = move_toward(_door_t, _door_target, delta * 2.4)
	var eased := _door_t * _door_t * (3.0 - 2.0 * _door_t)
	for door in model.doors:
		var pivot: Node3D = door["pivot"]
		pivot.rotation.y = float(door["open_angle"]) * eased

	if _close_timer > 0.0:
		_close_timer -= delta
		if _close_timer <= 0.0:
			set_door(false)

	# Brake lights: bright under braking, dim at night running.
	if model.brake_material:
		model.brake_material.emission_energy_multiplier = 3.4 if brake > 4.0 else 0.8

	# Camera pulls back and widens with speed.
	if _camera and occupied:
		var t := clampf(speed / 40.0, 0.0, 1.0)
		_camera.position.z = lerpf(6.6, 8.4, t)
		_camera.position.y = lerpf(2.55, 2.9, t)
		_camera.fov = lerpf(64.0, 74.0, t)
