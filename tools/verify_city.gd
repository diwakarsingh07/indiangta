extends SceneTree
## Headless gate for the full city map (scenes/world/city.tscn).
##
## Checks the terrain shape, every district, every landmark, the crowd, the
## traffic, the gangs, the player spawn and a car driving on the map. It cannot
## check how any of it looks: this workspace has no GPU.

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
	create_timer(150.0).timeout.connect(func() -> void:
		print("FAIL  watchdog timeout")
		quit(1)
	)

	# --- terrain ---------------------------------------------------------
	_check(absf(Terrain.height_at(0, 0)) < 0.01, "Connaught Place ground is flat")
	_check(Terrain.height_at(820, 0) < -3.0, "Yamuna channel is below the bank (%.1f m)" % Terrain.height_at(820, 0))
	_check(Terrain.height_at(200, 600) > 1.0, "Ridge forest has hills (%.1f m)" % Terrain.height_at(200, 600))
	_check(Terrain.height_at(-760, 600) < -1.0, "Aravalli valley dips (%.1f m)" % Terrain.height_at(-760, 600))
	_check(absf(Terrain.height_at(-170, 330)) < 0.01, "vista is flat under Parliament")
	_check(absf(Terrain.height_at(0, 500)) < 0.01, "spine road stays flat through the Ridge")
	_check(Terrain.district_at(0, 0) == "Connaught Place", "district_at Connaught Place")
	_check(Terrain.district_at(600, -600) == "Chandni Chowk", "district_at Chandni Chowk")
	_check(Terrain.district_at(-600, -400) == "Karol Bagh", "district_at Karol Bagh")
	_check(Terrain.district_at(600, 600) == "Okhla", "district_at Okhla")
	_check(Terrain.district_at(-600, 600) == "Dhaula Kuan", "district_at Dhaula Kuan")
	_check(Terrain.district_at(0, 600) == "Central Ridge", "district_at Central Ridge")

	# --- scene -----------------------------------------------------------
	var city: Node3D = (load("res://scenes/world/city.tscn") as PackedScene).instantiate()
	root.add_child(city)
	current_scene = city
	await process_frame
	await process_frame

	var stats: Dictionary = city.call("map_stats")
	print("  stats: %s" % str(stats))

	_check(int(stats.get("roads", 0)) >= 10, "road network built")
	_check(int(stats.get("cp_buildings", 0)) >= 20, "Connaught Place ring (%d buildings)" % int(stats.get("cp_buildings", 0)))
	_check(int(stats.get("chandni", 0)) >= 20, "Chandni Chowk bazaar (%d buildings)" % int(stats.get("chandni", 0)))
	_check(int(stats.get("ito", 0)) >= 16, "ITO offices (%d buildings)" % int(stats.get("ito", 0)))
	_check(int(stats.get("okhla", 0)) >= 16, "Okhla sheds (%d buildings)" % int(stats.get("okhla", 0)))
	_check(int(stats.get("karol_bagh", 0)) >= 14, "Karol Bagh (%d buildings)" % int(stats.get("karol_bagh", 0)))
	_check(int(stats.get("dhaula_kuan", 0)) >= 10, "Dhaula Kuan (%d buildings)" % int(stats.get("dhaula_kuan", 0)))
	_check(int(stats.get("props", 0)) >= 60, "street props (%d)" % int(stats.get("props", 0)))
	_check(int(stats.get("forest_trees", 0)) >= 150, "Ridge forest (%d trees)" % int(stats.get("forest_trees", 0)))
	_check(int(stats.get("peds", 0)) >= 50, "crowd (%d peds)" % int(stats.get("peds", 0)))
	_check(int(stats.get("traffic", 0)) >= 10, "traffic (%d cars)" % int(stats.get("traffic", 0)))
	_check(int(stats.get("vehicles", 0)) >= 8, "drivable cars (%d)" % int(stats.get("vehicles", 0)))
	_check(int(stats.get("gangs", 0)) == 3, "three gangs")
	_check(int(stats.get("gang_members", 0)) >= 18, "gang members (%d)" % int(stats.get("gang_members", 0)))
	_check(int(stats.get("gang_cars", 0)) == 3, "gang cars")

	# --- landmarks -------------------------------------------------------
	for landmark_name in ["IndiaGate", "Parliament", "RedFort", "HumayunsTomb", "PoliceStation", "MilitaryBase", "OfficeBlock", "Flyover", "Bridge", "CPColonnade"]:
		_check(city.find_child(landmark_name, true, false) != null, "landmark %s exists" % landmark_name)
	_check(city.find_child("ThanaSign", true, false) != null, "police station has a THANA sign")
	_check(city.find_children("PoliceStation*", "", true, false).size() >= 2, "two police stations")

	# --- player ----------------------------------------------------------
	var player := get_first_node_in_group("player") as Node3D
	_check(player != null, "player spawned")
	if player != null:
		var ground := Terrain.height_at(player.global_position.x, player.global_position.z) + 0.1
		_check(absf(player.global_position.y - ground) < 0.25, "player stands on the terrain (y=%.2f, ground=%.2f)" % [player.global_position.y, ground])
		var start := player.global_position
		var game := root.get_node_or_null("Game")
		if game != null:
			game.set("joystick_dir", Vector2(0, -1))
		for i in 90:
			await physics_frame
		if game != null:
			game.set("joystick_dir", Vector2.ZERO)
		_check(player.global_position.distance_to(start) > 1.0, "player walks on the city map (%.1f m)" % player.global_position.distance_to(start))

	# --- drive -----------------------------------------------------------
	var cars := get_nodes_in_group("vehicles")
	_check(cars.size() >= 10, "vehicles in the group (%d)" % cars.size())
	if cars.size() > 0:
		var car := cars[0] as Vehicle
		car.enter()
		car.input_override = true
		car.override_throttle = 1.0
		for i in 180:
			await physics_frame
		_check(car.speed_kmh > 15.0, "a car drives on the city map (%.0f km/h)" % car.speed_kmh)
		car.override_throttle = 0.0
		car.exit()

	# --- crowd and traffic ----------------------------------------------
	var crowd := city.find_child("CityCrowd", true, false) as CityCrowd
	_check(crowd != null, "crowd manager exists")
	if crowd != null and crowd.peds.size() > 0:
		var ped_start := crowd.peds[0].global_position
		for i in 60:
			await process_frame
			await physics_frame
		_check(crowd.peds[0].global_position.distance_to(ped_start) > 0.2, "pedestrians walk")
		var visible := 0
		for ped in crowd.peds:
			if ped.visible:
				visible += 1
		_check(visible <= CityCrowd.MAX_VISIBLE, "visible peds are capped (%d)" % visible)
	if crowd != null and crowd.traffic.size() > 0:
		var traffic_start := crowd.traffic[0].global_position
		for i in 60:
			await physics_frame
		_check(crowd.traffic[0].global_position.distance_to(traffic_start) > 1.0, "traffic drives its route")

	print("")
	if _failures.is_empty():
		print("ALL CITY CHECKS PASSED")
		quit(0)
	else:
		print("FAILURES: %s" % str(_failures))
		quit(1)
