extends Node3D
## The Delhi map: 1.7 x 1.5 km, six districts, the Ridge forest, the Yamuna,
## the Aravalli valley, a highway with a flyover, and the landmarks.
##
## Layout follows docs/CITY_SPEC.md. Everything is generated in code from the
## 75-model Polyfork kit plus primitives, so the map needs no new art files and
## no licence (DD-009, DD-011). Placement is seeded: the city is identical on
## every device and every run.
##
## The old 150 m test lane (scenes/world/test_street.tscn) stays as the vehicle
## gate scene; this is the map the game now boots into.

const SEED := 20261209

const CHARACTER_PATHS: Array[String] = [
	"res://data/characters/ranveer.json",
	"res://data/characters/kritika.json",
]

const SPAWN := Vector3(0.0, 0.1, 168.0)

## Drivable cars at kerbs and in the Connaught Place circle.
const VEHICLE_SLOTS := [
	{"spec": "muscle", "paint": Color(0.70, 0.07, 0.07), "x": 174.0, "z": 0.0, "yaw": 0.0},
	{"spec": "hyper", "paint": Color(0.62, 0.05, 0.06), "x": -174.0, "z": 0.0, "yaw": PI},
	{"spec": "sedan", "paint": Color(0.10, 0.24, 0.52), "x": 0.0, "z": 174.0, "yaw": PI * 0.5},
	{"spec": "suv", "paint": Color(0.08, 0.10, 0.14), "x": 0.0, "z": -174.0, "yaw": -PI * 0.5},
	{"spec": "hatch", "paint": Color(0.92, 0.62, 0.10), "x": 6.5, "z": -300.0, "yaw": 0.0},
	{"spec": "pickup", "paint": Color(0.12, 0.35, 0.22), "x": -6.5, "z": 300.0, "yaw": PI},
	{"spec": "sedan", "paint": Color(0.86, 0.87, 0.88), "x": 6.5, "z": 520.0, "yaw": 0.0},
	{"spec": "muscle", "paint": Color(0.89, 0.39, 0.17), "x": -566.0, "z": -200.0, "yaw": 0.0},
	{"spec": "suv", "paint": Color(0.42, 0.44, 0.47), "x": -566.0, "z": 420.0, "yaw": PI},
	{"spec": "hatch", "paint": Color(0.55, 0.12, 0.16), "x": 500.0, "z": -496.0, "yaw": PI * 0.5},
]

var _rng := RandomNumberGenerator.new()
var _player: DebugPlayer
var _camera: Camera3D
var _rigs: Array[CharacterRig] = []
var _crowd: CityCrowd
var _gangs: Gangs
var _vehicles: Array[Vehicle] = []
var _kit: Node3D
var _stats: Dictionary = {}
var _e_was_pressed := false


func _ready() -> void:
	_rng.seed = SEED
	_build_lighting()
	_stats["terrain"] = Terrain.build(self)
	_build_roads()
	_build_districts()
	_build_landmarks()
	_build_forest()
	_build_cast()
	_build_vehicles()
	_build_crowd()
	_build_gangs()
	_build_camera()
	_build_ui()
	print("City ready | %s | nodes=%d" % [
		Game.version_string(),
		int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
	])
	print("City stats | %s" % str(_stats))


func map_stats() -> Dictionary:
	return _stats


# --- lighting ----------------------------------------------------------------

func _build_lighting() -> void:
	var grade := Palette.district_grade("delhi_city")

	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = grade["sky_top"]
	sky_material.sky_horizon_color = grade["sky_horizon"]
	sky_material.sky_curve = 0.15
	sky_material.ground_bottom_color = Palette.DEEP_SHADOW.darkened(0.45)
	sky_material.ground_horizon_color = grade["sky_horizon"].darkened(0.42)
	sky_material.ground_curve = 0.10
	sky_material.sun_angle_max = 20.0
	sky_material.sun_curve = 0.06

	var sky := Sky.new()
	sky.sky_material = sky_material

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 1.0
	env.ambient_light_energy = grade["ambient"]
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.0
	env.tonemap_white = 6.0

	# A 1.7 km map needs a much longer fog range than the 150 m lane, or the
	# far districts vanish into a beige wall.
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = grade["fog_color"]
	env.fog_light_energy = grade["fog_energy"]
	env.fog_depth_begin = grade["fog_begin"]
	env.fog_depth_end = grade["fog_end"]
	env.fog_depth_curve = 0.9
	env.fog_aerial_perspective = 0.35
	env.fog_sky_affect = 0.30

	env.adjustment_enabled = true
	env.adjustment_saturation = grade["saturation"]
	env.adjustment_contrast = grade["contrast"]
	env.adjustment_brightness = 1.0

	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_bloom = 0.05
	env.glow_strength = 0.9
	env.glow_hdr_threshold = 1.1

	var world_environment := WorldEnvironment.new()
	world_environment.name = "WorldEnvironment"
	world_environment.environment = env
	add_child(world_environment)

	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-32.0, -58.0, 0.0)
	sun.light_color = grade["sun_color"]
	sun.light_energy = grade["sun_energy"]
	sun.shadow_enabled = true
	sun.shadow_bias = 0.03
	sun.shadow_blur = 1.2
	add_child(sun)

	Quality.apply(env, sun, get_viewport())

	var fill := DirectionalLight3D.new()
	fill.name = "Fill"
	fill.rotation_degrees = Vector3(-18.0, 140.0, 0.0)
	fill.light_color = Color(0.55, 0.66, 0.92)
	fill.light_energy = 0.16
	fill.shadow_enabled = false
	add_child(fill)


# --- roads -------------------------------------------------------------------

func _build_roads() -> void:
	_kit = DistrictKit.begin(self)

	# Spine, split around the Connaught Place circle.
	DistrictKit.road(_kit, Vector3(0, 0, -745), Vector3(0, 0, -190), 16.0, {"footpath": 4.0})
	DistrictKit.road(_kit, Vector3(0, 0, 190), Vector3(0, 0, 745), 16.0, {"footpath": 4.0})

	# Connaught Place ring road and the Ring Road loop.
	DistrictKit.ring_road(_kit, Vector3.ZERO, 180.0, 16.0, 24, {"footpath": 3.0})
	DistrictKit.ring_road(_kit, Vector3.ZERO, 340.0, 14.0, 32, {"footpath": 3.0})

	# West highway (NH-8), six lanes.
	DistrictKit.road(_kit, Vector3(-560, 0, -745), Vector3(-560, 0, 745), 18.0, {"footpath": 3.0})

	# District streets.
	DistrictKit.road(_kit, Vector3(320, 0, -500), Vector3(770, 0, -500), 12.0, {"footpath": 3.0})
	DistrictKit.road(_kit, Vector3(320, 0, -60), Vector3(770, 0, -60), 12.0, {"footpath": 3.0})
	DistrictKit.road(_kit, Vector3(320, 0, 500), Vector3(770, 0, 500), 12.0, {"footpath": 3.0})
	DistrictKit.road(_kit, Vector3(-300, 0, -420), Vector3(-560, 0, -420), 12.0, {"footpath": 3.0})
	DistrictKit.road(_kit, Vector3(-300, 0, 420), Vector3(-560, 0, 420), 12.0, {"footpath": 3.0})

	# Four radial connectors from the CP ring to the Ring Road.
	for a in [0.0, PI * 0.5, PI, PI * 1.5]:
		var p0 := Vector3(sin(a) * 188.0, 0.0, cos(a) * 188.0)
		var p1 := Vector3(sin(a) * 332.0, 0.0, cos(a) * 332.0)
		DistrictKit.road(_kit, p0, p1, 14.0, {"footpath": 3.0})

	# Street lamps along the spine and the highway.
	DistrictKit.lamp_row(_kit, _rng, Vector3(0, 0, -740), Vector3(0, 0, -200), 1.0, 34.0)
	DistrictKit.lamp_row(_kit, _rng, Vector3(0, 0, 200), Vector3(0, 0, 740), -1.0, 34.0)
	DistrictKit.lamp_row(_kit, _rng, Vector3(-560, 0, -740), Vector3(-560, 0, 740), 1.0, 40.0)

	_stats["roads"] = 10


# --- districts ---------------------------------------------------------------

func _build_districts() -> void:
	var batch := ModelBatch.new()
	batch.label = "Bld"
	batch.cast_shadows = true
	var props := ModelBatch.new()
	props.label = "Prop"
	props.cast_shadows = false

	# Connaught Place: white colonnade and an inner ring of buildings, with four
	# radial gaps where the connectors pass through.
	Landmarks.connaught_colonnade(self, Vector3.ZERO, 196.0, 36)
	_stats["cp_buildings"] = DistrictKit.building_ring(_kit, batch, _rng, Vector3.ZERO, 214.0, 26, [0.0, PI * 0.5, PI, PI * 1.5])

	# Chandni Chowk: dense bazaar on both sides of the street.
	_stats["chandni"] = DistrictKit.building_row(_kit, batch, _rng, Vector3(320, 0, -500), Vector3(770, 0, -500), 1.0, {"offset": 9.0, "max": 22})
	_stats["chandni"] += DistrictKit.building_row(_kit, batch, _rng, Vector3(320, 0, -500), Vector3(770, 0, -500), -1.0, {"offset": 9.0, "max": 22})

	# ITO: government offices.
	_stats["ito"] = DistrictKit.building_row(_kit, batch, _rng, Vector3(320, 0, -60), Vector3(770, 0, -60), 1.0, {"offset": 9.0, "max": 20})
	_stats["ito"] += DistrictKit.building_row(_kit, batch, _rng, Vector3(320, 0, -60), Vector3(770, 0, -60), -1.0, {"offset": 9.0, "max": 20})

	# Okhla: industrial sheds.
	_stats["okhla"] = DistrictKit.building_row(_kit, batch, _rng, Vector3(320, 0, 500), Vector3(770, 0, 500), 1.0, {"offset": 9.0, "max": 20})
	_stats["okhla"] += DistrictKit.building_row(_kit, batch, _rng, Vector3(320, 0, 500), Vector3(770, 0, 500), -1.0, {"offset": 9.0, "max": 20})

	# Karol Bagh, north half of the highway.
	_stats["karol_bagh"] = DistrictKit.building_row(_kit, batch, _rng, Vector3(-560, 0, -740), Vector3(-560, 0, -120), 1.0, {"offset": 13.0, "max": 18})
	_stats["karol_bagh"] += DistrictKit.building_row(_kit, batch, _rng, Vector3(-560, 0, -740), Vector3(-560, 0, -120), -1.0, {"offset": 13.0, "max": 18})

	# Dhaula Kuan, south half of the highway.
	_stats["dhaula_kuan"] = DistrictKit.building_row(_kit, batch, _rng, Vector3(-560, 0, 120), Vector3(-560, 0, 740), 1.0, {"offset": 13.0, "max": 14})
	_stats["dhaula_kuan"] += DistrictKit.building_row(_kit, batch, _rng, Vector3(-560, 0, 120), Vector3(-560, 0, 740), -1.0, {"offset": 13.0, "max": 14})

	# Footpath props on the main streets.
	_stats["props"] = 0
	_stats["props"] += DistrictKit.prop_row(_kit, props, _rng, Vector3(0, 0, -740), Vector3(0, 0, -200), 1.0, 12.0, 10.0)
	_stats["props"] += DistrictKit.prop_row(_kit, props, _rng, Vector3(0, 0, -740), Vector3(0, 0, -200), -1.0, 12.0, 10.0)
	_stats["props"] += DistrictKit.prop_row(_kit, props, _rng, Vector3(0, 0, 200), Vector3(0, 0, 740), 1.0, 12.0, 10.0)
	_stats["props"] += DistrictKit.prop_row(_kit, props, _rng, Vector3(320, 0, -500), Vector3(770, 0, -500), 1.0, 10.0, 8.0)
	_stats["props"] += DistrictKit.prop_row(_kit, props, _rng, Vector3(320, 0, -60), Vector3(770, 0, -60), -1.0, 10.0, 8.0)
	_stats["props"] += DistrictKit.prop_row(_kit, props, _rng, Vector3(320, 0, 500), Vector3(770, 0, 500), 1.0, 10.0, 8.0)
	_stats["props"] += DistrictKit.prop_row(_kit, props, _rng, Vector3(-560, 0, -740), Vector3(-560, 0, 740), -1.0, 14.0, 12.0)

	_stats["building_draws"] = batch.flush(_kit)
	_stats["prop_draws"] = props.flush(_kit)


# --- landmarks ---------------------------------------------------------------

func _build_landmarks() -> void:
	Landmarks.india_gate(self, Vector3(0, 0, 420))
	Landmarks.parliament(self, Vector3(-170, 0, 330))
	Landmarks.red_fort(self, Vector3(600, 0, -700))
	Landmarks.humayuns_tomb(self, Vector3(620, 0, 40))
	Landmarks.police_station(self, Vector3(250, 0, -40), PI * 0.5)
	Landmarks.police_station(self, Vector3(-250, 0, 40), -PI * 0.5)
	Landmarks.military_base(self, Vector3(-450, 0, 600))
	Landmarks.office_block(self, Vector3(520, 0, -160))
	Landmarks.flyover(self, Vector3(-560, 0, -40), Vector3(-560, 0, 240), 9.0)
	Landmarks.bridge(self, 250.0)
	Landmarks.bridge(self, 620.0)
	Landmarks.highway_sign(self, Vector3(-540, 0, -300), "NH-8  DHAULA KUAN")
	Landmarks.highway_sign(self, Vector3(-540, 0, 300), "RING ROAD  ITO")
	_stats["landmarks"] = 13


# --- forest, park and valley -------------------------------------------------

func _build_forest() -> void:
	var trees := ModelBatch.new()
	trees.label = "Tree"
	trees.cast_shadows = true

	# Keep the vista, the spine road and the India Gate approach clear.
	var avoid := [
		Terrain.VISTA,
		Rect2(-24, 250, 48, 500),
		Rect2(-320, 380, 640, 40),
	]
	_stats["forest_trees"] = DistrictKit.scatter(_kit, trees, _rng, Rect2(-300, 260, 600, 480), 240, DistrictKit.TREES, {"avoid": avoid, "scale_min": 0.9, "scale_max": 1.7})
	_stats["park_trees"] = DistrictKit.scatter(_kit, trees, _rng, Rect2(-130, -130, 260, 260), 26, DistrictKit.TREES, {"scale_min": 0.8, "scale_max": 1.2})
	_stats["street_trees"] = DistrictKit.scatter(_kit, trees, _rng, Rect2(330, -540, 420, 80), 18, DistrictKit.TREES, {"scale_min": 0.8, "scale_max": 1.1})
	_stats["street_trees"] += DistrictKit.scatter(_kit, trees, _rng, Rect2(330, -100, 420, 80), 16, DistrictKit.TREES, {"scale_min": 0.8, "scale_max": 1.1})
	_stats["street_trees"] += DistrictKit.scatter(_kit, trees, _rng, Rect2(330, 460, 420, 80), 12, DistrictKit.TREES, {"scale_min": 0.8, "scale_max": 1.1})
	_stats["tree_draws"] = trees.flush(_kit)

	_build_boulders()
	_stats["dashes"] = DistrictKit.end()


func _build_boulders() -> void:
	var root := Node3D.new()
	root.name = "ValleyRocks"
	add_child(root)
	for i in 24:
		var x := _rng.randf_range(-830.0, -650.0)
		var z := _rng.randf_range(400.0, 730.0)
		var s := _rng.randf_range(1.2, 3.4)
		var rock := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = s
		mesh.height = s * 1.4
		mesh.radial_segments = 8
		mesh.rings = 4
		rock.mesh = mesh
		rock.material_override = Palette.flat(Palette.KACHRA_BROWN.darkened(0.15))
		rock.position = Vector3(x, Terrain.height_at(x, z) + s * 0.3, z)
		rock.scale = Vector3(1.0, 0.6, 1.0)
		root.add_child(rock)
	_stats["boulders"] = 24


# --- cast, camera, UI --------------------------------------------------------

func _build_cast() -> void:
	_player = DebugPlayer.new()
	_player.name = "DebugPlayer"
	_player.position = SPAWN
	# The debug walker used to clamp itself to the 150 m lane. The city needs the
	# whole map, and the ground is the terrain height function, not a flat kerb.
	_player.bounds = Rect2(-840.0, -740.0, 1680.0, 1480.0)
	_player.use_kerb = false
	_player.flat_ground = 0.1
	_player.ground_sampler = func(x: float, z: float) -> float:
		return Terrain.height_at(x, z)
	_player.add_to_group("player")
	add_child(_player)

	for path in CHARACTER_PATHS:
		var def := CharacterDef.from_file(path)
		if def == null:
			continue
		var rig := CharacterRig.new()
		rig.name = "Rig_%s" % def.id
		rig.build(def)
		_player.add_child(rig)
		_rigs.append(rig)

	if _rigs.is_empty():
		push_error("City: no character rigs loaded — check data/characters/*.json")

	var weapons := WeaponSystem.new()
	weapons.name = "WeaponSystem"
	_player.add_child(weapons)
	weapons.setup(_player)
	_player.equip_weapons(weapons)


func _build_camera() -> void:
	_camera = Camera3D.new()
	_camera.name = "Camera3D"
	_camera.fov = 62.0
	_camera.near = 0.1
	# The map is 1.7 km wide; the lane's 220-300 m far plane would cut the
	# skyline in half.
	_camera.far = 900.0
	_camera.current = true
	add_child(_camera)
	if _player:
		_player.attach(_rigs, _camera)


func _build_ui() -> void:
	var hud := PerfHUD.new()
	hud.name = "PerfHUD"
	add_child(hud)

	var game_hud := preload("res://scripts/ui/game_hud.gd").new()
	game_hud.name = "GameHUD"
	add_child(game_hud)

	_mission(Vector3(0, 0, 420), "Reach India Gate — the city's compass. +₹1500", 1500)
	_mission(Vector3(250, 0, -40), "Case the thana. +₹2000", 2000)
	_mission(Vector3(-450, 0, 545), "The cantonment is off limits. +₹2500", 2500)
	_mission(Vector3(600, 0, -690), "Reach the Red Fort gate. +₹3000", 3000)

	# Safehouse in the Connaught Place park: clears heat and autosaves.
	var safe := Area3D.new()
	safe.name = "Safehouse"
	var scol := CollisionShape3D.new()
	var sshape := BoxShape3D.new()
	sshape.size = Vector3(4.0, 3.0, 4.0)
	scol.shape = sshape
	scol.position = Vector3(0, 2.0, 0)
	safe.add_child(scol)
	safe.position = Vector3(0, 0, 110)
	safe.body_entered.connect(func(b: Node) -> void:
		if b.is_in_group("player"):
			Game.heat = 0.0
			Game.wanted_level = 0
			SaveSystem.autosave()
	)
	var smesh := MeshInstance3D.new()
	var sbox := BoxMesh.new()
	sbox.size = Vector3(4.0, 3.0, 4.0)
	smesh.mesh = sbox
	smesh.position = Vector3(0, 1.5, 0)
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.2, 0.7, 0.3, 0.5)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smesh.material_override = smat
	safe.add_child(smesh)
	add_child(safe)

	if _player == null:
		return
	var switcher := CharacterSwitcher.new()
	switcher.name = "CharacterSwitcher"
	add_child(switcher)
	switcher.bind(_player)


func _mission(pos: Vector3, text: String, reward: int) -> void:
	var trigger := preload("res://scripts/gameplay/mission_trigger.gd").new()
	trigger.name = "Mission_%d" % int(_stats.get("missions", 0))
	trigger.objective_text = text
	trigger.reward = reward
	trigger.position = pos + Vector3(0, 1.0, 0)
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 6.0
	shape.shape = sphere
	trigger.add_child(shape)
	add_child(trigger)
	_stats["missions"] = int(_stats.get("missions", 0)) + 1


# --- vehicles and crowd ------------------------------------------------------

func _build_vehicles() -> void:
	var root := Node3D.new()
	root.name = "Vehicles"
	add_child(root)
	for slot in VEHICLE_SLOTS:
		var car := Vehicle.new()
		car.name = "Vehicle_%s_%d" % [slot["spec"], _vehicles.size()]
		car.spec_id = slot["spec"]
		car.paint = slot["paint"]
		car.position = Vector3(slot["x"], 0.05, slot["z"])
		car.rotation.y = slot["yaw"]
		root.add_child(car)
		_vehicles.append(car)
	_stats["vehicles"] = _vehicles.size()


func _build_crowd() -> void:
	_crowd = CityCrowd.new()
	add_child(_crowd)
	var stats := _crowd.build(SEED + 7)
	_stats["peds"] = stats["peds"]
	_stats["traffic"] = stats["traffic"]
	if not _vehicles.is_empty():
		_crowd.set_player_car(_vehicles[0])


func _build_gangs() -> void:
	_gangs = Gangs.new()
	add_child(_gangs)
	var stats := _gangs.build(SEED + 13)
	_stats["gangs"] = stats["gangs"]
	_stats["gang_members"] = stats["gang_members"]
	_stats["gang_cars"] = stats["gang_cars"]


# --- vehicle interaction (same API as the test street, used by the HUD) ------

func _process(_delta: float) -> void:
	var e_pressed := Input.is_physical_key_pressed(KEY_E)
	if e_pressed and not _e_was_pressed:
		_try_enter_exit_car()
	_e_was_pressed = e_pressed


func interact() -> void:
	_try_enter_exit_car()


func can_interact() -> bool:
	if in_car():
		return true
	return _nearest_vehicle() != null


func in_car() -> bool:
	return _occupied_vehicle() != null


func current_vehicle() -> Vehicle:
	return _occupied_vehicle()


func vehicle_speed_text() -> String:
	var car := _occupied_vehicle()
	return car.speed_text() if car != null else ""


func vehicle_gear_text() -> String:
	var car := _occupied_vehicle()
	return car.gear_text() if car != null else ""


func _occupied_vehicle() -> Vehicle:
	for node in get_tree().get_nodes_in_group("vehicles"):
		var car := node as Vehicle
		if car != null and car.is_occupied():
			return car
	return null


func _nearest_vehicle(max_dist := 4.5) -> Vehicle:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return null
	var best: Vehicle = null
	var best_d := max_dist
	for node in get_tree().get_nodes_in_group("vehicles"):
		var car := node as Vehicle
		if car == null:
			continue
		var d := player.global_position.distance_to(car.global_position)
		if d < best_d:
			best_d = d
			best = car
	return best


func _try_enter_exit_car() -> void:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return
	var current := _occupied_vehicle()
	if current != null:
		current.exit()
		player.visible = true
		player.set_physics_process(true)
		player.set_process(true)
		player.global_position = current.exit_position()
		var cam := player.find_child("Camera3D", true, false)
		if cam:
			cam.current = true
		return
	var car := _nearest_vehicle()
	if car == null:
		return
	car.enter()
	player.visible = false
	player.set_physics_process(false)
	player.set_process(false)
	Game.heat = clampf(Game.heat + 30.0, 0.0, 100.0)
