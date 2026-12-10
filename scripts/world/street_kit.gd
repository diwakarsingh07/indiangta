class_name StreetKit
extends RefCounted
## Dresses the M0 test lane with the 75-model art kit (DD-009).
##
## Placement is seeded, so the lane is identical on every device and every run
## (same rule as DD-005). Buildings line both sides at the existing 8.6 m
## building line; props sit on the 2.6 m footpath; vehicles park on the kerb and
## never block the 6 m carriageway the player drives down.
##
## All static geometry goes through ModelBatch, so the whole street costs one
## draw call per model surface rather than one per object.

const LANE_HALF := 75.0
const ROAD_HALF := 6.0
const FOOTPATH := 2.6
const BUILD_LINE := ROAD_HALF + FOOTPATH

## Low frontage, keeps the lane a bazaar rather than a Manhattan canyon.
const LOW_BUILDINGS: Array[String] = [
	"one-storey-shop-row-83c958",
	"corner-shop-5aec8c",
	"street-diner-40fc87",
	"narrow-walk-up-41f10c",
	"brownstone-row-house-1b84fd",
]
const TALL_BUILDINGS: Array[String] = [
	"brick-tenement-7d2014",
	"corner-tenement-92fb62",
	"cast-iron-loft-b04b5a",
	"prewar-apartment-house-1081a6",
	"postwar-apartment-slab-cee5f9",
	"office-tower-1538cc",
	"art-deco-setback-tower-b3a788",
]

const VEHICLES: Array[String] = [
	"compact-hatchback-386417",
	"town-car-56eeb6",
	"yellow-cab-8df4a0",
	"delivery-truck-a9537e",
	"city-bus-49fd97",
	"family-crossover-suv-42027f",
	"hatchback-80s-e95554",
	"pickup-truck-70s-8c0080",
	"family-minivan-924de0",
	"garbage-truck-a7ffbf",
	"food-truck-3c4e0e",
	"police-cruiser-a2d25e",
]

## Things that belong on the ground, on the footpath.
const GROUND_PROPS: Array[String] = [
	"hot-dog-cart-115192",
	"newspaper-box-3f2c0e",
	"metal-trash-can-f57043",
	"wire-trash-basket-269c1c",
	"fire-hydrant-b68b17",
	"sidewalk-bollard-c2567e",
	"park-bench-dc8b62",
	"wooden-crate-e46521",
	"cargo-sack-3cd3ab",
	"oil-drum-386c30",
	"tire-ccf0eb",
	"planter-f0dab0",
	"sandwich-board-sign-cb5e7c",
	"traffic-cone-33e81e",
	"street-bin-770173",
	"newsstand-6dfd65",
	"payphone-stand-f97728",
	"mailbox-8e36e8",
	"bike-rack-a1e7c3",
	"parking-meter-e9cf71",
	"construction-dumpster-2de7ae",
	"police-barricade-0bbf37",
	"bus-shelter-f786b4",
	"curbside-dining-shed-606329",
	"scaffolding-section-6554c0",
	"hvac-condenser-unit-a41b8d",
	"steam-stack-59baaf",
	"roof-bulkhead-0f0acc",
	"street-sign-pole-1e9551",
	"traffic-light-b217a2",
	"area-railing-a771da",
	"construction-hoarding-c286ac",
	"mailbox-8e36e8",
	"timber-utility-pole-a93693",
]

## Fixed to the shopfront wall, so they read at eye level from the road.
const WALL_PROPS: Array[String] = [
	"shop-awning-f47171",
	"projecting-shop-sign-aa1867",
	"theatre-vertical-sign-21c29b",
	"painted-wall-ad-d8f971",
	"fire-escape-section-0b473a",
	"rooftop-billboard-48a23e",
	"rooftop-ac-unit-6ccb3c",
	"rooftop-water-tower-b38362",
	"rooftop-water-tank-5c6c16",
]

const TREES: Array[String] = [
	"street-tree-0d33f3",
	"broad-canopy-shade-tree-e7c4a2",
	"street-tree-0d33f3",
]

## Drivable cars (scripts/gameplay/vehicle.gd) park at these z slots. The
## static kit keeps them clear, so a kit car never sits inside a drivable one.
const DRIVABLE_SLOTS: Array[float] = [-30.0, -6.0, 10.0, 22.0, 34.0, 48.0]

const LAMPS: Array[String] = [
	"street-lamp-136745",
	"street-lamp-b4fa26",
	"cobra-head-street-light-3e25b8",
	"globe-lamp-346cb6",
]


## Draws each id once before repeating, so a lane long enough to need 26
## buildings actually shows all 12 building models instead of three lucky ones.
class Deck:
	var _ids: Array = []
	var _cursor := 0

	func _init(ids: Array, rng: RandomNumberGenerator) -> void:
		_ids = ids.duplicate()
		for i in range(_ids.size() - 1, 0, -1):
			var j := rng.randi() % (i + 1)
			var swap = _ids[i]
			_ids[i] = _ids[j]
			_ids[j] = swap

	func next() -> String:
		if _ids.is_empty():
			return ""
		var value: String = _ids[_cursor % _ids.size()]
		_cursor += 1
		return value

	func size() -> int:
		return _ids.size()


static func build(parent: Node3D, rng: RandomNumberGenerator) -> Dictionary:
	var kit := Node3D.new()
	kit.name = "StreetKit"
	parent.add_child(kit)

	_collider_root = Node3D.new()
	_collider_root.name = "Colliders"
	kit.add_child(_collider_root)

	var stats := {
		"buildings": 0,
		"vehicles": 0,
		"props": 0,
		"trees": 0,
		"models": 0,
		"draws": 0,
		"warnings": [] as Array[String],
	}

	var buildings := ModelBatch.new()
	buildings.label = "Bld"
	buildings.cast_shadows = true
	_build_buildings(buildings, rng, stats)

	var vehicles := ModelBatch.new()
	vehicles.label = "Car"
	vehicles.cast_shadows = true
	_build_vehicles(vehicles, rng, stats)

	var props := ModelBatch.new()
	props.label = "Prop"
	props.cast_shadows = false
	_build_footpath(props, rng, stats)
	_build_walls(props, rng, stats)
	_build_trees(props, rng, stats)

	_place_leftovers(buildings, vehicles, props, rng, stats)

	stats["draws"] += buildings.flush(kit)
	stats["draws"] += vehicles.flush(kit)
	stats["draws"] += props.flush(kit)

	_build_lamps(kit, rng)
	_build_animals(kit, rng)

	_collider_root = null
	stats["models"] = _distinct_models.size()
	var unused: Array[String] = []
	for entry in ModelKit.all():
		if not _distinct_models.has(entry["id"]):
			unused.append(entry["id"])
	stats["unused"] = unused
	_distinct_models.clear()
	return stats


static var _distinct_models := {}
static var _collider_root: Node3D


# --- colliders ---------------------------------------------------------------

## Every placed model gets a solid body, so the walking player cannot pass
## through a building, a parked car, a cow or a lamp post.
static func _add_box(box: AABB) -> void:
	if _collider_root == null or not is_instance_valid(_collider_root):
		return
	if box.size.x < 0.08 or box.size.z < 0.08:
		return
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(maxf(box.size.x, 0.12), maxf(box.size.y, 0.12), maxf(box.size.z, 0.12))
	shape.shape = bs
	body.add_child(shape)
	body.position = box.get_center()
	_collider_root.add_child(body)


static func _add_trunk(base: Vector3, radius: float, height: float) -> void:
	if _collider_root == null or not is_instance_valid(_collider_root):
		return
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = radius
	cyl.height = height
	shape.shape = cyl
	body.add_child(shape)
	body.position = base + Vector3(0, height * 0.5, 0)
	_collider_root.add_child(body)


# --- buildings --------------------------------------------------------------

static func _build_buildings(batch: ModelBatch, rng: RandomNumberGenerator, stats: Dictionary) -> void:
	var low := Deck.new(LOW_BUILDINGS, rng)
	var tall := Deck.new(TALL_BUILDINGS, rng)
	var z := -LANE_HALF + 1.0
	while z < LANE_HALF - 3.0:
		# 3 in 4 buildings stay low; the odd tower gives the roofline variety
		# without turning a Delhi lane into an avenue of skyscrapers.
		var quarter_turn := rng.randf() < 0.35
		var frontage := 0.0
		var depth := 0.0
		for i in 2:
			var id: String
			if rng.randf() < 0.75:
				id = low.next()
			else:
				id = tall.next()
			var size := ModelKit.bounds(id).size
			frontage = maxf(frontage, size.z if not quarter_turn else size.x)
			depth = size.x if not quarter_turn else size.z
			var side := -1.0 if i == 0 else 1.0
			var yaw := PI if side > 0.0 else 0.0
			if quarter_turn:
				yaw += PI * 0.5
			yaw += rng.randf_range(-0.04, 0.04)
			var pos := Vector3(side * (BUILD_LINE + depth * 0.5), 0.0, z + frontage * 0.5)
			var xform := _placed(id, pos, yaw)
			var box: AABB = xform * ModelKit.bounds(id)
			_check_clear_of_road(box, id, stats)
			_add_box(box)
			batch.add(id, xform)
			stats["buildings"] += 1
			_distinct_models[id] = true
		z += frontage + rng.randf_range(0.8, 2.4)


# --- vehicles ---------------------------------------------------------------

## Records (and never silently accepts) a building or prop whose footprint
## reaches into the 6 m carriageway the player drives down.
static func _check_clear_of_road(box: AABB, id: String, stats: Dictionary) -> void:
	var inner := minf(absf(box.position.x), absf(box.position.x + box.size.x))
	if inner < ROAD_HALF - 0.05:
		var warnings: Array = stats["warnings"]
		if warnings.size() < 6:
			warnings.append("%s reaches x=%.1f (road half %.1f)" % [id, inner, ROAD_HALF])


static func _slot_taken(z: float) -> bool:
	for slot in DRIVABLE_SLOTS:
		if absf(z - slot) < 7.0:
			return true
	return false


static func _build_vehicles(batch: ModelBatch, rng: RandomNumberGenerator, stats: Dictionary) -> void:
	var deck := Deck.new(VEHICLES, rng)
	var z := -LANE_HALF + 8.0
	while z < LANE_HALF - 8.0:
		if _slot_taken(z):
			z += 4.0
			continue
		var side := -1.0 if int(z) % 2 == 0 else 1.0
		var id: String = deck.next()
		# A bus every now and then is the one thing that still fits the 6 m
		# carriageway visually; it parks tight against the kerb.
		var pos := Vector3(side * (ROAD_HALF - 1.5), 0.0, z)
		var yaw := 0.0 if side < 0.0 else PI
		var xform := _placed(id, pos, yaw)
		_add_box(xform * ModelKit.bounds(id))
		batch.add(id, xform)
		stats["vehicles"] += 1
		_distinct_models[id] = true
		z += rng.randf_range(9.0, 13.0)


# --- props ------------------------------------------------------------------

static func _build_footpath(batch: ModelBatch, rng: RandomNumberGenerator, stats: Dictionary) -> void:
	var deck := Deck.new(GROUND_PROPS, rng)
	var z := -LANE_HALF + 4.0
	var side := -1.0
	while z < LANE_HALF - 4.0:
		side = -side
		var id: String = deck.next()
		var size := ModelKit.bounds(id).size
		var yaw := (PI if side > 0.0 else 0.0) + rng.randf_range(-0.12, 0.12)
		if size.x > size.z * 1.6:
			# Wide pieces turn to run along the footpath instead of poking into
			# the carriageway; everything else faces the road.
			yaw += PI * 0.5
		# Push each piece out just far enough that its inner edge clears the
		# kerb. A 4 m bus shelter simply sits deeper on the footpath.
		var half_extent := absf(cos(yaw)) * size.x * 0.5 + absf(sin(yaw)) * size.z * 0.5
		var x := side * (ROAD_HALF + half_extent + 0.25)
		var xform := _placed(id, Vector3(x, 0.0, z), yaw)
		_add_box(xform * ModelKit.bounds(id))
		batch.add(id, xform)
		stats["props"] += 1
		_distinct_models[id] = true
		z += rng.randf_range(4.0, 7.0)


static func _build_walls(batch: ModelBatch, rng: RandomNumberGenerator, stats: Dictionary) -> void:
	var deck := Deck.new(WALL_PROPS, rng)
	var z := -LANE_HALF + 6.0
	var side := 1.0
	while z < LANE_HALF - 6.0:
		side = -side
		var id: String = deck.next()
		var bounds := ModelKit.bounds(id)
		# Awnings/signs hang at shopfront height; rooftop kit sits on the roof
		# line of the low buildings behind it.
		var rooftop := id.begins_with("rooftop") or id.begins_with("roof")
		var y := 0.0
		if rooftop:
			y = 4.6
		elif id.begins_with("fire-escape"):
			y = 4.2
		else:
			y = 3.0
		var x := side * (BUILD_LINE - 0.25)
		var yaw := (PI if side > 0.0 else 0.0) + rng.randf_range(-0.08, 0.08)
		var pos := Vector3(x, y, z)
		if not rooftop:
			# Signs project over the footpath, so centre them on the facia
			# rather than on the building's own bounding box.
			pos.y = maxf(y, -bounds.position.y + 2.2)
		var xform := _placed(id, pos, yaw)
		_add_box(xform * bounds)
		batch.add(id, xform)
		stats["props"] += 1
		_distinct_models[id] = true
		z += rng.randf_range(7.0, 11.0)


static func _build_trees(batch: ModelBatch, rng: RandomNumberGenerator, stats: Dictionary) -> void:
	var deck := Deck.new(TREES, rng)
	var z := -LANE_HALF + 10.0
	var side := 1.0
	while z < LANE_HALF - 10.0:
		side = -side
		var id: String = deck.next()
		var x := side * (ROAD_HALF + FOOTPATH * 0.5)
		var xform := _placed(id, Vector3(x, 0.0, z), rng.randf_range(0.0, TAU))
		_add_trunk(Vector3(x, 0.0, z), 0.45, 3.4)
		batch.add(id, xform)
		stats["trees"] += 1
		_distinct_models[id] = true
		z += rng.randf_range(13.0, 19.0)


# --- leftovers --------------------------------------------------------------

## Guarantees the whole kit is used: any model the seeded pass did not draw is
## placed on the first free slot. Without this a 150 m lane shows 64 of 75
## models and the rest are dead weight in the APK.
static func _place_leftovers(buildings: ModelBatch, vehicles: ModelBatch, props: ModelBatch, rng: RandomNumberGenerator, stats: Dictionary) -> void:
	var slot := 0
	for entry in ModelKit.all():
		var id: String = entry["id"]
		if _distinct_models.has(id):
			continue
		var side := -1.0 if slot % 2 == 0 else 1.0
		var z := fposmod(-LANE_HALF + 9.0 + slot * 8.5, LANE_HALF * 2.0 - 24.0) - (LANE_HALF - 12.0)
		var yaw := PI if side > 0.0 else 0.0
		match entry["kind"]:
			"buildings":
				var size := ModelKit.bounds(id).size
				var pos := Vector3(side * (BUILD_LINE + size.x * 0.5), 0.0, z)
				var xform := _placed(id, pos, yaw)
				_check_clear_of_road(xform * ModelKit.bounds(id), id, stats)
				_add_box(xform * ModelKit.bounds(id))
				buildings.add(id, xform)
				stats["buildings"] += 1
			"vehicles":
				var vz := z
				for _try in 4:
					if not _slot_taken(vz):
						break
					vz += 12.0
				var xform := _placed(id, Vector3(side * (ROAD_HALF - 1.5), 0.0, vz), yaw)
				_add_box(xform * ModelKit.bounds(id))
				vehicles.add(id, xform)
				stats["vehicles"] += 1
			_:
				var size := ModelKit.bounds(id).size
				var x := side * (ROAD_HALF + size.x * 0.5 + 0.3)
				var xform := _placed(id, Vector3(x, 0.0, z), yaw)
				_add_box(xform * ModelKit.bounds(id))
				props.add(id, xform)
				stats["props"] += 1
		_distinct_models[id] = true
		slot += 1


# --- lights and life --------------------------------------------------------

static func _build_lamps(kit: Node3D, rng: RandomNumberGenerator) -> void:
	# Real lights cost a clustered-light slot each, so only every third lamp
	# gets an OmniLight3D. The rest are lit by the sun and the emissive heads.
	var z := -LANE_HALF + 9.0
	var i := 0
	while z < LANE_HALF:
		var side := -1.0 if i % 2 == 0 else 1.0
		var id: String = LAMPS[i % LAMPS.size()]
		var bounds := ModelKit.bounds(id)
		var x := side * (ROAD_HALF + FOOTPATH - 0.5)
		var node := ModelKit.spawn(kit, id, _placed(id, Vector3(x, 0.0, z), PI if side > 0.0 else 0.0))
		_add_trunk(Vector3(x, 0.0, z), 0.24, 4.6)
		_distinct_models[id] = true
		if node != null:
			var lamp := OmniLight3D.new()
			lamp.position = Vector3(0, maxf(4.2, bounds.size.y * 0.8), 0)
			lamp.light_color = Color(1.0, 0.82, 0.55)
			lamp.light_energy = 1.1
			lamp.omni_range = 8.0
			lamp.shadow_enabled = false
			node.add_child(lamp)
		i += 1
		z += 22.0


static func _build_animals(kit: Node3D, rng: RandomNumberGenerator) -> void:
	# Rigged models cannot be MultiMeshed (ModelKit marks them), so these are a
	# handful of ordinary instanced scenes. A cow on a Delhi street is not
	# optional.
	var spots := [
		["cow-base", Vector3(ROAD_HALF - 1.0, 0.0, -12.0), PI * 0.5],
		["dog-base", Vector3(-ROAD_HALF - 1.6, 0.0, 26.0), PI * 1.2],
		["pigeon-base", Vector3(ROAD_HALF - 0.6, 0.0, 44.0), 0.0],
	]
	for spot in spots:
		_distinct_models[spot[0]] = true
		var xform := _placed(spot[0], spot[1], spot[2])
		_add_box(xform * ModelKit.bounds(spot[0]))
		ModelKit.spawn(kit, spot[0], xform)


# --- helpers ----------------------------------------------------------------

## Grounds a model on `pos` and centres it on its footprint, so callers place
## by the object's centre without knowing where the artist put the origin.
static func _placed(id: String, pos: Vector3, yaw: float) -> Transform3D:
	var bounds := ModelKit.bounds(id)
	var basis := Basis(Vector3.UP, yaw)
	var centre := bounds.get_center()
	var offset := basis * Vector3(-centre.x, -bounds.position.y, -centre.z)
	return Transform3D(basis, pos + offset)
