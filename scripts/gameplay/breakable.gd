class_name Breakable
extends StaticBody3D
## Something a lathi can actually break: crates and cartons on the footpath.
## Takes hits from the WeaponPack (group `damageable`), pays cash when it falls
## apart, and leaves a short burst of debris so the hit lands visibly.

@export var max_health := 60.0
@export var reward := 150
@export var size := Vector3(0.8, 0.8, 0.8)
@export var colour := Color(0.55, 0.38, 0.20)

var health := 0.0

var _mesh: MeshInstance3D
var _material: StandardMaterial3D
var _base_colour := Color.WHITE
var _broken := false


func _ready() -> void:
	add_to_group("damageable")
	health = max_health

	var body := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	body.mesh = mesh
	body.position.y = size.y * 0.5
	_material = StandardMaterial3D.new()
	_material.albedo_color = colour
	_material.roughness = 0.9
	_material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	_base_colour = colour
	body.material_override = _material
	body.name = "Crate"
	add_child(body)
	_mesh = body

	# A thin top strip so the crate reads as planks, not a floating cube.
	var strip := MeshInstance3D.new()
	var strip_mesh := BoxMesh.new()
	strip_mesh.size = Vector3(size.x * 1.02, 0.04, size.z * 1.02)
	strip.mesh = strip_mesh
	strip.position.y = size.y * 0.94
	strip.material_override = Palette.flat(colour.darkened(0.25))
	add_child(strip)

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	col.position.y = size.y * 0.5
	add_child(col)


func take_hit(amount: float, from := Vector3.ZERO) -> void:
	if _broken:
		return
	health -= amount
	_flash()
	# Knock the crate away from the hitter so repeated swings look different.
	if from != Vector3.ZERO:
		var dir := global_position - from
		dir.y = 0.0
		if dir.length() > 0.01:
			global_position += dir.normalized() * 0.06
	if health <= 0.0:
		_broken = true
		Game.money += reward
		_burst()


func _flash() -> void:
	if _material == null:
		return
	_material.albedo_color = _base_colour.lightened(0.55)
	var tween := create_tween()
	tween.tween_property(_material, "albedo_color", _base_colour, 0.12)


func _burst() -> void:
	# Six little boxes that fly out and fade. Cheap, no particles, and it reads
	# on a phone without costing a draw call for a second of effect.
	var debris_count := 6
	for i in debris_count:
		var bit := MeshInstance3D.new()
		var bit_mesh := BoxMesh.new()
		var s := size * 0.22
		bit_mesh.size = s
		bit.mesh = bit_mesh
		bit.material_override = Palette.flat(_base_colour.darkened(0.1))
		bit.position = Vector3(0, size.y * 0.5, 0)
		add_child(bit)
		var angle := TAU * float(i) / float(debris_count)
		var target := Vector3(cos(angle) * 0.9, 0.7 + randf() * 0.5, sin(angle) * 0.9)
		var tween := create_tween()
		tween.set_parallel(true)
		tween.tween_property(bit, "position", target, 0.45)
		tween.tween_property(bit, "scale", Vector3.ZERO, 0.45)
	if _mesh != null:
		_mesh.visible = false
	var cleanup := create_tween()
	cleanup.tween_interval(0.5)
	cleanup.tween_callback(queue_free)
