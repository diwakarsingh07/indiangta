class_name ModelBatch
extends RefCounted
## Collects placements of kit models and flushes them as MultiMeshes.
##
## N copies of a model cost N × (surfaces) instance transforms and exactly
## `surfaces` draw calls — the difference between 40 parked cars at 200 draw
## calls and 200 draw calls for the whole street. This is DD-007's rule
## (instanced detail) applied to the GLB kit from DD-009.
##
## Usage:
##   var batch := ModelBatch.new()
##   batch.add("street-lamp-136745", Transform3D(Basis.IDENTITY, pos))
##   batch.flush(street_node)

var cast_shadows := true
var label := "Models"

var _models: Dictionary = {}


## Adds one placement. Returns false when the model cannot be instanced this
## way (unknown id, missing mesh, or a rigged model).
func add(id: String, xform: Transform3D) -> bool:
	if ModelKit.is_rigged(id):
		return false
	var parts := ModelKit.surfaces(id)
	if parts.is_empty():
		return false
	if not _models.has(id):
		_models[id] = {"parts": parts, "transforms": [] as Array[Transform3D]}
	var transforms: Array = _models[id]["transforms"]
	transforms.append(xform)
	return true


func count() -> int:
	var total := 0
	for id in _models:
		total += (_models[id]["transforms"] as Array).size()
	return total


## Creates the MultiMeshInstance3D nodes under `parent`. Returns draw calls.
func flush(parent: Node3D) -> int:
	var draws := 0
	for id in _models:
		var parts: Array = _models[id]["parts"]
		var transforms: Array = _models[id]["transforms"]
		if transforms.is_empty():
			continue
		for part in parts:
			if part.get("rigged", false):
				continue
			var multimesh := MultiMesh.new()
			multimesh.transform_format = MultiMesh.TRANSFORM_3D
			multimesh.mesh = part["mesh"]
			multimesh.instance_count = transforms.size()
			for i in transforms.size():
				multimesh.set_instance_transform(i, transforms[i] * part["transform"])
			var instance := MultiMeshInstance3D.new()
			instance.name = "%s_%s_%d" % [label, id.substr(0, 18), draws]
			instance.multimesh = multimesh
			instance.material_override = part["material"]
			instance.cast_shadow = (
				GeometryInstance3D.SHADOW_CASTING_SETTING_ON
				if cast_shadows
				else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			)
			parent.add_child(instance)
			draws += 1
	_models.clear()
	return draws
