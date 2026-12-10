class_name Landmarks
extends RefCounted
## Delhi landmarks, built from primitives at real scale.
##
## No new art files: every landmark is boxes, cylinders and spheres with the
## shared Palette materials, so it costs a handful of draw calls and no licence
## (DD-011 gate). Shapes are recognisable, names are invented where they matter.
##
## Each builder adds a named Node3D under `parent` and returns it, so a test can
## find "IndiaGate", "Parliament", "PoliceStation" and so on.

const SANDSTONE := Color(0.62, 0.22, 0.15)
const CREAM := Color(0.86, 0.80, 0.68)
const OLIVE := Color(0.30, 0.34, 0.24)
const KHAKI := Color(0.62, 0.58, 0.44)
const GLASS := Color(0.24, 0.34, 0.44)


# --- India Gate --------------------------------------------------------------

static func india_gate(parent: Node3D, pos: Vector3) -> Node3D:
	var root := _pivot(parent, pos, 0.0, "IndiaGate")
	var stone := Color(0.80, 0.72, 0.58)

	_box(root, Vector3(34, 1.2, 16), Vector3(0, 0.6, 0), stone.darkened(0.12), "Plinth")
	for side in [-1.0, 1.0]:
		_box(root, Vector3(9, 40, 9), Vector3(side * 11.5, 20.0, 0), stone, "Pier")
		_box(root, Vector3(10.4, 1.0, 10.4), Vector3(side * 11.5, 40.4, 0), stone.darkened(0.10), "PierCap")
		_collider(root, Vector3(9, 40, 9), Vector3(side * 11.5, 20.0, 0))
	_box(root, Vector3(32, 6, 9), Vector3(0, 43, 0), stone, "Arch")
	_box(root, Vector3(36, 1.4, 11), Vector3(0, 46.6, 0), stone.darkened(0.08), "Cornice")
	_box(root, Vector3(30, 1.0, 9.4), Vector3(0, 39.0, 0), Palette.WHITEWASH, "Inscription")
	for side in [-1.0, 1.0]:
		_cyl(root, 2.2, 3.0, Vector3(side * 14.0, 48.6, 0), stone, "ChhatriDrum", 12)
		_sphere(root, 2.6, Vector3(side * 14.0, 50.6, 0), stone, "ChhatriDome", 0.8)
	_cyl(root, 0.18, 8.0, Vector3(0, 51.0, 0), Palette.WHITEWASH, "FlagPole", 8)
	_box(root, Vector3(3.2, 1.8, 0.1), Vector3(1.7, 54.2, 0), Color(0.95, 0.45, 0.12), "Flag")
	return root


# --- Parliament --------------------------------------------------------------

static func parliament(parent: Node3D, pos: Vector3) -> Node3D:
	var root := _pivot(parent, pos, 0.0, "Parliament")
	var stone := CREAM

	_cyl(root, 54.0, 2.0, Vector3(0, 1.0, 0), stone.darkened(0.10), "Plinth", 40)
	_cyl(root, 46.0, 1.2, Vector3(0, 2.6, 0), stone, "Floor", 40)
	_collider(root, Vector3(92, 2.0, 92), Vector3(0, 1.0, 0))

	for i in 36:
		var a := TAU * float(i) / 36.0
		var p := Vector3(sin(a) * 44.0, 8.0, cos(a) * 44.0)
		_cyl(root, 0.9, 11.0, p, stone.lightened(0.04), "Column", 10)
		var beam := _box(root, Vector3(8.2, 1.6, 2.2), Vector3(sin(a) * 44.0, 14.2, cos(a) * 44.0), stone, "Entablature")
		beam.rotation.y = a

	_cyl(root, 20.0, 8.0, Vector3(0, 19.0, 0), stone, "Drum", 32)
	_sphere(root, 22.0, Vector3(0, 27.0, 0), Palette.WHITEWASH, "Dome", 0.9)
	_cyl(root, 1.2, 6.0, Vector3(0, 46.0, 0), Palette.WHITEWASH, "Finial", 10)
	_sphere(root, 1.8, Vector3(0, 49.5, 0), Palette.MARIGOLD_NEON, "FinialTip", 1.0)
	return root


# --- Red Fort ----------------------------------------------------------------

static func red_fort(parent: Node3D, pos: Vector3) -> Node3D:
	var root := _pivot(parent, pos, 0.0, "RedFort")
	var red := SANDSTONE

	_box(root, Vector3(240, 22, 6), Vector3(0, 11, 0), red, "Wall")
	_collider(root, Vector3(240, 22, 6), Vector3(0, 11, 0))
	for i in 40:
		var x := -117.0 + i * 6.0
		_box(root, Vector3(2.4, 2.0, 6.4), Vector3(x, 23.0, 0), red.darkened(0.08), "Merlon")

	for side in [-1.0, 1.0]:
		_box(root, Vector3(12, 28, 12), Vector3(side * 12.0, 14.0, 0), red.lightened(0.04), "GateTower")
		_collider(root, Vector3(12, 28, 12), Vector3(side * 12.0, 14.0, 0))
		_cyl(root, 4.0, 3.0, Vector3(side * 12.0, 29.5, 0), Palette.WHITEWASH, "TowerDome", 12)

	_box(root, Vector3(14, 12, 8), Vector3(0, 20, 0), red, "GateArch")
	_box(root, Vector3(8, 9, 1.0), Vector3(0, 4.5, -3.2), Color(0.20, 0.12, 0.08), "GateDoor")
	_cyl(root, 0.2, 10.0, Vector3(0, 34.0, 0), Palette.WHITEWASH, "FlagPole", 8)
	_box(root, Vector3(4.0, 2.4, 0.1), Vector3(2.1, 37.6, 0), Color(0.95, 0.45, 0.12), "Flag")
	return root


# --- Humayun's Tomb ----------------------------------------------------------

static func humayuns_tomb(parent: Node3D, pos: Vector3) -> Node3D:
	var root := _pivot(parent, pos, 0.0, "HumayunsTomb")
	var white := Palette.WHITEWASH

	_box(root, Vector3(44, 10, 44), Vector3(0, 5, 0), SANDSTONE, "Plinth")
	_collider(root, Vector3(44, 10, 44), Vector3(0, 5, 0))
	_box(root, Vector3(26, 10, 26), Vector3(0, 15, 0), white, "Building")
	_cyl(root, 12.0, 4.0, Vector3(0, 22, 0), white, "Drum", 24)
	_sphere(root, 13.0, Vector3(0, 26, 0), white, "Dome", 1.0)
	_cyl(root, 0.6, 4.0, Vector3(0, 38, 0), Palette.MARIGOLD_NEON, "Finial", 8)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_cyl(root, 2.0, 3.0, Vector3(sx * 16.0, 12.0, sz * 16.0), white, "Chhatri", 10)
			_sphere(root, 2.2, Vector3(sx * 16.0, 14.5, sz * 16.0), white, "ChhatriDome", 0.8)
	return root


# --- Police station ----------------------------------------------------------

static func police_station(parent: Node3D, pos: Vector3, yaw := 0.0) -> Node3D:
	var root := _pivot(parent, pos, yaw, "PoliceStation")
	var wall := Color(0.86, 0.84, 0.78)
	var blue := Color(0.16, 0.28, 0.52)

	_box(root, Vector3(30, 9, 16), Vector3(0, 4.5, 0), wall, "Building")
	_collider(root, Vector3(30, 9, 16), Vector3(0, 4.5, 0))
	_box(root, Vector3(30.4, 1.0, 16.4), Vector3(0, 9.4, 0), blue, "RoofBand")
	_box(root, Vector3(30.4, 1.2, 16.4), Vector3(0, 1.4, 0), blue.darkened(0.1), "PlinthBand")
	for i in 6:
		var x := -12.0 + i * 4.8
		_box(root, Vector3(2.4, 2.0, 0.2), Vector3(x, 5.6, -8.1), Color(0.30, 0.42, 0.52), "Window")

	_box(root, Vector3(10, 2.4, 0.3), Vector3(0, 8.2, -8.05), blue, "SignBoard")
	var sign := Label3D.new()
	sign.name = "ThanaSign"
	sign.text = "THANA"
	sign.font_size = 96
	sign.pixel_size = 0.012
	sign.modulate = Palette.WHITEWASH
	sign.position = Vector3(0, 8.2, -8.25)
	sign.rotation.y = PI
	root.add_child(sign)

	_cyl(root, 0.15, 12.0, Vector3(-13.0, 6.0, -6.0), Palette.WHITEWASH, "FlagPole", 8)
	_box(root, Vector3(2.4, 0.8, 0.1), Vector3(-11.8, 11.4, -6.0), Color(0.95, 0.45, 0.12), "Saffron")
	_box(root, Vector3(2.4, 0.8, 0.1), Vector3(-11.8, 10.6, -6.0), Palette.WHITEWASH, "White")
	_box(root, Vector3(2.4, 0.8, 0.1), Vector3(-11.8, 9.8, -6.0), Color(0.12, 0.42, 0.22), "Green")

	var beacon := _box(root, Vector3(0.6, 0.6, 0.6), Vector3(0, 10.2, -7.0), Color(0.25, 0.45, 1.0), "Beacon")
	beacon.material_override = Palette.emissive(Color(0.25, 0.45, 1.0), 3.0)

	for i in 4:
		ModelKit.spawn(root, "police-barricade-0bbf37", Transform3D(Basis(Vector3.UP, 0.0), Vector3(-9.0 + i * 6.0, 0.0, -12.0)))
	for i in 2:
		ModelKit.spawn(root, "police-cruiser-a2d25e", Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-18.0 + i * 7.0, 0.0, -14.0)))
	return root


# --- Military base -----------------------------------------------------------

static func military_base(parent: Node3D, pos: Vector3) -> Node3D:
	var root := _pivot(parent, pos, 0.0, "MilitaryBase")
	var half := Vector2(80.0, 60.0)

	# Perimeter wall, 4 m high.
	_box(root, Vector3(half.x * 2.0, 4.0, 1.2), Vector3(0, 2.0, -half.y), OLIVE, "WallN")
	_box(root, Vector3(half.x * 2.0, 4.0, 1.2), Vector3(0, 2.0, half.y), OLIVE, "WallS")
	_box(root, Vector3(1.2, 4.0, half.y * 2.0), Vector3(-half.x, 2.0, 0), OLIVE, "WallW")
	_box(root, Vector3(1.2, 4.0, half.y * 2.0), Vector3(half.x, 2.0, 0), OLIVE, "WallE")
	_collider(root, Vector3(half.x * 2.0, 4.0, 1.2), Vector3(0, 2.0, -half.y))
	_collider(root, Vector3(half.x * 2.0, 4.0, 1.2), Vector3(0, 2.0, half.y))
	_collider(root, Vector3(1.2, 4.0, half.y * 2.0), Vector3(-half.x, 2.0, 0))
	_collider(root, Vector3(1.2, 4.0, half.y * 2.0), Vector3(half.x, 2.0, 0))

	# Gate on the north wall.
	_box(root, Vector3(18, 7, 3), Vector3(0, 3.5, -half.y), KHAKI, "Gate")
	_box(root, Vector3(4, 9, 4), Vector3(-10.0, 4.5, -half.y), OLIVE, "GatePostL")
	_box(root, Vector3(4, 9, 4), Vector3(10.0, 4.5, -half.y), OLIVE, "GatePostR")

	# Watchtowers on the four corners.
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var p := Vector3(sx * (half.x - 4.0), 0.0, sz * (half.y - 4.0))
			_box(root, Vector3(4, 10, 4), p + Vector3(0, 5, 0), OLIVE, "Tower")
			_box(root, Vector3(5.4, 1.0, 5.4), p + Vector3(0, 10.6, 0), KHAKI, "TowerRoof")
			_collider(root, Vector3(4, 10, 4), p + Vector3(0, 5, 0))

	# Barracks rows.
	for i in 3:
		var p := Vector3(-30.0, 2.5, -20.0 + i * 22.0)
		_box(root, Vector3(34, 5, 10), p, KHAKI, "Barracks")
		_box(root, Vector3(35, 0.8, 11), p + Vector3(0, 2.9, 0), OLIVE.darkened(0.1), "BarracksRoof")
		_collider(root, Vector3(34, 5, 10), p)

	# Parade ground and helipad.
	_box(root, Vector3(60, 0.1, 40), Vector3(20, 0.05, 10), KHAKI.darkened(0.08), "Parade")
	_cyl(root, 10.0, 0.12, Vector3(40, 0.06, 20), Color(0.22, 0.24, 0.20), "Helipad", 24)
	_box(root, Vector3(6, 0.14, 1.2), Vector3(40, 0.08, 20), Palette.WHITEWASH, "HelipadH1")
	_box(root, Vector3(1.2, 0.14, 6), Vector3(37.5, 0.08, 20), Palette.WHITEWASH, "HelipadH2")
	_box(root, Vector3(1.2, 0.14, 6), Vector3(42.5, 0.08, 20), Palette.WHITEWASH, "HelipadH3")

	for i in 4:
		ModelKit.spawn(root, "pickup-truck-70s-8c0080", Transform3D(Basis(Vector3.UP, 0.0), Vector3(-10.0 + i * 8.0, 0.0, 40.0)))

	_cyl(root, 0.2, 14.0, Vector3(0, 7.0, -half.y + 8.0), Palette.WHITEWASH, "FlagPole", 8)
	_box(root, Vector3(3.0, 1.0, 0.1), Vector3(1.5, 13.2, -half.y + 8.0), Color(0.95, 0.45, 0.12), "Flag1")
	_box(root, Vector3(3.0, 1.0, 0.1), Vector3(1.5, 12.2, -half.y + 8.0), Palette.WHITEWASH, "Flag2")
	_box(root, Vector3(3.0, 1.0, 0.1), Vector3(1.5, 11.2, -half.y + 8.0), Color(0.12, 0.42, 0.22), "Flag3")
	return root


# --- Offices -----------------------------------------------------------------

static func office_block(parent: Node3D, pos: Vector3) -> Node3D:
	var root := _pivot(parent, pos, 0.0, "OfficeBlock")
	var concrete := Color(0.72, 0.72, 0.70)
	var towers := [
		{"size": Vector3(20, 46, 20), "pos": Vector3(-26, 23, 0)},
		{"size": Vector3(16, 62, 16), "pos": Vector3(0, 31, 6)},
		{"size": Vector3(22, 34, 22), "pos": Vector3(28, 17, -4)},
	]
	for t in towers:
		var size: Vector3 = t["size"]
		var p: Vector3 = t["pos"]
		_box(root, size, p, concrete, "Tower")
		_collider(root, size, p)
		var bands := int(size.y / 4.0)
		for i in bands:
			var y := p.y - size.y * 0.5 + 2.0 + i * 4.0
			_box(root, Vector3(size.x + 0.3, 1.6, size.z + 0.3), Vector3(p.x, y, p.z), GLASS, "Glass")
	return root


# --- Roads over and under ----------------------------------------------------

static func flyover(parent: Node3D, from: Vector3, to: Vector3, height: float) -> Node3D:
	var flat := Vector3(to.x - from.x, 0.0, to.z - from.z)
	var length := flat.length()
	if length < 10.0:
		return null
	var dir := flat / length
	var yaw := atan2(dir.x, dir.z)
	var root := _pivot(parent, (from + to) * 0.5, yaw, "Flyover")
	var deck := Color(0.42, 0.44, 0.46)

	_box(root, Vector3(16, 0.9, length), Vector3(0, height, 0), deck, "Deck")
	_collider(root, Vector3(16, 0.9, length), Vector3(0, height, 0))
	for side in [-1.0, 1.0]:
		_box(root, Vector3(0.4, 1.2, length), Vector3(side * 8.0, height + 1.0, 0), Palette.WHITEWASH, "Rail")

	var pillars := maxi(int(length / 22.0), 1)
	for i in pillars + 1:
		var z := -length * 0.5 + i * (length / float(pillars))
		_cyl(root, 1.1, height, Vector3(0, height * 0.5, z), deck.darkened(0.1), "Pillar", 10)

	# Sloped ramps at both ends, so a car can drive up and down.
	var ramp_len := 26.0
	var slope := atan2(height, ramp_len)
	for side in [-1.0, 1.0]:
		var ramp := _box(root, Vector3(16, 0.9, ramp_len), Vector3(0, height * 0.5, side * (length * 0.5 + ramp_len * 0.5 - 1.0)), deck, "Ramp")
		ramp.rotation.x = side * slope
		_collider(root, Vector3(16, 0.9, ramp_len), ramp.position, Basis(Vector3.RIGHT, side * slope))
	return root


static func bridge(parent: Node3D, z: float) -> Node3D:
	var root := _pivot(parent, Vector3(810, 0, z), 0.0, "Bridge")
	var deck := Color(0.46, 0.46, 0.44)

	_box(root, Vector3(150, 1.2, 16), Vector3(0, 1.4, 0), deck, "Deck")
	_collider(root, Vector3(150, 1.2, 16), Vector3(0, 1.4, 0))
	for side in [-1.0, 1.0]:
		_box(root, Vector3(150, 1.0, 0.4), Vector3(0, 2.5, side * 8.0), Palette.WHITEWASH, "Rail")
	for i in 3:
		_cyl(root, 2.2, 8.0, Vector3(-40.0 + i * 40.0, -2.0, 0), deck.darkened(0.15), "Pier", 12)
	return root


static func highway_sign(parent: Node3D, pos: Vector3, text: String) -> Node3D:
	var root := _pivot(parent, pos, 0.0, "HighwaySign")
	_cyl(root, 0.16, 7.0, Vector3(0, 3.5, 0), Palette.MONSOON_GREY, "Pole", 8)
	_box(root, Vector3(9.0, 2.6, 0.2), Vector3(0, 7.0, 0), Color(0.10, 0.34, 0.20), "Board")
	var label := Label3D.new()
	label.text = text
	label.font_size = 64
	label.pixel_size = 0.010
	label.modulate = Palette.WHITEWASH
	label.position = Vector3(0, 7.0, -0.15)
	label.rotation.y = PI
	root.add_child(label)
	return root


# --- Connaught Place colonnade ----------------------------------------------

static func connaught_colonnade(parent: Node3D, centre: Vector3, radius: float, count: int) -> Node3D:
	var root := _pivot(parent, centre, 0.0, "CPColonnade")
	var white := Palette.WHITEWASH
	for i in count:
		var a := TAU * float(i) / float(count)
		var p := Vector3(sin(a) * radius, 0.0, cos(a) * radius)
		_cyl(root, 0.55, 7.0, p + Vector3(0, 3.5, 0), white, "Column", 8)
		var beam := _box(root, Vector3(6.0, 1.0, 1.6), p + Vector3(0, 7.4, 0), white, "Beam")
		beam.rotation.y = a
	return root


# --- helpers -----------------------------------------------------------------

static func _pivot(parent: Node3D, pos: Vector3, yaw: float, node_name: String) -> Node3D:
	var root := Node3D.new()
	root.name = node_name
	root.position = pos
	root.rotation.y = yaw
	# force_readable_name: a second "Bridge" or "PoliceStation" becomes
	# "Bridge2", not an anonymous "@Node3D@1650" that no test can find.
	parent.add_child(root, true)
	return root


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


static func _cyl(parent: Node3D, radius: float, height: float, pos: Vector3, colour: Color, node_name := "Cyl", segments := 16) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = segments
	mesh.rings = 1
	mesh_instance.mesh = mesh
	mesh_instance.material_override = Palette.flat(colour)
	mesh_instance.position = pos
	mesh_instance.name = node_name
	parent.add_child(mesh_instance)
	return mesh_instance


static func _sphere(parent: Node3D, radius: float, pos: Vector3, colour: Color, node_name := "Sphere", squash := 1.0) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0 * squash
	mesh.radial_segments = 20
	mesh.rings = 10
	mesh_instance.mesh = mesh
	mesh_instance.material_override = Palette.flat(colour)
	mesh_instance.position = pos
	mesh_instance.name = node_name
	parent.add_child(mesh_instance)
	return mesh_instance


static func _collider(parent: Node3D, size: Vector3, pos: Vector3, basis := Basis.IDENTITY) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.transform = Transform3D(basis, pos)
	parent.add_child(body)
