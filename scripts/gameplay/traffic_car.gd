class_name TrafficCar
extends Node3D
## AI traffic on the lane. Drives a straight lane at a set speed, brakes for the
## player's car ahead, spins its wheels and lights its brake lamps.
##
## Kinematic on purpose: 8-12 AI cars with full rigid-body physics fight each
## other at junctions and cost physics time for no gameplay gain. The player's
## car is the only full-physics vehicle. An AnimatableBody3D child still gives
## the player something solid to hit.

var model: CarModel
var lane_x := 3.0
var direction := 1.0
var speed := 9.0
var cruise_speed := 9.0
var lane_half := 75.0

var _wheel_spin := 0.0
var _visual_wheels: Array[Dictionary] = []
var _brake_on := false
var _radius := 0.34
var _body: AnimatableBody3D

## Route mode: follow a list of points instead of a straight lane. Used by the
## city map for the Ring Road, the highway and the district streets.
var _path := PackedVector3Array()
var _path_index := 0


func setup(spec_id: String, colour: Color, x: float, dir: float, start_z: float, half: float) -> void:
	lane_x = x
	direction = dir
	lane_half = half
	position = Vector3(x, 0.0, start_z)
	# The car model's front is -Z, so a car moving toward +Z faces PI.
	rotation.y = PI if dir > 0.0 else 0.0
	model = CarModel.build(spec_id, colour)
	add_child(model)
	_radius = float(model.spec["wheel_radius"])
	_build_wheels()
	_build_collision()


## Route mode setup: the car starts on the first point and drives the list.
func setup_path(spec_id: String, colour: Color, points: PackedVector3Array, cruise := 11.0) -> void:
	_path = points
	_path_index = 1 if points.size() > 1 else 0
	cruise_speed = cruise
	speed = cruise
	if points.size() > 0:
		position = points[0]
	model = CarModel.build(spec_id, colour)
	add_child(model)
	_radius = float(model.spec["wheel_radius"])
	_build_wheels()
	_build_collision()
	if points.size() > 1:
		var dir := (points[1] - points[0]).normalized()
		rotation.y = atan2(-dir.x, -dir.z)


func _build_wheels() -> void:
	var spec := model.spec
	var WB: float = spec["wheelbase"]
	var T: float = spec["track"]
	for i in 4:
		var front := i < 2
		var side := -1.0 if i % 2 == 0 else 1.0
		var steer := Node3D.new()
		steer.position = Vector3(side * T * 0.5, _radius, -WB * 0.5 if front else WB * 0.5)
		add_child(steer)
		var spin := Node3D.new()
		steer.add_child(spin)
		spin.add_child(CarModel.wheel_mesh(_radius))
		_visual_wheels.append({"spin": spin, "front": front})


func _build_collision() -> void:
	var spec := model.spec
	_body = AnimatableBody3D.new()
	_body.name = "TrafficBody"
	_body.sync_to_physics = true
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(float(spec["width"]) * 0.92, float(spec["height"]) * 0.52, float(spec["length"]) * 0.94)
	shape.shape = box
	shape.position = Vector3(0, float(spec["wheel_radius"]) * 0.52 + float(spec["height"]) * 0.28, 0)
	_body.add_child(shape)
	add_child(_body)


## One traffic tick. `player_pos` is the player's car (or on-foot) position.
func tick(delta: float, player_pos: Vector3) -> void:
	if _path.size() >= 2:
		_tick_path(delta, player_pos)
		return
	var gap := _gap_to(player_pos)
	var target := cruise_speed
	if gap < 14.0:
		target = lerpf(0.0, cruise_speed, clampf((gap - 4.0) / 10.0, 0.0, 1.0))
	speed = move_toward(speed, target, delta * (7.0 if target < speed else 3.0))
	_brake_on = speed < cruise_speed - 0.4

	position.z += direction * speed * delta
	if direction > 0.0 and position.z > lane_half:
		position.z = -lane_half
	elif direction < 0.0 and position.z < -lane_half:
		position.z = lane_half

	_wheel_spin -= speed * delta / maxf(_radius, 0.01)
	for w in _visual_wheels:
		(w["spin"] as Node3D).rotation.x = _wheel_spin
	if model.brake_material:
		model.brake_material.emission_energy_multiplier = 3.2 if _brake_on else 0.8


## Route mode: steer toward the next point, brake for the player ahead.
func _tick_path(delta: float, player_pos: Vector3) -> void:
	var target := _path[_path_index]
	var to := target - position
	to.y = 0.0
	if to.length() < 2.5:
		_path_index = (_path_index + 1) % _path.size()
		target = _path[_path_index]
		to = target - position
		to.y = 0.0
	if to.length() < 0.01:
		return
	var dir := to.normalized()

	# Brake for the player when he is in front of us in this lane.
	var gap := 999.0
	var to_player := player_pos - position
	to_player.y = 0.0
	var ahead := to_player.dot(dir)
	var lateral := absf(to_player.dot(Vector3(dir.z, 0.0, -dir.x)))
	if ahead > 0.0 and ahead < 14.0 and lateral < 2.4:
		gap = ahead

	var target_speed := cruise_speed
	if gap < 12.0:
		target_speed = lerpf(0.0, cruise_speed, clampf((gap - 3.0) / 9.0, 0.0, 1.0))
	speed = move_toward(speed, target_speed, delta * (7.0 if target_speed < speed else 3.0))
	_brake_on = speed < cruise_speed - 0.4

	position += dir * speed * delta
	rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), clampf(6.0 * delta, 0.0, 1.0))

	_wheel_spin -= speed * delta / maxf(_radius, 0.01)
	for w in _visual_wheels:
		(w["spin"] as Node3D).rotation.x = _wheel_spin
	if model.brake_material:
		model.brake_material.emission_energy_multiplier = 3.2 if _brake_on else 0.8


## Distance to a point ahead in this lane, or a large number when it is behind
## or in another lane.
func _gap_to(point: Vector3) -> float:
	if absf(point.x - position.x) > 2.4:
		return 999.0
	var ahead := (point.z - position.z) * direction
	if ahead < -2.0:
		return 999.0
	return ahead
