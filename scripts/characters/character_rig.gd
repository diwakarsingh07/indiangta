class_name CharacterRig
extends Node3D
## Placeholder box character built from a CharacterDef.
## ~20 boxes / ~240 tris — well inside the 800-tri pedestrian budget
## (docs/ART_STYLE_GUIDE.md). Silhouette comes from three widths (hips, waist,
## chest) plus thigh thickness, so Ranveer and Kritika read as different people
## from 30 m even in flat black.
##
## Replaced by the Blender rig at M1 (DD-005) — do not add detail here.

var def: CharacterDef

var _legs: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _swing := 0.0
var _moving := false
var _t := 0.0


func build(d: CharacterDef) -> void:
	def = d
	var h := d.height_m
	var head_w := h * 0.125
	var neck_h := h * 0.035
	var chest_h := h * 0.165
	var waist_h := h * 0.11
	var hip_h := h * 0.105
	var leg_h := h - (head_w + neck_h + chest_h + waist_h + hip_h)

	var hip_y := leg_h + hip_h * 0.5
	var waist_y := leg_h + hip_h + waist_h * 0.5
	var chest_y := leg_h + hip_h + waist_h + chest_h * 0.5
	var neck_y := leg_h + hip_h + waist_h + chest_h + neck_h * 0.5
	var head_y := leg_h + hip_h + waist_h + chest_h + neck_h + head_w * 0.6

	# The three widths that carry the silhouette.
	_box(Vector3(d.hip_m, hip_h, d.hip_m * 0.62), Vector3(0, hip_y, 0), d.trousers, "hips")
	_box(Vector3(d.waist_m, waist_h, d.waist_m * 0.60), Vector3(0, waist_y, 0), d.shirt, "waist")
	_box(Vector3(d.chest_m, chest_h, d.chest_m * 0.60), Vector3(0, chest_y, 0), d.shirt, "chest")
	_box(Vector3(d.shoulder_m, chest_h * 0.16, d.chest_m * 0.58), Vector3(0, chest_y + chest_h * 0.42, 0), d.shirt.darkened(0.08), "shoulders")
	_box(Vector3(d.waist_m * 1.02, h * 0.03, d.waist_m * 0.63), Vector3(0, leg_h + hip_h, 0), Palette.DEEP_SHADOW, "belt")
	_box(Vector3(head_w * 0.44, neck_h, head_w * 0.44), Vector3(0, neck_y, 0), d.skin, "neck")

	# Legs: thigh + calf so thickness reads at the knee, pivot at the hip.
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var pivot := Node3D.new()
		pivot.name = "Leg%s" % ("L" if i == 0 else "R")
		pivot.position = Vector3(side * d.hip_m * 0.25, leg_h, 0.0)
		add_child(pivot)
		var thigh_h := leg_h * 0.53
		_box(Vector3(d.thigh_m, thigh_h, d.thigh_m * 0.95), Vector3(0, -thigh_h * 0.5, 0), d.trousers, "thigh", pivot)
		var calf_h := leg_h * 0.47
		_box(Vector3(d.thigh_m * 0.74, calf_h, d.thigh_m * 0.74), Vector3(0, -(thigh_h + calf_h * 0.5), 0), d.trousers, "calf", pivot)
		_box(Vector3(d.thigh_m * 0.82, leg_h * 0.055, d.thigh_m * 1.30), Vector3(0, -leg_h + leg_h * 0.028, -d.thigh_m * 0.16), Palette.DEEP_SHADOW, "shoe", pivot)
		_legs.append(pivot)

	# Arms: pivot at the shoulder so they swing when walking.
	var arm_h := h * 0.40
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var pivot := Node3D.new()
		pivot.name = "Arm%s" % ("L" if i == 0 else "R")
		pivot.position = Vector3(side * (d.shoulder_m * 0.5 - d.arm_m * 0.30), chest_y + chest_h * 0.34, 0.0)
		add_child(pivot)
		_box(Vector3(d.arm_m, arm_h * 0.72, d.arm_m), Vector3(0, -arm_h * 0.36, 0), d.shirt, "upper_arm", pivot)
		_box(Vector3(d.arm_m * 0.86, arm_h * 0.30, d.arm_m * 0.86), Vector3(0, -arm_h * 0.86, 0), d.skin, "hand", pivot)
		_arms.append(pivot)

	# Head, hair/headgear, face. Front of every character is -Z.
	_box(Vector3(head_w, head_w * 1.16, head_w * 1.0), Vector3(0, head_y, 0), d.skin, "head")
	_face(head_w, head_y)
	match d.headgear:
		"cap":
			_box(Vector3(head_w * 1.06, head_w * 0.26, head_w * 1.04), Vector3(0, head_y + head_w * 0.56, 0), d.accent, "cap")
			_box(Vector3(head_w * 0.98, head_w * 0.09, head_w * 0.52), Vector3(0, head_y + head_w * 0.43, -head_w * 0.66), d.accent, "cap_brim")
		"ponytail":
			_box(Vector3(head_w * 1.08, head_w * 0.30, head_w * 1.06), Vector3(0, head_y + head_w * 0.54, 0), d.hair, "hair_top")
			_box(Vector3(head_w * 0.94, head_w * 0.62, head_w * 0.28), Vector3(0, head_y + head_w * 0.16, head_w * 0.52), d.hair, "hair_back")
			_box(Vector3(head_w * 0.32, head_w * 0.90, head_w * 0.32), Vector3(0, head_y - head_w * 0.34, head_w * 0.60), d.hair, "ponytail")
		_:
			_box(Vector3(head_w * 1.06, head_w * 0.24, head_w * 1.04), Vector3(0, head_y + head_w * 0.54, 0), d.hair, "hair")
	# Side hair volume softens the head silhouette.
	_box(Vector3(head_w * 0.14, head_w * 0.62, head_w * 0.90), Vector3(-head_w * 0.52, head_y + head_w * 0.12, 0), d.hair, "hair_side_L")
	_box(Vector3(head_w * 0.14, head_w * 0.62, head_w * 0.90), Vector3(head_w * 0.52, head_y + head_w * 0.12, 0), d.hair, "hair_side_R")

	match d.carry:
		"courier_bag":
			_box(Vector3(d.shoulder_m * 0.55, h * 0.19, h * 0.09), Vector3(0, chest_y - h * 0.02, d.chest_m * 0.38), d.accent, "courier_bag")
			_box(Vector3(0.04, h * 0.20, 0.03), Vector3(-d.shoulder_m * 0.24, chest_y + h * 0.08, -d.chest_m * 0.18), d.accent, "bag_strap")
		"satchel":
			_box(Vector3(d.shoulder_m * 0.42, h * 0.14, h * 0.07), Vector3(0, hip_y + h * 0.04, d.chest_m * 0.36), d.accent, "satchel")


func _face(head_w: float, head_y: float) -> void:
	var z := -head_w * 0.51
	# Ears.
	_box(Vector3(head_w * 0.12, head_w * 0.30, head_w * 0.18), Vector3(-head_w * 0.55, head_y + head_w * 0.02, 0), def.skin, "ear_L")
	_box(Vector3(head_w * 0.12, head_w * 0.30, head_w * 0.18), Vector3(head_w * 0.55, head_y + head_w * 0.02, 0), def.skin, "ear_R")
	# Eye whites, pupils, brows.
	var ex := head_w * 0.21
	var ey := head_y + head_w * 0.08
	_box(Vector3(head_w * 0.17, head_w * 0.09, 0.013), Vector3(-ex, ey, z), Color(0.95, 0.95, 0.92), "eye_L")
	_box(Vector3(head_w * 0.17, head_w * 0.09, 0.013), Vector3(ex, ey, z), Color(0.95, 0.95, 0.92), "eye_R")
	_box(Vector3(head_w * 0.07, head_w * 0.07, 0.015), Vector3(-ex, ey, z - 0.004), Palette.DEEP_SHADOW, "pupil_L")
	_box(Vector3(head_w * 0.07, head_w * 0.07, 0.015), Vector3(ex, ey, z - 0.004), Palette.DEEP_SHADOW, "pupil_R")
	_box(Vector3(head_w * 0.20, head_w * 0.045, 0.013), Vector3(-ex, ey + head_w * 0.11, z), def.hair, "brow_L")
	_box(Vector3(head_w * 0.20, head_w * 0.045, 0.013), Vector3(ex, ey + head_w * 0.11, z), def.hair, "brow_R")
	# Nose + mouth.
	_box(Vector3(head_w * 0.12, head_w * 0.18, head_w * 0.12), Vector3(0, head_y - head_w * 0.10, -head_w * 0.57), def.skin.darkened(0.06), "nose")
	_box(Vector3(head_w * 0.20, head_w * 0.05, 0.013), Vector3(0, head_y - head_w * 0.30, z), Palette.SUNSET_ORANGE.darkened(0.35), "mouth")


func _box(size: Vector3, pos: Vector3, colour: Color, node_name: String, parent: Node3D = null) -> MeshInstance3D:
	var holder: Node3D = parent if parent != null else self
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.material_override = Palette.flat(colour)
	mesh_instance.position = pos
	mesh_instance.name = node_name
	holder.add_child(mesh_instance)
	return mesh_instance


func set_moving(moving: bool) -> void:
	_moving = moving


func _process(delta: float) -> void:
	if _legs.is_empty():
		return
	_swing = move_toward(_swing, 0.55 if _moving else 0.0, delta * 3.0)
	_t += delta * 8.5
	var s := sin(_t) * _swing
	for i in _legs.size():
		_legs[i].rotation.x = s if i == 0 else -s
	for i in _arms.size():
		_arms[i].rotation.x = (-s * 0.65) if i == 0 else (s * 0.65)
