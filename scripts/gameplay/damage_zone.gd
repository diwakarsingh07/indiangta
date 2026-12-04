extends Area3D
## Damage zone: drains health from any body in group "player" while it overlaps.
## Visual is a red box so it reads as a hazard. Damage applies per second.

@export var damage_per_second := 25.0
@export var one_shot := false

var _bodies_inside: Array[Node] = []

func _ready() -> void:
	body_entered.connect(_on_enter)
	body_exited.connect(_on_exit)
	# Visual marker
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(2.0, 1.2, 2.0)
	mesh.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.9, 0.15, 0.15, 0.6)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(0.9, 0.1, 0.1)
	mat.emission_energy_multiplier = 0.6
	mesh.material_override = mat
	mesh.position = Vector3(0, 0.6, 0)
	add_child(mesh)

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.0, 2.0, 2.0)
	col.shape = shape
	col.position = Vector3(0, 1.0, 0)
	add_child(col)

func _on_enter(body: Node) -> void:
	if body.is_in_group("player") and not _bodies_inside.has(body):
		_bodies_inside.append(body)

func _on_exit(body: Node) -> void:
	_bodies_inside.erase(body)

func _process(delta: float) -> void:
	for body in _bodies_inside:
		if not is_instance_valid(body):
			continue
		if body.has_method("apply_damage"):
			body.apply_damage(damage_per_second * delta)
		elif "health" in body:
			body.health = maxf(body.health - damage_per_second * delta, 0.0)