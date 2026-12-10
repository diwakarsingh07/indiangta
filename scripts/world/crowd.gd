class_name Crowd
extends Node3D
## Living street: walking pedestrians on both footpaths and AI traffic in both
## lanes. One manager ticks the whole crowd, so 18 peds do not each run their
## own `_process` (docs/PERFORMANCE_BUDGET.md, "one crowd manager tick").

const PED_COUNT := 18
const TRAFFIC_COUNT := 8

const PED_FILES: Array[String] = [
	"res://data/characters/ranveer.json",
	"res://data/characters/kritika.json",
]

const TRAFFIC_SPECS: Array[String] = ["hatch", "sedan", "suv", "muscle", "pickup", "sedan", "hatch", "suv"]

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

var peds: Array[Pedestrian] = []
var traffic: Array[TrafficCar] = []

var _rng := RandomNumberGenerator.new()
var _player_car: Vehicle


func build(seed_value: int, lane_half: float, road_half: float, footpath: float) -> Dictionary:
	_rng.seed = seed_value
	name = "Crowd"

	for i in PED_COUNT:
		var path: String = PED_FILES[i % PED_FILES.size()]
		var def := CharacterDef.from_file(path)
		if def == null:
			continue
		# Colour variants from one rig: the crowd reads as people, not clones.
		def.shirt = SHIRTS[_rng.randi() % SHIRTS.size()]
		def.trousers = TROUSERS[_rng.randi() % TROUSERS.size()]
		def.accent = SHIRTS[_rng.randi() % SHIRTS.size()]
		if _rng.randf() < 0.35:
			def.headgear = ["cap", "bun", "ponytail", "none"][_rng.randi() % 4]
		var side := -1.0 if i % 2 == 0 else 1.0
		var x := side * (road_half + _rng.randf_range(0.9, footpath - 0.4))
		var z := _rng.randf_range(-lane_half + 6.0, lane_half - 6.0)
		var ped := Pedestrian.new()
		ped.name = "Ped%d" % i
		ped.road_half = road_half
		ped.setup(def, x, z, lane_half, seed_value + i * 31)
		add_child(ped)
		peds.append(ped)

	for i in TRAFFIC_COUNT:
		var dir := 1.0 if i % 2 == 0 else -1.0
		var lane := -2.6 if dir > 0.0 else 2.6
		var car := TrafficCar.new()
		car.name = "Traffic%d" % i
		var z := -lane_half + 8.0 + float(i / 2) * (lane_half * 2.0 / (TRAFFIC_COUNT / 2.0))
		car.setup(
			TRAFFIC_SPECS[i % TRAFFIC_SPECS.size()],
			PAINTS[_rng.randi() % PAINTS.size()],
			lane, dir, z, lane_half
		)
		add_child(car)
		traffic.append(car)

	return {"peds": peds.size(), "traffic": traffic.size()}


func set_player_car(car: Vehicle) -> void:
	_player_car = car


func _process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player")
	var player_pos := Vector3.ZERO
	if player is Node3D:
		player_pos = (player as Node3D).global_position
	for ped in peds:
		ped.tick(delta, player_pos)


func _physics_process(delta: float) -> void:
	var focus := Vector3.ZERO
	if _player_car != null and is_instance_valid(_player_car):
		focus = _player_car.global_position
	else:
		var player := get_tree().get_first_node_in_group("player")
		if player is Node3D:
			focus = (player as Node3D).global_position
	for car in traffic:
		car.tick(delta, focus)
