extends SceneTree
## Headless gate for the vehicle and crowd systems. Checks that a car settles on
## its suspension, drives, shifts, opens its doors, spins its wheels, and that
## traffic and pedestrians actually move.

const VEHICLE_SLOT_COUNT := 6

var _failures: Array[String] = []


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	if ok:
		print("PASS  %s" % label)
	else:
		_failures.append(label)
		print("FAIL  %s" % label)


func _run() -> void:
	# Never hang the CI job if a check errors out mid-run.
	create_timer(45.0).timeout.connect(func():
		print("FAIL  watchdog timeout")
		quit(1))
	var world := Node3D.new()
	root.add_child(world)

	# Flat ground for the car to settle on.
	var floor_body := StaticBody3D.new()
	var floor_shape := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(400, 0.4, 400)
	floor_shape.shape = floor_box
	floor_body.add_child(floor_shape)
	floor_body.position = Vector3(0, -0.2, 0)
	world.add_child(floor_body)

	# --- one car on flat ground -------------------------------------------
	var car := Vehicle.new()
	car.spec_id = "muscle"
	world.add_child(car)
	car.position = Vector3(0, 0.6, 0)

	for i in 180:
		await physics_frame
	_check(car.global_position.y < 0.35 and car.global_position.y > -0.35, "car settles on its wheels (y=%.3f)" % car.global_position.y)
	var wheels := 0
	var contact := 0
	for child in car.get_children():
		if child is VehicleWheel3D:
			wheels += 1
			if child.is_in_contact():
				contact += 1
	_check(wheels == 4, "four physics wheels")
	_check(contact >= 3, "at least three wheels touch the ground (%d)" % contact)
	var hub_y: float = (car._visual_wheels[0]["steer"] as Node3D).global_position.y
	var radius: float = car.spec["wheel_radius"]
	_check(absf(hub_y - radius) < 0.07, "visual wheel hub sits at tyre radius (hub %.2f, radius %.2f)" % [hub_y, radius])

	# --- doors -------------------------------------------------------------
	car.set_door(true)
	for i in 60:
		await physics_frame
	var door_angle := 0.0
	for door in car.model.doors:
		door_angle = maxf(door_angle, absf((door["pivot"] as Node3D).rotation.y))
	_check(door_angle > 0.8, "doors open on their hinges (%.2f rad)" % door_angle)
	car.set_door(false)
	for i in 60:
		await physics_frame
	door_angle = 0.0
	for door in car.model.doors:
		door_angle = maxf(door_angle, absf((door["pivot"] as Node3D).rotation.y))
	_check(door_angle < 0.05, "doors close again (%.2f rad)" % door_angle)

	# --- drive -------------------------------------------------------------
	car.enter()
	# The vehicle reads physical keys, so drive it through the override hook.
	car.input_override = true
	car.override_throttle = 1.0
	var start := car.global_position
	for i in 240:
		await physics_frame
	var travelled := car.global_position.distance_to(start)
	_check(travelled > 8.0, "car drives forward (%.1f m)" % travelled)
	_check(car.speed_kmh > 20.0, "car reaches speed (%.0f km/h)" % car.speed_kmh)
	_check(car.gear >= 2, "gearbox shifts up (gear %d)" % car.gear)
	var spin := 0.0
	for w in car._visual_wheels:
		spin = maxf(spin, absf((w["spin"] as Node3D).rotation.x))
	_check(spin > 0.5, "wheels spin (%.1f rad)" % spin)
	car.override_throttle = 0.0

	# --- traffic and pedestrians ------------------------------------------
	var crowd := Crowd.new()
	world.add_child(crowd)
	var stats := crowd.build(1234, 75.0, 6.0, 2.6)
	_check(stats["peds"] > 0 and stats["traffic"] > 0, "crowd spawns (%d peds, %d cars)" % [stats["peds"], stats["traffic"]])
	var ped_start := crowd.peds[0].global_position
	var traffic_start := crowd.traffic[0].global_position
	for i in 180:
		await process_frame
		await physics_frame
	_check(crowd.peds[0].global_position.distance_to(ped_start) > 0.3, "pedestrians walk")
	_check(crowd.traffic[0].global_position.distance_to(traffic_start) > 1.0, "traffic drives")

	# --- street integration: nearest car, enter, drive, exit ---------------
	# Drop the standalone test car so only the street's cars are in the group.
	car.queue_free()
	await process_frame
	var street: Node3D = (load("res://scenes/world/test_street.tscn") as PackedScene).instantiate()
	root.add_child(street)
	current_scene = street
	await process_frame
	var player := get_first_node_in_group("player") as Node3D
	var cars := get_nodes_in_group("vehicles")
	_check(cars.size() == VEHICLE_SLOT_COUNT, "street has %d drivable cars (found %d)" % [VEHICLE_SLOT_COUNT, cars.size()])
	var target := cars[0] as Vehicle
	player.global_position = target.global_position + target.global_transform.basis.x * 1.6 + Vector3.UP * 0.1
	await physics_frame
	var gap := player.global_position.distance_to(target.global_position)
	print("  nearest car gap = %.2f m" % gap)
	street.call("interact")
	await process_frame
	_check(bool(street.call("in_car")), "E enters the nearest car")
	_check(not player.visible, "player hidden while driving")
	target.input_override = true
	target.override_throttle = 1.0
	for i in 120:
		await physics_frame
	_check(target.speed_kmh > 15.0, "car drives from the street scene (%.0f km/h)" % target.speed_kmh)
	target.override_throttle = 0.0
	street.call("interact")
	await process_frame
	_check(not bool(street.call("in_car")), "E leaves the car again")
	_check(player.visible, "player is visible after exiting")

	# --- walking collision -------------------------------------------------
	var walker := DebugPlayer.new()
	world.add_child(walker)
	walker.global_position = Vector3(0, 0.1, 100.0)
	var wall := StaticBody3D.new()
	var wall_shape := CollisionShape3D.new()
	var wall_box := BoxShape3D.new()
	wall_box.size = Vector3(0.4, 3.0, 6.0)
	wall_shape.shape = wall_box
	wall.add_child(wall_shape)
	wall.position = Vector3(2.0, 1.5, 100.0)
	world.add_child(wall)
	var game_node := root.get_node_or_null("Game")
	if game_node != null:
		game_node.joystick_dir = Vector2(1, 0)
	for i in 120:
		await physics_frame
	if game_node != null:
		game_node.joystick_dir = Vector2.ZERO
	_check(walker.global_position.x < 1.9, "walker stops at a wall (x=%.2f)" % walker.global_position.x)

	print("")
	if _failures.is_empty():
		print("ALL VEHICLE CHECKS PASSED")
		quit(0)
	else:
		print("FAILURES: %s" % str(_failures))
		quit(1)
