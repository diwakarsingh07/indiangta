class_name CarModel
extends Node3D
## Procedural high-detail car body, built from primitives at real-world scale.
##
## Six original body classes (muscle, hyper, sedan, SUV, hatch, pickup) — no
## real brand shapes or badges (DD-011 licence gate). Each body has separate
## front doors on real hinges, glass, lights, grille, mirrors, arches, trim and
## class-specific kit (spoiler, roof rails, bed, splitter).
##
## The model is visual only. Vehicle (scripts/gameplay/vehicle.gd) owns the
## physics wheels and drives `doors` and the brake material.

const SPECS := {
	"muscle": {
		"length": 4.78, "width": 1.92, "height": 1.30,
		"wheelbase": 2.74, "track": 1.60, "wheel_radius": 0.34,
		"mass": 1520.0, "torque": 520.0, "top_speed": 54.0, "drive": "rwd",
	},
	"hyper": {
		"length": 4.56, "width": 2.00, "height": 1.14,
		"wheelbase": 2.72, "track": 1.68, "wheel_radius": 0.35,
		"mass": 1420.0, "torque": 900.0, "top_speed": 78.0, "drive": "awd",
	},
	"sedan": {
		"length": 4.72, "width": 1.86, "height": 1.44,
		"wheelbase": 2.86, "track": 1.58, "wheel_radius": 0.34,
		"mass": 1560.0, "torque": 400.0, "top_speed": 50.0, "drive": "awd",
	},
	"suv": {
		"length": 4.88, "width": 1.96, "height": 1.94,
		"wheelbase": 2.90, "track": 1.66, "wheel_radius": 0.40,
		"mass": 2240.0, "torque": 620.0, "top_speed": 46.0, "drive": "awd",
	},
	"hatch": {
		"length": 3.98, "width": 1.76, "height": 1.50,
		"wheelbase": 2.52, "track": 1.50, "wheel_radius": 0.31,
		"mass": 1120.0, "torque": 190.0, "top_speed": 40.0, "drive": "fwd",
	},
	"pickup": {
		"length": 5.32, "width": 1.96, "height": 1.86,
		"wheelbase": 3.20, "track": 1.66, "wheel_radius": 0.38,
		"mass": 1980.0, "torque": 460.0, "top_speed": 44.0, "drive": "rwd",
	},
}

static var _mat_cache: Dictionary = {}

var spec: Dictionary = {}
var paint := Color(0.70, 0.07, 0.07)
var body: Node3D
## [{pivot: Node3D, open_angle: float, side: float}]
var doors: Array[Dictionary] = []
var brake_material: StandardMaterial3D
var head_material: StandardMaterial3D

## Parts are collected first and merged into one mesh per material, so a whole
## car body costs ~6 draw calls instead of ~60.
var _parts: Array[Dictionary] = []


static func build(spec_id: String, colour: Color) -> CarModel:
	var model := CarModel.new()
	model.name = "CarModel_%s" % spec_id
	model.spec = (SPECS.get(spec_id, SPECS["sedan"]) as Dictionary).duplicate()
	model.paint = colour
	model._build()
	return model


## One visual wheel (tyre, rim, spokes, disc). The caller spins the parent.
static func wheel_mesh(radius: float) -> Node3D:
	var root := Node3D.new()
	root.name = "Wheel"

	# Three merged groups: rubber + disc, alloy rim + spokes, chrome hub.
	var tyre_parts: Array = []
	var tyre_mesh := CylinderMesh.new()
	tyre_mesh.top_radius = radius
	tyre_mesh.bottom_radius = radius
	tyre_mesh.height = radius * 0.72
	tyre_mesh.radial_segments = 18
	tyre_mesh.rings = 1
	tyre_parts.append([tyre_mesh, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3.ZERO)])
	var disc_mesh := CylinderMesh.new()
	disc_mesh.top_radius = radius * 0.50
	disc_mesh.bottom_radius = radius * 0.50
	disc_mesh.height = radius * 0.86
	disc_mesh.radial_segments = 12
	tyre_parts.append([disc_mesh, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3.ZERO)])
	root.add_child(_merge(tyre_parts, _mat("tyre")))

	var rim_parts: Array = []
	var rim_mesh := CylinderMesh.new()
	rim_mesh.top_radius = radius * 0.62
	rim_mesh.bottom_radius = radius * 0.62
	rim_mesh.height = radius * 0.76
	rim_mesh.radial_segments = 14
	rim_parts.append([rim_mesh, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3.ZERO)])
	for i in 5:
		var sb := BoxMesh.new()
		sb.size = Vector3(radius * 0.80, radius * 1.02, radius * 0.10)
		rim_parts.append([sb, Transform3D(Basis(Vector3.RIGHT, float(i) * TAU / 5.0), Vector3.ZERO)])
	root.add_child(_merge(rim_parts, _mat("rim")))

	var hub_parts: Array = []
	var hub_mesh := CylinderMesh.new()
	hub_mesh.top_radius = radius * 0.20
	hub_mesh.bottom_radius = radius * 0.20
	hub_mesh.height = radius * 0.82
	hub_mesh.radial_segments = 10
	hub_parts.append([hub_mesh, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3.ZERO)])
	root.add_child(_merge(hub_parts, _mat("chrome")))
	return root


func _build() -> void:
	var L: float = spec["length"]
	var W: float = spec["width"]
	var H: float = spec["height"]
	var WB: float = spec["wheelbase"]
	var T: float = spec["track"]
	var R: float = spec["wheel_radius"]

	var floor_y := R * 0.52
	var belt_y := floor_y + H * 0.44
	var roof_y := floor_y + H * 0.94

	body = Node3D.new()
	body.name = "Body"
	add_child(body)

	var paint_mat := _mat("paint", paint)
	var dark := _mat("dark")
	var chrome := _mat("chrome")
	var glass := _mat("glass")
	brake_material = _mat("tail").duplicate()
	head_material = _mat("head")

	# --- main hull ---------------------------------------------------------
	_box(Vector3(W * 0.90, H * 0.40, L * 0.94), Vector3(0, floor_y + H * 0.20, 0), paint_mat)
	# Rocker / side skirt.
	_box(Vector3(W * 0.94, H * 0.09, L * 0.62), Vector3(0, floor_y + H * 0.03, 0), dark)
	# Dark cabin tub, visible through an open door.
	_box(Vector3(W * 0.80, H * 0.30, L * 0.42), Vector3(0, belt_y + H * 0.02, L * 0.02), _mat("interior"))

	# Hood and boot decks.
	var hood_len := L * (0.30 if spec["drive"] != "fwd" else 0.24)
	_box(Vector3(W * 0.86, H * 0.10, hood_len), Vector3(0, belt_y - H * 0.01, -L * 0.5 + hood_len * 0.5 + L * 0.03), paint_mat)
	if spec["drive"] != "fwd" or spec["length"] > 4.2:
		_box(Vector3(W * 0.86, H * 0.10, L * 0.20), Vector3(0, belt_y - H * 0.01, L * 0.37), paint_mat)

	# Cabin: roof, windscreen, backlight, side glass, pillars.
	var roof_len := L * (0.30 if spec["drive"] != "fwd" else 0.34)
	var roof_z := L * 0.02
	_box(Vector3(W * 0.74, H * 0.07, roof_len), Vector3(0, roof_y, roof_z), paint_mat)
	_box(Vector3(W * 0.72, H * 0.36, 0.05), Vector3(0, (belt_y + roof_y) * 0.5, roof_z - roof_len * 0.5 - 0.02), glass, Vector3(0.62, 0, 0))
	_box(Vector3(W * 0.70, H * 0.30, 0.05), Vector3(0, (belt_y + roof_y) * 0.5, roof_z + roof_len * 0.5 + 0.02), glass, Vector3(-0.55, 0, 0))
	for side in [-1.0, 1.0]:
		_box(Vector3(0.05, H * 0.20, roof_len * 0.86), Vector3(side * W * 0.365, roof_y - H * 0.12, roof_z), glass)
		# A / B / C pillars.
		_box(Vector3(0.07, H * 0.34, 0.07), Vector3(side * W * 0.355, (belt_y + roof_y) * 0.5, roof_z - roof_len * 0.5), paint_mat, Vector3(0.62, 0, 0))
		_box(Vector3(0.07, H * 0.30, 0.07), Vector3(side * W * 0.355, (belt_y + roof_y) * 0.5, roof_z), paint_mat)
		_box(Vector3(0.07, H * 0.28, 0.07), Vector3(side * W * 0.355, (belt_y + roof_y) * 0.5, roof_z + roof_len * 0.5), paint_mat, Vector3(-0.55, 0, 0))

	# --- front and rear ends ----------------------------------------------
	_box(Vector3(W * 0.96, H * 0.16, 0.20), Vector3(0, floor_y + H * 0.12, -L * 0.48), paint_mat)
	_box(Vector3(W * 0.96, H * 0.16, 0.20), Vector3(0, floor_y + H * 0.12, L * 0.48), paint_mat)
	_box(Vector3(W * 0.44, H * 0.13, 0.07), Vector3(0, belt_y - H * 0.08, -L * 0.485), dark)
	for i in 3:
		_box(Vector3(W * 0.40, 0.018, 0.02), Vector3(0, belt_y - H * 0.11 + i * H * 0.035, -L * 0.49), chrome)
	_box(Vector3(W * 0.30, H * 0.05, 0.05), Vector3(0, floor_y + H * 0.02, -L * 0.49), _mat("plate"))

	# Headlights: two per side on the wide cars, one on the small ones.
	var lamp_w := W * (0.15 if spec["length"] > 4.2 else 0.18)
	for side in [-1.0, 1.0]:
		_box(Vector3(lamp_w, H * 0.075, 0.06), Vector3(side * W * 0.30, belt_y - H * 0.05, -L * 0.487), head_material)
		_box(Vector3(lamp_w * 0.92, H * 0.065, 0.06), Vector3(side * W * 0.30, belt_y - H * 0.02, L * 0.487), brake_material)
		# Mirrors on a short stalk.
		_box(Vector3(0.05, 0.04, 0.10), Vector3(side * W * 0.47, belt_y + H * 0.05, -L * 0.10), dark)
		_box(Vector3(0.16, 0.09, 0.07), Vector3(side * W * 0.53, belt_y + H * 0.06, -L * 0.10), paint_mat)

	# Wheel arches and side trim.
	for side in [-1.0, 1.0]:
		for z in [-WB * 0.5, WB * 0.5]:
			_box(Vector3(0.07, R * 1.05, R * 2.30), Vector3(side * W * 0.455, R * 0.98, z), dark)
		_box(Vector3(0.04, 0.035, L * 0.52), Vector3(side * W * 0.465, belt_y - H * 0.16, 0), chrome)

	# Exhaust tips.
	for side in [-1.0, 1.0]:
		_cyl(Vector3(0.055, 0.16, 0.055), Vector3(side * W * 0.28, floor_y + H * 0.02, L * 0.49), chrome, Vector3(PI * 0.5, 0, 0))

	_build_doors(W, H, L, belt_y, paint_mat, glass, dark)
	_build_class_kit(L, W, H, WB, R, belt_y, roof_y, paint_mat, dark, chrome)
	_flush_parts()


func _build_doors(W: float, H: float, L: float, belt_y: float, paint_mat: Material, glass: Material, dark: Material) -> void:
	for side in [-1.0, 1.0]:
		var pivot := Node3D.new()
		pivot.name = "Door%s" % ("L" if side < 0.0 else "R")
		pivot.position = Vector3(side * W * 0.455, belt_y - H * 0.02, -L * 0.09)
		body.add_child(pivot)

		# Panel hangs behind the hinge (+Z) so the door swings out and back.
		_box(Vector3(0.06, H * 0.30, L * 0.27), Vector3(0, -H * 0.07, L * 0.135), paint_mat, Vector3.ZERO, pivot)
		_box(Vector3(0.045, H * 0.17, L * 0.24), Vector3(0, H * 0.13, L * 0.13), glass, Vector3.ZERO, pivot)
		_box(Vector3(0.05, H * 0.03, L * 0.24), Vector3(0, H * 0.045, L * 0.13), paint_mat, Vector3.ZERO, pivot)
		_box(Vector3(0.07, 0.035, 0.14), Vector3(0, -H * 0.02, L * 0.20), _mat("chrome"), Vector3.ZERO, pivot)
		_box(Vector3(0.05, H * 0.02, L * 0.26), Vector3(0, -H * 0.22, L * 0.13), dark, Vector3.ZERO, pivot)

		doors.append({
			"pivot": pivot,
			"open_angle": side * 1.08,
			"side": side,
		})


func _build_class_kit(L: float, W: float, H: float, WB: float, R: float, belt_y: float, roof_y: float, paint_mat: Material, dark: Material, chrome: Material) -> void:
	match _class_id():
		"muscle":
			# Hood scoop, ducktail spoiler, twin racing stripes.
			_box(Vector3(W * 0.30, H * 0.07, L * 0.12), Vector3(0, belt_y + H * 0.04, -L * 0.26), dark)
			_box(Vector3(W * 0.86, H * 0.035, L * 0.10), Vector3(0, belt_y + H * 0.06, L * 0.42), paint_mat)
			for side in [-1.0, 1.0]:
				_box(Vector3(W * 0.09, 0.012, L * 0.86), Vector3(side * W * 0.12, belt_y + H * 0.055, 0), _mat("plate"))
		"hyper":
			# Splitter, side intakes, big wing on two struts, quad pipes.
			_box(Vector3(W * 0.98, H * 0.035, 0.26), Vector3(0, R * 0.30, -L * 0.50), dark)
			for side in [-1.0, 1.0]:
				_box(Vector3(0.10, H * 0.16, L * 0.16), Vector3(side * W * 0.47, belt_y - H * 0.10, L * 0.10), dark)
				_box(Vector3(0.06, H * 0.22, 0.06), Vector3(side * W * 0.30, roof_y - H * 0.02, L * 0.40), dark)
			_box(Vector3(W * 0.92, H * 0.035, 0.34), Vector3(0, roof_y + H * 0.02, L * 0.42), paint_mat)
			for side in [-1.0, 1.0]:
				_cyl(Vector3(0.05, 0.16, 0.05), Vector3(side * W * 0.20, R * 0.42, L * 0.50), chrome, Vector3(PI * 0.5, 0, 0))
				_cyl(Vector3(0.05, 0.16, 0.05), Vector3(side * W * 0.30, R * 0.42, L * 0.50), chrome, Vector3(PI * 0.5, 0, 0))
		"sedan":
			# Twin-kidney style grille (original shape), chrome window trim.
			for side in [-1.0, 1.0]:
				_box(Vector3(W * 0.15, H * 0.11, 0.05), Vector3(side * W * 0.09, belt_y - H * 0.08, -L * 0.492), chrome)
				_box(Vector3(W * 0.12, H * 0.09, 0.06), Vector3(side * W * 0.09, belt_y - H * 0.08, -L * 0.494), dark)
			_box(Vector3(W * 0.70, 0.02, 0.02), Vector3(0, belt_y + H * 0.02, -L * 0.30), chrome)
		"suv":
			# Roof rails, side steps, spare wheel on the tailgate, boxy arches.
			for side in [-1.0, 1.0]:
				_box(Vector3(0.06, 0.06, L * 0.62), Vector3(side * W * 0.30, roof_y + H * 0.05, 0), chrome)
				_box(Vector3(0.16, 0.05, L * 0.34), Vector3(side * W * 0.50, R * 0.42, 0), dark)
			_cyl(Vector3(R * 0.72, 0.16, R * 0.72), Vector3(0, belt_y - H * 0.02, L * 0.52), _mat("tyre"), Vector3(PI * 0.5, 0, 0))
			_cyl(Vector3(R * 0.42, 0.18, R * 0.42), Vector3(0, belt_y - H * 0.02, L * 0.53), _mat("rim"), Vector3(PI * 0.5, 0, 0))
		"hatch":
			# Roof spoiler over the short tail.
			_box(Vector3(W * 0.72, H * 0.04, 0.16), Vector3(0, roof_y + H * 0.03, L * 0.30), paint_mat)
		"pickup":
			# Open bed with side walls and a tailgate.
			_box(Vector3(W * 0.86, 0.06, L * 0.34), Vector3(0, belt_y - H * 0.02, L * 0.30), dark)
			for side in [-1.0, 1.0]:
				_box(Vector3(0.07, H * 0.16, L * 0.34), Vector3(side * W * 0.43, belt_y + H * 0.06, L * 0.30), paint_mat)
			_box(Vector3(W * 0.86, H * 0.16, 0.07), Vector3(0, belt_y + H * 0.06, L * 0.47), paint_mat)


func _class_id() -> String:
	for id in SPECS:
		if SPECS[id] == spec:
			return id
	# spec is a duplicate, so match on the numbers instead.
	for id in SPECS:
		var s: Dictionary = SPECS[id]
		if is_equal_approx(float(s["length"]), float(spec["length"])) and is_equal_approx(float(s["wheelbase"]), float(spec["wheelbase"])):
			return id
	return "sedan"


# --- helpers ----------------------------------------------------------------

func _box(size: Vector3, pos: Vector3, material: Material, rot := Vector3.ZERO, parent: Node3D = null) -> MeshInstance3D:
	var bm := BoxMesh.new()
	bm.size = size
	_record(bm, Transform3D(Basis.from_euler(rot), pos), material, parent)
	return null


func _cyl(size: Vector3, pos: Vector3, material: Material, rot := Vector3.ZERO, parent: Node3D = null) -> MeshInstance3D:
	var cm := CylinderMesh.new()
	cm.top_radius = size.x
	cm.bottom_radius = size.x
	cm.height = size.y
	cm.radial_segments = 12
	_record(cm, Transform3D(Basis.from_euler(rot), pos), material, parent)
	return null


func _record(mesh: Mesh, xform: Transform3D, material: Material, parent: Node3D) -> void:
	_parts.append({
		"mesh": mesh,
		"xform": xform,
		"material": material,
		"parent": parent if parent != null else body,
	})


## Merges every recorded part into one mesh per (parent, material) pair. The
## doors keep their own merged meshes because they move on hinges.
func _flush_parts() -> void:
	var groups: Dictionary = {}
	for part in _parts:
		var parent: Node3D = part["parent"]
		var material: Material = part["material"]
		var key := "%d_%d" % [parent.get_instance_id(), material.get_instance_id()]
		if not groups.has(key):
			groups[key] = {"parent": parent, "material": material, "items": [] as Array}
		(groups[key]["items"] as Array).append([part["mesh"], part["xform"]])
	for key in groups:
		var group: Dictionary = groups[key]
		var instance := _merge(group["items"], group["material"])
		(group["parent"] as Node3D).add_child(instance)
	_parts.clear()


static func _merge(items: Array, material: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for item in items:
		var mesh: Mesh = item[0]
		var xform: Transform3D = item[1]
		for surface in mesh.get_surface_count():
			st.append_from(mesh, surface, xform)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = material
	return mi


static func _mat(kind: String, colour := Color.WHITE) -> StandardMaterial3D:
	var key := "%s_%s" % [kind, colour.to_html(false)]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.resource_name = "car_%s" % key
	match kind:
		"paint":
			m.albedo_color = colour
			m.metallic = 0.55
			m.roughness = 0.26
			m.clearcoat_enabled = true
			m.clearcoat = 0.65
			m.clearcoat_roughness = 0.18
		"glass":
			m.albedo_color = Color(0.10, 0.13, 0.17, 0.62)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.metallic = 0.30
			m.roughness = 0.06
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"chrome":
			m.albedo_color = Color(0.82, 0.84, 0.88)
			m.metallic = 1.0
			m.roughness = 0.12
		"dark":
			m.albedo_color = Color(0.07, 0.08, 0.09)
			m.roughness = 0.70
		"tyre":
			m.albedo_color = Color(0.045, 0.045, 0.05)
			m.roughness = 0.95
		"rim":
			m.albedo_color = Color(0.72, 0.74, 0.78)
			m.metallic = 0.90
			m.roughness = 0.22
		"head":
			m.albedo_color = Color(1.0, 0.96, 0.85)
			m.emission_enabled = true
			m.emission = Color(1.0, 0.94, 0.78)
			m.emission_energy_multiplier = 1.6
		"tail":
			m.albedo_color = Color(0.75, 0.06, 0.05)
			m.emission_enabled = true
			m.emission = Color(1.0, 0.08, 0.05)
			m.emission_energy_multiplier = 0.8
		"interior":
			m.albedo_color = Color(0.09, 0.09, 0.10)
			m.roughness = 0.90
		"plate":
			m.albedo_color = Color(0.92, 0.90, 0.82)
			m.roughness = 0.60
		_:
			m.albedo_color = colour
	_mat_cache[key] = m
	return m
