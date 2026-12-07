extends SceneTree
## Dev tool: reports what the imported GLB models actually contain.
## Run: ./.tools/godot --headless --path . --script res://tools/inspect_models.gd
## Prints one line per model (surfaces, triangles, local AABB) plus a summary.

func _initialize() -> void:
	var manifest: Array = JSON.parse_string(FileAccess.get_file_as_string("res://assets/models/manifest.json"))
	var total_surfaces := 0
	var total_tris := 0
	var animated: Array[String] = []
	print("== models: %d" % manifest.size())
	for entry in manifest:
		var path := "res://%s" % entry["file"]
		var packed: PackedScene = load(path)
		if packed == null:
			print("MISSING %s" % path)
			continue
		var root := packed.instantiate()
		var box := AABB()
		var first := true
		var surfaces := 0
		var tris := 0
		var meshes := 0
		var skinned := false
		var stack: Array[Node] = [root]
		while not stack.is_empty():
			var node: Node = stack.pop_back()
			for child in node.get_children():
				stack.append(child)
			if node is MeshInstance3D and node.mesh != null:
				meshes += 1
				if node.skin != null or node.skeleton != NodePath():
					skinned = true
				for s in node.mesh.get_surface_count():
					surfaces += 1
					var arrays: Array = node.mesh.surface_get_arrays(s)
					var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
					var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
					tris += (idx.size() / 3) if idx.size() > 0 else (verts.size() / 3)
				var node_box: AABB = node.get_aabb()
				if node.transform != Transform3D.IDENTITY:
					node_box = node.transform * node_box
				if first:
					box = node_box
					first = false
				else:
					box = box.merge(node_box)
		if root is AnimationPlayer or _has_animation(root):
			animated.append(entry["id"])
		total_surfaces += surfaces
		total_tris += tris
		print("%-34s meshes=%d surfaces=%d tris=%5d aabb=(%.1f, %.1f, %.1f)%s" % [
			entry["id"], meshes, surfaces, tris,
			box.size.x, box.size.y, box.size.z, " RIG" if skinned else ""])
		root.free()
	print("== totals: surfaces=%d tris=%d animated=%s" % [total_surfaces, total_tris, str(animated)])
	quit(0)


func _has_animation(root: Node) -> bool:
	for child in root.get_children():
		if child is AnimationPlayer and child.get_animation_list().size() > 0:
			return true
		if _has_animation(child):
			return true
	return false
