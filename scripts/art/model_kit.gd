class_name ModelKit
extends RefCounted
## The art kit: 75 low-poly GLB models (Polyfork, CC BY 4.0 — see
## assets/models/ATTRIBUTION.md) loaded once and reused.
##
## Everything here is static. The kit splits a model into its mesh surfaces so a
## caller can draw N copies of it through ModelBatch (one draw call per model
## surface, not per instance). Models have real-world scale already — a car is
## 2 x 4 m, a shop row 12 m wide — so placement never rescales them.
##
## The rigged models (cow/dog/pigeon) are reported as `rigged` and must be
## spawned as normal scenes: a MultiMesh cannot skin, so batching them bakes
## them into their bind pose.

const MANIFEST := "res://assets/models/manifest.json"

static var _entries: Array = []
static var _by_id: Dictionary = {}
static var _parts: Dictionary = {}
static var _boxes: Dictionary = {}


static func _ensure_loaded() -> void:
	if not _entries.is_empty():
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
	if not (parsed is Array):
		push_error("ModelKit: could not read %s" % MANIFEST)
		return
	_entries = parsed
	for entry in _entries:
		_by_id[entry["id"]] = entry


static func all() -> Array:
	_ensure_loaded()
	return _entries


static func ids_of_kind(kind: String) -> Array[String]:
	_ensure_loaded()
	var out: Array[String] = []
	for entry in _entries:
		if entry["kind"] == kind:
			out.append(entry["id"])
	return out


static func has(id: String) -> bool:
	_ensure_loaded()
	return _by_id.has(id)


static func entry(id: String) -> Dictionary:
	_ensure_loaded()
	return _by_id.get(id, {})


## Model-space AABB (origin as the artist authored it). Base of most props sits
## on y = 0, but not all — StreetKit grounds them with `aabb.position.y`.
static func bounds(id: String) -> AABB:
	if _boxes.has(id):
		return _boxes[id]
	var parts_info := surfaces(id)
	var box := AABB()
	var first := true
	for part in parts_info:
		var b: AABB = part["aabb"]
		if first:
			box = b
			first = false
		else:
			box = box.merge(b)
	_boxes[id] = box
	return box


## Splits a model into single-surface parts: [{mesh, material, transform, aabb}].
## A MeshInstance3D whose mesh has several surfaces is split, because a
## MultiMeshInstance3D draws its whole mesh with one material override.
static func surfaces(id: String) -> Array:
	if _parts.has(id):
		return _parts[id]
	var out: Array = []
	var info := entry(id)
	if info.is_empty():
		push_error("ModelKit: unknown model '%s'" % id)
		return out
	var packed: PackedScene = load("res://%s" % info["file"])
	if packed == null:
		push_error("ModelKit: could not load %s" % info["file"])
		return out
	var root := packed.instantiate()
	_collect(root, Transform3D.IDENTITY, out)
	root.free()
	_parts[id] = out
	return out


static func is_rigged(id: String) -> bool:
	for part in surfaces(id):
		if part.get("rigged", false):
			return true
	return false


## Instantiates a model as a normal scene. Use for rigged models and for the
## handful of hero objects; everything repeated should go through ModelBatch.
static func spawn(parent: Node3D, id: String, xform: Transform3D) -> Node3D:
	var info := entry(id)
	if info.is_empty():
		return null
	var packed: PackedScene = load("res://%s" % info["file"])
	if packed == null:
		return null
	var node: Node3D = packed.instantiate()
	node.name = id
	node.transform = xform
	parent.add_child(node)
	return node


static func _collect(node: Node, xform: Transform3D, out: Array, rigged := false) -> void:
	var local := xform
	if node is Node3D:
		local = xform * node.transform
	if node is MeshInstance3D and node.mesh != null:
		var mesh: Mesh = node.mesh
		var base_rigged: bool = rigged or node.skin != null or node.skeleton != NodePath()
		if mesh.get_surface_count() > 1:
			for s in mesh.get_surface_count():
				var single := ArrayMesh.new()
				single.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mesh.surface_get_arrays(s))
				_append_part(out, single, _material_of(node, mesh, s), local, base_rigged)
		else:
			_append_part(out, mesh, _material_of(node, mesh, 0), local, base_rigged)
	for child in node.get_children():
		_collect(child, local, out, rigged)


static func _append_part(out: Array, mesh: Mesh, material: Material, xform: Transform3D, rigged: bool) -> void:
	var box: AABB = xform * mesh.get_aabb()
	if material == null:
		var fallback := StandardMaterial3D.new()
		fallback.albedo_color = Palette.WHITEWASH
		material = fallback
	out.append({
		"mesh": mesh,
		"material": material,
		"transform": xform,
		"aabb": box,
		"rigged": rigged,
	})


static func _material_of(node: MeshInstance3D, mesh: Mesh, surface: int) -> Material:
	if node.material_override != null:
		return node.material_override
	if surface < mesh.get_surface_count():
		var mat := mesh.surface_get_material(surface)
		if mat != null:
			return mat
	return null
