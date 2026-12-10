class_name CityCrowd
extends Node3D
## Living city: pedestrians on every district street and AI traffic on the
## spine, the Ring Road, the highway and the district streets.
##
## One manager ticks the whole crowd (docs/PERFORMANCE_BUDGET.md). Pedestrians
## are spread over 62 spawn points but only the nearest `MAX_VISIBLE` are drawn:
## a full rig is ~20 boxes, so drawing all 62 would cost more draw calls than
## the whole street. Walking past a district still shows a busy street, because
## the visible set follows the player.

const MAX_VISIBLE := 24

const PED_FILES: Array[String] = [
	"res://data/characters/ranveer.json",
	"res://data/characters/kritika.json",
]

const SHIRTS: Array[Color] = [
	Color(0.75, 0.54, 0.24), Color(0.89, 0.39, 0.17), Color(0.25, 0.42, 0.29),
	Color(0.91, 0.89, 0.84), Color(0.43, 0.46, 0.51), Color(0.95, 0.66, 0.11),
	Color(0.55, 0.18, 0.20), Color(0.20, 0.30, 0.48),
]

const TROUSERS: Array[Color] = [
	Color(0.12, 0.16, 0.22), Color(0.20, 0.22, 0.26), Color(0.35, 0.30, 0.24),
	Color(0.10, 0.10, 0.12), Color(0.28, 0.34, 0.40),
]

const PAINTS: Array[Color] = [
	Color(0.70, 0.07, 0.07), Color(0.08, 0.10, 0.14), Color(0.86, 0.87, 0.88),
	Color(0.10, 0.24, 0.52), Color(0.12, 0.35, 0.22), Color(0.92, 0.62, 0.10),
	Color(0.42, 0.44, 0.47), Color(0.55, 0.12, 0.16),
]

const TRAFFIC_SPECS: Array[String] = ["hatch", "sedan", "suv", "muscle", "pickup", "sedan", "hatch", "suv", "hyper", "sedan"]

## Street corridors, not whole districts: a pedestrian walks the street, not
## through a building.
const ZONES := [
	{"name": "Connaught Place", "rect": Rect2(-140, -140, 280, 280), "peds": 16},
	{"name": "Chandni Chowk", "rect": Rect2(330, -560, 420, 120), "peds": 18},
	{"name": "Karol Bagh", "rect": Rect2(-820, -470, 480, 100), "peds": 10},
	{"name": "ITO", "rect": Rect2(330, -120, 420, 120), "peds": 8},
	{"name": "Okhla", "rect": Rect2(330, 440, 420, 120), "peds": 6},
	{"name": "Dhaula Kuan", "rect": Rect2(-620, 100, 120, 600), "peds": 4},
]

var peds: Array[Pedestrian] = []
var traffic: Array[TrafficCar] = []

var _rng := RandomNumberGenerator.new()
var _visible_timer := 0.0
var _player_car: Vehicle


func build(seed_value: int) -> Dictionary:
	_rng.seed = seed_value
	name = "CityCrowd"

	for zone in ZONES:
		var count := int(zone["peds"])
		for i in count:
			var path: String = PED_FILES[(peds.size()) % PED_FILES.size()]
			var def := CharacterDef.from_file(path)
			if def == null:
				continue
			def.shirt = SHIRTS[_rng.randi() % SHIRTS.size()]
			def.trousers = TROUSERS[_rng.randi() % TROUSERS.size()]
			def.accent = SHIRTS[_rng.randi() % SHIRTS.size()]
			if _rng.randf() < 0.35:
				def.headgear = ["cap", "bun", "ponytail", "none"][_rng.randi() % 4]
			var ped := Pedestrian.new()
			ped.name = "Ped_%s_%d" % [str(zone["name"]).replace(" ", ""), i]
			ped.setup_zone(def, zone["rect"], seed_value + peds.size() * 31)
			add_child(ped)
			peds.append(ped)

	for entry in _traffic_paths():
		var points: PackedVector3Array = entry["points"]
		var car := TrafficCar.new()
		car.name = "Traffic%d" % traffic.size()
		car.setup_path(
			TRAFFIC_SPECS[traffic.size() % TRAFFIC_SPECS.size()],
			PAINTS[_rng.randi() % PAINTS.size()],
			points,
			float(entry.get("speed", 11.0))
		)
		add_child(car)
		traffic.append(car)

	return {"peds": peds.size(), "traffic": traffic.size()}


func set_player_car(car: Vehicle) -> void:
	_player_car = car


func _process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	var origin := Vector3.ZERO
	if player != null:
		origin = player.global_position
	for ped in peds:
		ped.tick(delta, origin)
	_visible_timer -= delta
	if _visible_timer <= 0.0:
		_visible_timer = 0.4
		_update_visibility(origin)


func _physics_process(delta: float) -> void:
	var focus := Vector3.ZERO
	if _player_car != null and is_instance_valid(_player_car):
		focus = _player_car.global_position
	else:
		var player := get_tree().get_first_node_in_group("player") as Node3D
		if player != null:
			focus = player.global_position
	for car in traffic:
		car.tick(delta, focus)


## Shows only the nearest peds, so the draw-call cost stays flat while the map
## still has a crowd in every district.
func _update_visibility(origin: Vector3) -> void:
	if peds.size() <= MAX_VISIBLE:
		for ped in peds:
			ped.visible = true
		return
	var sorted := peds.duplicate()
	sorted.sort_custom(func(a: Pedestrian, b: Pedestrian) -> bool:
		return a.global_position.distance_squared_to(origin) < b.global_position.distance_squared_to(origin)
	)
	for i in sorted.size():
		(sorted[i] as Pedestrian).visible = i < MAX_VISIBLE


## Traffic routes: spine, Ring Road, highway and the three district streets.
func _traffic_paths() -> Array:
	var paths: Array = []

	# Spine, split around the Connaught Place circle.
	for lane in [-5.0, 1.8, 5.0]:
		paths.append({"points": PackedVector3Array([Vector3(lane, 0, -740), Vector3(lane, 0, -195)]), "speed": 12.0})
		paths.append({"points": PackedVector3Array([Vector3(lane, 0, 195), Vector3(lane, 0, 740)]), "speed": 12.0})

	# Ring Road, one lane each way.
	for lane_r in [334.0, 346.0]:
		var pts := PackedVector3Array()
		for i in 24:
			var a := TAU * float(i) / 24.0
			pts.append(Vector3(sin(a) * lane_r, 0, cos(a) * lane_r))
		paths.append({"points": pts, "speed": 13.0})

	# West highway.
	for lane in [-4.5, 4.5]:
		paths.append({"points": PackedVector3Array([Vector3(-560 + lane, 0, -740), Vector3(-560 + lane, 0, 740)]), "speed": 15.0})

	# District streets.
	paths.append({"points": PackedVector3Array([Vector3(330, 0, -503), Vector3(760, 0, -503)]), "speed": 8.0})
	paths.append({"points": PackedVector3Array([Vector3(760, 0, -57), Vector3(330, 0, -57)]), "speed": 9.0})
	paths.append({"points": PackedVector3Array([Vector3(330, 0, 503), Vector3(760, 0, 503)]), "speed": 9.0})

	return paths
