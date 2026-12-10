class_name Terrain
extends RefCounted
## Delhi ground for the full map (docs/CITY_SPEC.md).
##
## One height function drives three things: the visible mesh, the physics
## collision and the walking player. That is the only way a hill, the river
## channel and the valley can agree — otherwise the walker floats over the
## Ridge or sinks into the Yamuna.
##
## Flat city plate at y = 0, with three shaped areas:
##   * Yamuna channel east of x = 772 (water plane at -2.4 m),
##   * Central Ridge forest hills in the south-centre (flat under the vista),
##   * Aravalli valley in the south-west corner.

const WORLD := Rect2(-850.0, -750.0, 1700.0, 1500.0)  # x, z, width, depth
const CELL := 10.0
const WATER_Y := -2.4
const RIVER_X := 772.0

## Flat plateau that holds India Gate and Parliament.
const VISTA := Rect2(-280.0, 290.0, 420.0, 250.0)
## Dry basin in the south-west, west of the highway.
const VALLEY := Rect2(-850.0, 380.0, 220.0, 370.0)


## Ground height in metres at a world position.
static func height_at(x: float, z: float) -> float:
	var h := 0.0

	# Yamuna: a 6 m channel, so the water plane sits below the bank.
	h -= 6.0 * smoothstep(RIVER_X, RIVER_X + 44.0, x)

	# Central Ridge: soft hills, flat on the spine road and under the vista.
	var ridge := smoothstep(250.0, 330.0, z) * (1.0 - smoothstep(300.0, 380.0, absf(x)))
	ridge *= smoothstep(14.0, 44.0, absf(x))
	ridge *= 1.0 - _mask(x, z, VISTA, 70.0)
	if ridge > 0.0:
		var wave := 0.5 + 0.5 * sin(x * 0.021) * cos(z * 0.017)
		h += ridge * (2.5 + 6.5 * wave)

	# Aravalli valley: a dry basin with a stream bed down the middle.
	var valley := _mask(x, z, VALLEY, 90.0)
	if valley > 0.0:
		var bed := 0.55 + 0.45 * sin(x * 0.013 + z * 0.011)
		h -= valley * (3.0 + 5.0 * bed)

	return h


static func is_water(x: float, _z: float) -> bool:
	return x > RIVER_X + 6.0


## District name for the HUD and for gang territory checks.
static func district_at(x: float, z: float) -> String:
	if x > RIVER_X:
		return "Yamuna"
	if x > 300.0:
		if z < -260.0:
			return "Chandni Chowk"
		if z < 200.0:
			return "ITO"
		return "Okhla"
	if x < -300.0:
		if z < -100.0:
			return "Karol Bagh"
		return "Dhaula Kuan"
	if z > 260.0:
		return "Central Ridge"
	return "Connaught Place"


## Builds the ground mesh, its collision and the river water.
static func build(parent: Node3D) -> Dictionary:
	var root := Node3D.new()
	root.name = "Terrain"
	parent.add_child(root)

	var cols := int(WORLD.size.x / CELL) + 1
	var rows := int(WORLD.size.y / CELL) + 1

	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()
	verts.resize(cols * rows)
	normals.resize(cols * rows)
	colours.resize(cols * rows)

	for r in rows:
		for c in cols:
			var x := WORLD.position.x + c * CELL
			var z := WORLD.position.y + r * CELL
			var y := height_at(x, z)
			var i := r * cols + c
			verts[i] = Vector3(x, y, z)
			var hl := height_at(x - CELL, z)
			var hr := height_at(x + CELL, z)
			var hd := height_at(x, z - CELL)
			var hu := height_at(x, z + CELL)
			normals[i] = Vector3(hl - hr, 2.0 * CELL, hd - hu).normalized()
			colours[i] = _colour_at(x, z, y)

	var indices := PackedInt32Array()
	indices.resize((cols - 1) * (rows - 1) * 6)
	var k := 0
	for r in rows - 1:
		for c in cols - 1:
			var a := r * cols + c
			var b := a + 1
			var d := a + cols
			var e := d + 1
			indices[k] = a
			indices[k + 1] = d
			indices[k + 2] = b
			indices[k + 3] = b
			indices[k + 4] = d
			indices[k + 5] = e
			k += 6

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_INDEX] = indices

	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)

	var mat := StandardMaterial3D.new()
	mat.resource_name = "terrain_ground"
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.95
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	# One huge mesh with explicit normals: no back-face culling, so a winding
	# mistake can never punch a hole in the ground.
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0, mat)

	var ground := MeshInstance3D.new()
	ground.name = "Ground"
	ground.mesh = mesh
	root.add_child(ground)

	_build_collision(root, cols, rows)
	_build_water(root)

	return {
		"vertices": verts.size(),
		"triangles": indices.size() / 3,
		"cols": cols,
		"rows": rows,
	}


static func _build_collision(root: Node3D, cols: int, rows: int) -> void:
	var data := PackedFloat32Array()
	data.resize(cols * rows)
	for r in rows:
		for c in cols:
			var x := WORLD.position.x + c * CELL
			var z := WORLD.position.y + r * CELL
			data[r * cols + c] = height_at(x, z)

	var shape := HeightMapShape3D.new()
	shape.map_width = cols
	shape.map_depth = rows
	shape.map_data = data

	var body := StaticBody3D.new()
	body.name = "TerrainBody"
	var col := CollisionShape3D.new()
	col.shape = shape
	body.add_child(col)
	# HeightMapShape3D samples are 1 m apart; scale makes them 10 m apart.
	body.scale = Vector3(CELL, 1.0, CELL)
	root.add_child(body)


static func _build_water(root: Node3D) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(140.0, WORLD.size.y)
	var water := MeshInstance3D.new()
	water.name = "Yamuna"
	water.mesh = plane
	water.position = Vector3(RIVER_X + 70.0, WATER_Y, 0.0)

	var mat := StandardMaterial3D.new()
	mat.resource_name = "yamuna_water"
	mat.albedo_color = Color(0.16, 0.30, 0.34, 0.88)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.12
	mat.metallic = 0.15
	mat.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	water.material_override = mat
	root.add_child(water)


static func _colour_at(x: float, z: float, y: float) -> Color:
	if x > RIVER_X - 4.0:
		return Color(0.34, 0.36, 0.30)
	if y < -1.2:
		return Color(0.30, 0.33, 0.27)
	if y > 1.2:
		# Ridge forest floor.
		return Palette.YAMUNA_GREEN.darkened(0.10)
	if y < -0.4:
		# Valley dry grass.
		return Color(0.44, 0.42, 0.30)
	return Palette.DUST_OCHRE.darkened(0.06)


## 1 inside the rect, fading to 0 over `feather` metres outside it.
static func _mask(x: float, z: float, rect: Rect2, feather: float) -> float:
	var dx := maxf(maxf(rect.position.x - x, x - rect.end.x), 0.0)
	var dz := maxf(maxf(rect.position.y - z, z - rect.end.y), 0.0)
	var d := sqrt(dx * dx + dz * dz)
	return 1.0 - smoothstep(0.0, feather, d)
