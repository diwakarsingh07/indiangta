extends Node3D
## M0 gate scene: one 150 m placeholder lane (DESIGN_DECISIONS.md DD-005).
## Primitive boxes on purpose — the Blender Chandni Chowk kit replaces this at
## M1. Seeded, so the lane looks identical on every device and every run.

const LANE_HALF := 75.0
const ROAD_HALF_WIDTH := 6.0
const FOOTPATH := 2.6
const SEED := 20260104

const CHARACTER_PATHS: Array[String] = [
	"res://data/characters/ranveer.json",
	"res://data/characters/kritika.json",
]

var _rng := RandomNumberGenerator.new()
var _player: DebugPlayer
var _camera: Camera3D
var _rigs: Array[CharacterRig] = []
var _street_stats: Dictionary = {}
var _crowd: Crowd
var _vehicles: Array[Vehicle] = []

## Drivable cars park at these kerb slots. StreetKit keeps the same z clear of
## static kit cars, so two cars never share one space.
const VEHICLE_SLOTS := [
	{"spec": "muscle", "paint": Color(0.70, 0.07, 0.07), "x": -4.8, "z": -6.0, "yaw": 0.0},
	{"spec": "hyper", "paint": Color(0.62, 0.05, 0.06), "x": 4.8, "z": 10.0, "yaw": PI},
	{"spec": "sedan", "paint": Color(0.10, 0.24, 0.52), "x": -4.8, "z": 22.0, "yaw": 0.0},
	{"spec": "suv", "paint": Color(0.08, 0.10, 0.14), "x": 4.8, "z": 34.0, "yaw": PI},
	{"spec": "hatch", "paint": Color(0.92, 0.62, 0.10), "x": -4.8, "z": -30.0, "yaw": 0.0},
	{"spec": "pickup", "paint": Color(0.12, 0.35, 0.22), "x": 4.8, "z": 48.0, "yaw": PI},
]


var _e_was_pressed := false


## Collects boxes and turns them into one MultiMesh: N boxes, 1 draw call.
## Used for everything repeated (windows, awnings, shutters, lane paint).
class BoxBatch:
	var _transforms: Array[Transform3D] = []
	var _colours: Array[Color] = []

	func add(size: Vector3, pos: Vector3, colour: Color) -> void:
		_transforms.append(Transform3D(Basis().scaled(size), pos))
		_colours.append(colour)

	## flush with unshaded = true for anything that should read as a light
	## source (lit windows, signs).
	func flush(parent: Node3D, node_name: String, unshaded := false) -> MultiMeshInstance3D:
		if _transforms.is_empty():
			return null
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.use_colors = true
		multimesh.mesh = BoxMesh.new()
		multimesh.instance_count = _transforms.size()
		for i in _transforms.size():
			multimesh.set_instance_transform(i, _transforms[i])
			multimesh.set_instance_color(i, _colours[i])

		var mat := StandardMaterial3D.new()
		mat.resource_name = "batch_%s" % node_name
		mat.vertex_color_use_as_albedo = true
		mat.roughness = 0.85
		mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		if unshaded:
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

		var instance := MultiMeshInstance3D.new()
		instance.name = node_name
		instance.multimesh = multimesh
		instance.material_override = mat
		parent.add_child(instance)
		_transforms.clear()
		_colours.clear()
		return instance

func _process(_delta: float) -> void:
	var e_pressed := Input.is_physical_key_pressed(KEY_E)
	if e_pressed and not _e_was_pressed:
		_try_enter_exit_car()
	_e_was_pressed = e_pressed

## Public hook for the HUD's E button, so a touch-only player can get in and out
## of a car too (the button used to be a no-op).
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
	# The walker's own camera update would fight the car camera.
	player.set_process(false)
	# Stealing a car raises wanted heat.
	Game.heat = clampf(Game.heat + 30.0, 0.0, 100.0)

func _ready() -> void:
	_rng.seed = SEED
	_build_lighting()
	_build_ground()
	_build_buildings()
	_build_props()
	_build_breakables()
	_build_cast()
	_build_vehicles()
	_build_crowd()
	_build_camera()
	_build_ui()
	print("TestStreet ready | %s | nodes=%d" % [
		Game.version_string(),
		int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
	])


# --- world ------------------------------------------------------------------

func _build_lighting() -> void:
	var grade := Palette.district_grade("chandni_chowk")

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

	# Depth fog, not density fog: the near field stays clean and only the far end
	# of the lane dissolves into the district horizon. Density fog at 0.014 put a
	# beige veil over the whole frame, including the character 5 m from camera.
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

	# Only the emissive marigold should bloom, so the threshold sits high.
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_bloom = 0.05
	env.glow_strength = 0.9
	env.glow_hdr_threshold = 1.1

	# Everything look-dependent that differs between a phone and a PC lives in
	# Quality (DD-008). This call fills in SSAO/SSIL/volumetrics, the shadow
	# atlas and MSAA for the tier that was detected or forced on the command
	# line — the values above are the shared, per-district ones.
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
	print("Quality tier: %s | renderer=%s" % [Quality.label(), RenderingServer.get_current_rendering_method()])

	# Cool fill light so shadow sides are not black.
	var fill := DirectionalLight3D.new()
	fill.name = "Fill"
	fill.rotation_degrees = Vector3(-18.0, 140.0, 0.0)
	fill.light_color = Color(0.55, 0.66, 0.92)
	fill.light_energy = 0.16
	fill.shadow_enabled = false
	add_child(fill)


func _build_ground() -> void:
	var ground := Node3D.new()
	ground.name = "Ground"
	add_child(ground)

	# Physics floor: the cars are rigid bodies, so the road needs a real
	# collider, not just a mesh. Top of the slab sits at y = 0.
	var ground_body := StaticBody3D.new()
	ground_body.name = "GroundBody"
	var ground_shape := CollisionShape3D.new()
	var ground_box := BoxShape3D.new()
	ground_box.size = Vector3(200.0, 0.4, 260.0)
	ground_shape.shape = ground_box
	ground_shape.position = Vector3(0, -0.22, 0)
	ground_body.add_child(ground_shape)
	add_child(ground_body)

	_box(ground, Vector3(200.0, 0.4, 260.0), Vector3(0, -0.22, 0), Palette.KACHRA_BROWN.darkened(0.12), "Dust")
	# The road sits much darker than the dust so the lane reads as a shape from
	# above instead of one flat beige sheet.
	_box(ground, Vector3(ROAD_HALF_WIDTH * 2.0, 0.4, LANE_HALF * 2.0), Vector3(0, -0.1, 0), Palette.MONSOON_GREY.darkened(0.62), "Road")

	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		_box(ground, Vector3(FOOTPATH, 0.5, LANE_HALF * 2.0), Vector3(side * (ROAD_HALF_WIDTH + FOOTPATH * 0.5), 0.25, 0), Palette.DUST_OCHRE.darkened(0.32), "Footpath")
		_box(ground, Vector3(0.3, 0.32, LANE_HALF * 2.0), Vector3(side * (ROAD_HALF_WIDTH + 0.15), 0.16, 0), Palette.WHITEWASH, "Kerb")

	var dashes := BoxBatch.new()
	var z := -LANE_HALF + 2.0
	while z < LANE_HALF:
		dashes.add(Vector3(0.18, 0.02, 2.4), Vector3(0, 0.12, z), Palette.WHITEWASH.darkened(0.1))
		z += 6.0
	dashes.flush(ground, "LaneDashes")


func _build_buildings() -> void:
	# The M0 placeholder box kit is retired: the lane is dressed from the
	# 75-model GLB art kit (DESIGN_DECISIONS.md DD-009) through MultiMesh
	# batches, which keeps a whole bazaar at one draw call per model surface.
	var stats := StreetKit.build(self, _rng)
	_street_stats = stats
	print("StreetKit | models=%d buildings=%d vehicles=%d props=%d trees=%d draws=%d" % [
		stats["models"], stats["buildings"], stats["vehicles"], stats["props"],
		stats["trees"], stats["draws"],
	])
	for warning in stats["warnings"]:
		push_warning("StreetKit placement: %s" % warning)
	if not stats["unused"].is_empty():
		print("StreetKit | unused kit models: %s" % str(stats["unused"]))

	var label := Label3D.new()
	label.name = "StreetSign"
	label.text = "CHANDNI CHOWK — M0 TEST STREET"
	label.font_size = 96
	label.outline_size = 28
	label.modulate = Palette.MARIGOLD_NEON
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = Vector3(0, 9.0, -34.0)
	add_child(label)


func _build_props() -> void:
	# String lights across the lane stay primitives: one MultiMesh, and they are
	# what makes the lane read as a bazaar from inside the fog.
	var props := Node3D.new()
	props.name = "Props"
	add_child(props)
	var lights := BoxBatch.new()
	var z := -LANE_HALF + 10.0
	while z < LANE_HALF:
		lights.add(Vector3(4.0, 0.10, 0.10), Vector3(0, 4.6, z), Palette.MARIGOLD_NEON)
		z += 14.0
	lights.flush(props, "StringLights", true)


# --- cast / camera / ui ------------------------------------------------------

func _build_cast() -> void:
	_player = DebugPlayer.new()
	_player.name = "DebugPlayer"
	_player.position = Vector3(1.6, 0.1, -16.0)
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
		push_error("TestStreet: no character rigs loaded — check data/characters/*.json")

	# Two slots: dual pistols (sidearm) and the SMG (primary). Art from
	# fc-weapons, behaviour adapted from Jeh3no's FPS weapon system.
	var weapons := WeaponSystem.new()
	weapons.name = "WeaponSystem"
	_player.add_child(weapons)
	weapons.setup(_player)
	_player.equip_weapons(weapons)
	print("Weapons | %d slots | equipped: %s | %s" % [
		weapons.slots.size(), weapons.weapon_name(), weapons.ammo_text(),
	])


func _build_camera() -> void:
	_camera = Camera3D.new()
	_camera.name = "Camera3D"
	_camera.fov = 62.0
	_camera.near = 0.1
	_camera.far = Quality.camera_far()
	_camera.current = true
	add_child(_camera)
	if _player:
		_player.attach(_rigs, _camera)


func _build_breakables() -> void:
	# Something for the guns to hit: crates on the footpath that pay cash when
	# they come apart (scripts/gameplay/breakable.gd).
	var crates := Node3D.new()
	crates.name = "Breakables"
	add_child(crates)
	var spots: Array[Vector3] = [
		Vector3(-7.2, 0.0, -24.0),
		Vector3(7.2, 0.0, -20.0),
		Vector3(-7.2, 0.0, 4.0),
		Vector3(7.2, 0.0, 28.0),
		Vector3(-7.2, 0.0, 46.0),
	]
	for i in spots.size():
		var crate := Breakable.new()
		crate.name = "Crate%d" % i
		crate.size = Vector3(0.8, 0.8, 0.8) if i % 2 == 0 else Vector3(0.7, 0.95, 0.7)
		crate.reward = 150 + i * 50
		crate.position = spots[i]
		crates.add_child(crate)
	print("Breakables | %d crates" % spots.size())


func _build_ui() -> void:
	var hud := PerfHUD.new()
	hud.name = "PerfHUD"
	add_child(hud)

	var game_hud := preload("res://scripts/ui/game_hud.gd").new()
	game_hud.name = "GameHUD"
	add_child(game_hud)

	# M1 vertical slice mission trigger — near the stall (orange roof).
	var trigger := preload("res://scripts/gameplay/mission_trigger.gd").new()
	trigger.name = "MissionTrigger"
	trigger.objective_text = "Mission complete — reached the stall. +₹2000"
	trigger.reward = 2000
	trigger.position = Vector3(ROAD_HALF_WIDTH + 1.4, 1.0, 12.0)
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 3.0
	shape.shape = sphere
	trigger.add_child(shape)
	add_child(trigger)

	# M1 damage source: hazard near the stall so the health bar moves.
	var hazard := preload("res://scripts/gameplay/damage_zone.gd").new()
	hazard.name = "DamageZone"
	hazard.damage_per_second = 15.0
	hazard.position = Vector3(ROAD_HALF_WIDTH + 1.4, 0.0, 8.0)
	add_child(hazard)

	# Safehouse / hideout: clears wanted heat on entry + autosave.
	var safe := Area3D.new()
	safe.name = "Safehouse"
	var scol := CollisionShape3D.new()
	var sshape := BoxShape3D.new()
	sshape.size = Vector3(3.0, 3.0, 3.0)
	scol.shape = sshape
	scol.position = Vector3(0, 2.0, 0)
	safe.add_child(scol)
	safe.position = Vector3(ROAD_HALF_WIDTH + 1.2, 0.0, -63.0)
	safe.body_entered.connect(func(b):
		if b.is_in_group("player"):
			Game.heat = 0.0
			Game.wanted_level = 0
			SaveSystem.autosave()
	)
	var smesh := MeshInstance3D.new()
	var sbox := BoxMesh.new()
	sbox.size = Vector3(3.0, 3.0, 3.0)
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


# --- vehicles and crowd ------------------------------------------------------

func _build_vehicles() -> void:
	var root := Node3D.new()
	root.name = "Vehicles"
	add_child(root)
	for slot in VEHICLE_SLOTS:
		var car := Vehicle.new()
		car.name = "Vehicle_%s" % slot["spec"]
		car.spec_id = slot["spec"]
		car.paint = slot["paint"]
		car.position = Vector3(slot["x"], 0.05, slot["z"])
		car.rotation.y = slot["yaw"]
		root.add_child(car)
		_vehicles.append(car)
	print("Vehicles | %d drivable | %s" % [_vehicles.size(), str(VEHICLE_SLOTS.map(func(s): return s["spec"]))])


func _build_crowd() -> void:
	_crowd = Crowd.new()
	add_child(_crowd)
	var stats := _crowd.build(SEED + 7, LANE_HALF, ROAD_HALF_WIDTH, FOOTPATH)
	if not _vehicles.is_empty():
		_crowd.set_player_car(_vehicles[0])
	print("Crowd | peds=%d traffic=%d" % [stats["peds"], stats["traffic"]])


# --- helpers -----------------------------------------------------------------

func _box(parent: Node3D, size: Vector3, pos: Vector3, colour: Color, node_name := "Box", emissive := false) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.material_override = Palette.emissive(colour) if emissive else Palette.flat(colour)
	mesh_instance.position = pos
	mesh_instance.name = node_name
	parent.add_child(mesh_instance)
	return mesh_instance
