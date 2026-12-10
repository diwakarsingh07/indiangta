class_name DistrictKit
extends RefCounted
## Dresses the full map: roads, building rows, building rings, props and trees.
##
## Same rule as StreetKit (DD-009): every repeated model goes through
## ModelBatch, so a 1.7 km city costs one draw call per model surface, not one
## per building. Placement is seeded, so the city is identical on every device.
##
## Roads are flat boxes on the terrain. They need no collider because the
## terrain height map already carries the car and the walker.

const BUILDINGS: Array[String] = [
	"one-storey-shop-row-83c958",
	"corner-shop-5aec8c",
	"street-diner-40fc87",
	"narrow-walk-up-41f10c",
	"brownstone-row-house-1b84fd",
	"brick-tenement-7d2014",
	"corner-tenement-92fb62",
	"cast-iron-loft-b04b5a",
	"prewar-apartment-house-1081a6",
	"postwar-apartment-slab-cee5f9",
	"office-tower-1538cc",
	"art-deco-setback-tower-b3a788",
]

const PROPS: Array[String] = [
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
	"street-sign-pole-1e9551",
	"traffic-light-b217a2",
	"area-railing-a771da",
	"construction-hoarding-c286ac",
	"timber-utility-pole-a93693",
]

const TREES: Array[String] = [
	"street-tree-0d33f3",
	"broad-canopy-shade-tree-e7c4a2",
]

const LAMPS: Array[String] = [
	"street-lamp-136745",
	"street-lamp-b4fa26",
	"cobra-head-street-light-3e25b8",
	"globe-lamp-346cb6",
]

static var _collider_root: Node3D
static var _kit_root: Node3D
static var _dashes: Array[Transform3D] = []


## Draws each id once before repeating, so a long row shows every model.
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


static func begin(parent: Node3D) -> Node3D:
	var root := Node3D.new()
	root.name = "DistrictKit"
	parent.add_child(root)
	_kit_root = root
	_collider_root = Node3D.new()
	_collider_root.name = "Colliders"
	root.add_child(_collider_root)
	_dashes.clear()
	return root


## Flushes the shared lane-dash batch. Returns the dash count.
static func end() -> int:
	var count := _dashes.size()
	if count > 0 and _kit_root != null and is_instance_valid(_kit_root):
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = BoxMesh.new()
		multimesh.instance_count = count
		for i in count:
			multimesh.set_instance_transform(i, _dashes[i])
		var instance := MultiMeshInstance3D.new()
		instance.name = "LaneDashes"
		instance.multimesh = multimesh
		instance.material_override = Palette.flat(Palette.WHITEWASH.darkened(0.08))
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_kit_root.add_child(instance)
	_dashes.clear()
	_collider_root = null
	_kit_root = null
	return count


# --- roads -------------------------------------------------------------------

## A straight road from `from` to `to`: asphalt, kerbs, footpaths, centre dashes.
static func road(parent: Node3D, from: Vector3, to: Vector3, width: float, opts := {}) -> Node3D:
	var flat := Vector3(to.x - from.x, 0.0, to.z - from.z)
	var length := flat.length()
	if length < 1.0:
		return null
	var dir := flat / length
	var yaw := atan2(dir.x, dir.z)
	var mid := (from + to) * 0.5

	var root := Node3D.new()
	root.name = "Road"
	root.position = Vector3(mid.x, 0.0, mid.z)
	root.rotation.y = yaw
	parent.add_child(root)

	_box(root, Vector3(width, 0.08, length), Vector3(0, 0.04, 0), Palette.MONSOON_GREY.darkened(0.58), "Asphalt")

	var foot := float(opts.get("footpath", 3.0))
	if foot > 0.0:
		for side in [-1.0, 1.0]:
			_box(root, Vector3(0.3, 0.24, length), Vector3(side * (width * 0.5 + 0.15), 0.12, 0), Palette.WHITEWASH, "Kerb")
			_box(root, Vector3(foot, 0.18, length), Vector3(side * (width * 0.5 + 0.3 + foot * 0.5), 0.09, 0), Palette.DUST_OCHRE.darkened(0.28), "Footpath")

	if bool(opts.get("dashes", true)):
		var basis := Basis(Vector3.UP, yaw).scaled(Vector3(0.18, 0.02, 3.0))
		var z := -length * 0.5 + 3.0
		while z < length * 0.5 - 1.0:
			var world := Vector3(mid.x, 0.0, mid.z) + dir * z + Vector3(0, 0.09, 0)
			_dashes.append(Transform3D(basis, world))
			z += 8.0
	return root


## A closed ring road, drawn as straight chords.
static func ring_road(parent: Node3D, centre: Vector3, radius: float, width: float, segments: int, opts := {}) -> void:
	for i in segments:
		var a0 := TAU * float(i) / float(segments)
		var a1 := TAU * float(i + 1) / float(segments)
		var p0 := centre + Vector3(sin(a0) * radius, 0.0, cos(a0) * radius)
		var p1 := centre + Vector3(sin(a1) * radius, 0.0, cos(a1) * radius)
		road(parent, p0, p1, width, opts)


# --- buildings ---------------------------------------------------------------

## Places a row of kit buildings along one side of a road.
## `offset` is the distance from the road centreline to the building front.
static func building_row(parent: Node3D, batch: ModelBatch, rng: RandomNumberGenerator, from: Vector3, to: Vector3, side: float, opts := {}) -> int:
	var flat := Vector3(to.x - from.x, 0.0, to.z - from.z)
	var length := flat.length()
	if length < 6.0:
		return 0
	var dir := flat / length
	var right := Vector3(dir.z, 0.0, -dir.x)
	var offset := float(opts.get("offset", 12.0))
	var max_count := int(opts.get("max", 40))
	var deck := Deck.new(BUILDINGS, rng)
	var t := 0.0
	var placed := 0

	while t < length - 4.0 and placed < max_count:
		var id := deck.next()
		var size := ModelKit.bounds(id).size
		var frontage := maxf(size.z, 4.0)
		var depth := maxf(size.x, 4.0)
		if t + frontage > length:
			frontage = length - t
			if frontage < 4.0:
				break
		var pos := from + dir * (t + frontage * 0.5) + right * side * (offset + depth * 0.5)
		var yaw := atan2(-dir.x * side, -dir.z * side)
		var xform := _placed(id, pos, yaw)
		_add_box(xform * ModelKit.bounds(id))
		batch.add(id, xform)
		placed += 1
		t += frontage + rng.randf_range(0.4, 1.6)
	return placed


## A ring of buildings facing inward, used for the Connaught Place circle.
## `gaps` holds angles (radians) where a radial road passes, so no building
## sits on top of a connector.
static func building_ring(parent: Node3D, batch: ModelBatch, rng: RandomNumberGenerator, centre: Vector3, radius: float, count: int, gaps := []) -> int:
	var deck := Deck.new(BUILDINGS, rng)
	var placed := 0
	for i in count:
		var a := TAU * float(i) / float(count)
		if _near_angle(a, gaps, 0.16):
			continue
		var outward := Vector3(sin(a), 0.0, cos(a))
		var id := deck.next()
		var size := ModelKit.bounds(id).size
		var depth := maxf(size.x, 4.0)
		var pos := centre + outward * (radius + depth * 0.5)
		# The model front is +X at yaw 0; turn it to face the centre.
		var yaw := atan2(cos(a), -sin(a))
		var xform := _placed(id, pos, yaw)
		_add_box(xform * ModelKit.bounds(id))
		batch.add(id, xform)
		placed += 1
	return placed


# --- props and trees ---------------------------------------------------------

## Places props along one footpath of a road.
static func prop_row(parent: Node3D, batch: ModelBatch, rng: RandomNumberGenerator, from: Vector3, to: Vector3, side: float, spacing := 9.0, offset := 8.0) -> int:
	var flat := Vector3(to.x - from.x, 0.0, to.z - from.z)
	var length := flat.length()
	if length < 6.0:
		return 0
	var dir := flat / length
	var right := Vector3(dir.z, 0.0, -dir.x)
	var deck := Deck.new(PROPS, rng)
	var t := 2.0
	var placed := 0
	while t < length - 2.0:
		var id := deck.next()
		var size := ModelKit.bounds(id).size
		var half := maxf(size.x, size.z) * 0.5
		var pos := from + dir * t + right * side * (offset + half)
		var yaw := atan2(-dir.x * side, -dir.z * side) + rng.randf_range(-0.15, 0.15)
		var xform := _placed(id, pos, yaw)
		_add_box(xform * ModelKit.bounds(id))
		batch.add(id, xform)
		placed += 1
		t += spacing + rng.randf_range(-2.0, 3.0)
	return placed


## Scatters models over a rectangle, skipping `avoid` rectangles (roads, plazas).
static func scatter(parent: Node3D, batch: ModelBatch, rng: RandomNumberGenerator, area: Rect2, count: int, ids: Array, opts := {}) -> int:
	var avoid: Array = opts.get("avoid", [])
	var collide := bool(opts.get("collide", true))
	var scale_min := float(opts.get("scale_min", 1.0))
	var scale_max := float(opts.get("scale_max", 1.0))
	var placed := 0
	var tries := 0
	while placed < count and tries < count * 8:
		tries += 1
		var x := rng.randf_range(area.position.x, area.end.x)
		var z := rng.randf_range(area.position.y, area.end.y)
		var blocked := false
		for r in avoid:
			if (r as Rect2).has_point(Vector2(x, z)):
				blocked = true
				break
		if blocked:
			continue
		var id: String = ids[rng.randi() % ids.size()]
		var s := rng.randf_range(scale_min, scale_max)
		var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(s, s, s))
		var bounds := ModelKit.bounds(id)
		var centre := bounds.get_center()
		var offset := basis * Vector3(-centre.x, -bounds.position.y, -centre.z)
		var xform := Transform3D(basis, Vector3(x, Terrain.height_at(x, z), z) + offset)
		if collide:
			_add_box(xform * bounds)
		batch.add(id, xform)
		placed += 1
	return placed


## Street lamps along a road, with a real light on every third lamp.
static func lamp_row(parent: Node3D, rng: RandomNumberGenerator, from: Vector3, to: Vector3, side: float, spacing := 30.0) -> int:
	var flat := Vector3(to.x - from.x, 0.0, to.z - from.z)
	var length := flat.length()
	if length < 10.0:
		return 0
	var dir := flat / length
	var right := Vector3(dir.z, 0.0, -dir.x)
	var t := 6.0
	var i := 0
	while t < length - 4.0:
		var id: String = LAMPS[i % LAMPS.size()]
		var pos := from + dir * t + right * side * 10.0
		var yaw := atan2(-dir.x * side, -dir.z * side)
		var node := ModelKit.spawn(parent, id, _placed(id, pos, yaw))
		if node != null and i % 3 == 0:
			var lamp := OmniLight3D.new()
			lamp.position = Vector3(0, 5.0, 0)
			lamp.light_color = Color(1.0, 0.82, 0.55)
			lamp.light_energy = 1.1
			lamp.omni_range = 9.0
			lamp.shadow_enabled = false
			node.add_child(lamp)
		i += 1
		t += spacing
	return i


# --- helpers -----------------------------------------------------------------

static func _box(parent: Node3D, size: Vector3, pos: Vector3, colour: Color, node_name := "Box") -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.material_override = Palette.flat(colour)
	mesh_instance.position = pos
	mesh_instance.name = node_name
	parent.add_child(mesh_instance)
	return mesh_instance


static func _add_box(box: AABB) -> void:
	if _collider_root == null or not is_instance_valid(_collider_root):
		return
	if box.size.x < 0.1 or box.size.z < 0.1:
		return
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(maxf(box.size.x, 0.2), maxf(box.size.y, 0.2), maxf(box.size.z, 0.2))
	shape.shape = bs
	body.add_child(shape)
	body.position = box.get_center()
	_collider_root.add_child(body)


static func _near_angle(a: float, gaps: Array, tolerance: float) -> bool:
	for g in gaps:
		if absf(angle_difference(a, float(g))) < tolerance:
			return true
	return false


## Grounds a model on `pos` and centres it on its footprint.
static func _placed(id: String, pos: Vector3, yaw: float) -> Transform3D:
	var bounds := ModelKit.bounds(id)
	var basis := Basis(Vector3.UP, yaw)
	var centre := bounds.get_center()
	var offset := basis * Vector3(-centre.x, -bounds.position.y, -centre.z)
	return Transform3D(basis, pos + offset)
