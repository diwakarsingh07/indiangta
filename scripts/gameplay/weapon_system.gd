class_name WeaponSystem
extends Node3D
## Two slots, both carried on the character: a **sidearm** worn in both hands
## (dual pistols, alternating muzzles) and one **primary** big weapon. No
## launchers, no RPGs.
##
## Weapon art is fc-weapons (github.com/zees-games/fc-weapons, MIT code, CC0
## models) whose models use one contract: origin on the grip, muzzle toward -Z,
## metres — so a model parents straight onto the rig's hand pivot.
##
## Behaviour follows the shape of Jeh3no's Godot-simple-FPS-weapon-system
## (MIT): a weapon definition drives fire timing, spread, hitscan, recoil,
## reload and a firing-animation state, instead of per-weapon scripts. That
## addon is first-person and scene-heavy; this is the third-person, JSON-driven
## version of the same ideas, sized for a phone.

const DATA_PATH := "res://data/weapons.json"
const TRACER_TIME := 0.07
const MUZZLE_FLASH_TIME := 0.05
const RELOAD_ANIM_SCALE := 0.35

var slots: Array = []
var index := 0

var _player: Node3D
var _rig: CharacterRig
var _held: Array[Node3D] = []
var _muzzles: Array[Node3D] = []
var _cooldown := 0.0
var _reload_left := 0.0
var _trigger := false
var _alternate := 0
var _aim_time := 0.0
var _flash_light: OmniLight3D

var _mag: Dictionary = {}
var _reserve: Dictionary = {}


func _ready() -> void:
	_load()


func _load() -> void:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	if not (parsed is Dictionary) or not parsed.has("slots"):
		push_error("WeaponSystem: bad %s" % DATA_PATH)
		return
	slots = parsed["slots"]
	for entry in slots:
		var id := str(entry["id"])
		_mag[id] = int(entry["mag"])
		_reserve[id] = int(entry["reserve"])


func setup(player: Node3D) -> void:
	_player = player
	_attach()


# --- queries ----------------------------------------------------------------

func current() -> Dictionary:
	if slots.is_empty():
		return {}
	return slots[clampi(index, 0, slots.size() - 1)]


func slot_id() -> String:
	return str(current().get("id", ""))


func weapon_name() -> String:
	return str(current().get("name", "—"))


func weapon_hindi() -> String:
	return str(current().get("hindi", ""))


func mag() -> int:
	return int(_mag.get(slot_id(), 0))


func reserve() -> int:
	return int(_reserve.get(slot_id(), 0))


func ammo_text() -> String:
	if current().is_empty():
		return "—"
	if is_reloading():
		return "RELOADING"
	if bool(current().get("dual", false)):
		return "%d + %d  |  %d" % [mag(), mag(), reserve()]
	return "%d  |  %d" % [mag(), reserve()]


func is_reloading() -> bool:
	return _reload_left > 0.0


func has_weapon() -> bool:
	return not slots.is_empty() and _rig != null


# --- actions ----------------------------------------------------------------

func trigger_down() -> void:
	_trigger = true
	_aim_time = 0.8
	if not bool(current().get("auto", false)):
		_fire()


func trigger_up() -> void:
	_trigger = false


func switch_slot() -> String:
	if slots.size() < 2:
		return weapon_name()
	index = (index + 1) % slots.size()
	_reload_left = 0.0
	_trigger = false
	_attach()
	return weapon_name()


func start_reload() -> bool:
	if current().is_empty() or is_reloading():
		return false
	var id := slot_id()
	if int(_mag[id]) >= int(current().get("mag", 1)) or int(_reserve[id]) <= 0:
		return false
	_reload_left = maxf(float(current().get("reload", 1.2)), 0.2)
	return true


func _process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	if _player == null:
		return
	var rig: CharacterRig = null
	if _player.has_method("active_rig"):
		rig = _player.active_rig()
	if rig != _rig:
		_rig = rig
		_attach()
	if _rig == null:
		return
	# Arms come up only while aiming or firing; otherwise they hang at the side
	# with the gun pointed down.
	_aim_time = maxf(_aim_time - delta, 0.0)
	_rig.set_combat(_trigger or _aim_time > 0.0 or _reload_left > 0.0)
	if _reload_left > 0.0:
		_reload_left -= delta
		if _reload_left <= 0.0:
			_finish_reload()
		return
	if bool(current().get("auto", false)) and _trigger:
		_fire()


func _finish_reload() -> void:
	var id := slot_id()
	if current().is_empty():
		return
	var mag_size := int(current().get("mag", 1))
	var missing := mag_size - int(_mag[id])
	var take := mini(missing, int(_reserve[id]))
	_mag[id] = int(_mag[id]) + take
	_reserve[id] = int(_reserve[id]) - take


func _fire() -> void:
	if current().is_empty() or _cooldown > 0.0 or _rig == null:
		return
	var id := slot_id()
	if int(_mag[id]) <= 0:
		start_reload()
		return

	_mag[id] = int(_mag[id]) - 1
	_cooldown = 60.0 / maxf(float(current().get("rpm", 300.0)), 30.0)
	_aim_time = 0.8

	var muzzle: Node3D = null
	if not _muzzles.is_empty():
		muzzle = _muzzles[_alternate % _muzzles.size()]
		_alternate += 1
	_rig.kick(0.05)
	_muzzle_flash(muzzle)
	_shoot_ray(muzzle)

	if int(_mag[id]) <= 0:
		start_reload()


func _shoot_ray(muzzle: Node3D) -> void:
	var camera: Camera3D = null
	if _player != null:
		camera = _player.get("camera")
	var origin := Vector3.ZERO
	var direction := -_rig.global_transform.basis.z
	if camera != null:
		origin = camera.global_position
		direction = -camera.global_transform.basis.z
	else:
		origin = _rig.global_position + Vector3.UP * 1.35

	var spread := deg_to_rad(float(current().get("spread", 1.5)))
	if spread > 0.0:
		var yaw := randf_range(-spread, spread)
		var pitch := randf_range(-spread, spread)
		direction = direction.rotated(Vector3.UP, yaw).rotated(camera.global_transform.basis.x if camera != null else Vector3.RIGHT, pitch)
	direction = direction.normalized()

	var far := float(current().get("range", 60.0))
	var hit_point := origin + direction * far
	var query := PhysicsRayQueryParameters3D.create(origin, hit_point)
	query.collide_with_areas = false
	query.collide_with_bodies = true
	var space := get_world_3d().direct_space_state
	var hit := space.intersect_ray(query)
	if not hit.is_empty():
		hit_point = hit["position"]
		var collider = hit["collider"]
		if collider != null and collider.has_method("take_hit"):
			collider.take_hit(float(current().get("damage", 10.0)), origin)
		elif collider is Node and collider.get_parent() != null and collider.get_parent().has_method("take_hit"):
			collider.get_parent().take_hit(float(current().get("damage", 10.0)), origin)

	if camera != null and _player.has_method("add_recoil"):
		var kick := float(current().get("recoil", 1.0))
		_player.add_recoil(kick * randf_range(0.7, 1.3), randf_range(-0.5, 0.5))

	_tracer(_muzzle_world(muzzle), hit_point)


func _muzzle_world(muzzle: Node3D) -> Vector3:
	if muzzle != null:
		return muzzle.global_position
	if _rig != null:
		return _rig.global_position + Vector3.UP * 1.3 - _rig.global_transform.basis.z * 0.5
	return Vector3.ZERO


func _tracer(from: Vector3, to: Vector3) -> void:
	var distance := from.distance_to(to)
	if distance < 0.05:
		return
	var root := get_tree().current_scene
	if root == null:
		return
	var line := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.02, 0.02, distance)
	line.mesh = mesh
	line.material_override = Palette.emissive(Palette.MARIGOLD_NEON, 3.0)
	root.add_child(line)
	line.global_position = (from + to) * 0.5
	if from.distance_to(to) > 0.1:
		line.look_at(to, Vector3.UP)
	var tween := line.create_tween()
	tween.tween_interval(TRACER_TIME)
	tween.tween_callback(line.queue_free)


func _muzzle_flash(muzzle: Node3D) -> void:
	if muzzle == null:
		return
	if _flash_light == null or not is_instance_valid(_flash_light):
		_flash_light = OmniLight3D.new()
		_flash_light.light_color = Color(1.0, 0.86, 0.55)
		_flash_light.omni_range = 5.0
		_flash_light.shadow_enabled = false
		muzzle.add_child(_flash_light)
	_flash_light.light_energy = 4.0
	var spark := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.09, 0.09, 0.16)
	spark.mesh = mesh
	spark.material_override = Palette.emissive(Color(1.0, 0.9, 0.6), 4.0)
	muzzle.add_child(spark)
	var tween := spark.create_tween()
	tween.tween_interval(MUZZLE_FLASH_TIME)
	tween.tween_callback(spark.queue_free)


# --- held models ------------------------------------------------------------

func _attach() -> void:
	for node in _held:
		if is_instance_valid(node):
			node.queue_free()
	_held.clear()
	_muzzles.clear()
	if _rig == null:
		return
	var weapon := current()
	if weapon.is_empty():
		return
	_rig.set_armed(true)
	_rig.set_combat(_trigger or _aim_time > 0.0)
	var hands: Array = weapon.get("hand", [1])
	for hand_index in hands:
		var hand := _rig.hand_node(int(hand_index))
		if hand == null:
			continue
		var holder := Node3D.new()
		holder.name = "Held_%s_%d" % [weapon["id"], hand_index]
		hand.add_child(holder)
		var scale_value := float(weapon.get("scale", 1.0))
		var packed: PackedScene = load(str(weapon.get("model", "")))
		if packed == null:
			push_error("WeaponSystem: missing model %s" % weapon.get("model", ""))
			continue
		var model: Node3D = packed.instantiate()
		model.scale = Vector3.ONE * scale_value
		holder.add_child(model)
		_held.append(holder)

		# Muzzle marker at the model's -Z tip, so tracers start at the barrel
		# rather than at the wrist.
		var tip := _model_tip(model)
		var muzzle := Marker3D.new()
		muzzle.name = "Muzzle"
		muzzle.position = Vector3(0, 0, tip)
		holder.add_child(muzzle)
		_muzzles.append(muzzle)


func _model_tip(model: Node3D) -> float:
	var box := AABB()
	var first := true
	var stack: Array[Node] = [model]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		for child in node.get_children():
			stack.append(child)
		if node is MeshInstance3D and node.mesh != null:
			var local: AABB = node.get_aabb()
			var xform := Transform3D.IDENTITY
			var walker: Node = node
			while walker != null and walker != model:
				if walker is Node3D:
					xform = (walker as Node3D).transform * xform
				walker = walker.get_parent()
			local = xform * local
			if first:
				box = local
				first = false
			else:
				box = box.merge(local)
	if first:
		return -0.5
	return box.position.z
