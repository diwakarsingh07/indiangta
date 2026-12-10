class_name Pedestrian
extends Node3D
## Walking NPC. Uses the shared CharacterRig, so legs bend, arms swing and the
## body bobs. Walks the footpath, stops to look around, crosses the road now
## and then, and steps aside when the player walks into them.

const WALK := 1.35
const CROSS_SPEED := 1.9

var rig: CharacterRig
var footpath_x := 7.2
var road_half := 6.0
var lane_half := 75.0

## City mode: walk a rectangle instead of a lane (used by the full map).
var zone := Rect2()
var use_zone := false

## Gang membership: a gang member walks his territory and chases the player
## when the territory is hot.
var gang_id := ""
var gang_colour := Color.WHITE
var hostile := false
var chase_speed := 2.8

var _target := Vector3.ZERO
var _speed := WALK
var _pause := 0.0
var _crossing := false
var _rng := RandomNumberGenerator.new()
var _step_phase := 0.0


func setup(def: CharacterDef, x: float, z: float, half: float, seed_value: int) -> void:
	footpath_x = x
	lane_half = half
	_rng.seed = seed_value
	position = Vector3(x, 0.0, z)
	rig = CharacterRig.new()
	rig.name = "Rig"
	# Crowd detail: face and hair extras are skipped, so a street of people
	# costs about half the draw calls of a full hero rig.
	rig.build(def, 0.5)
	add_child(rig)
	_pick_target()


## City mode: spawn somewhere inside `area` and walk random points in it.
func setup_zone(def: CharacterDef, area: Rect2, seed_value: int) -> void:
	zone = area
	use_zone = true
	lane_half = maxf(area.size.y * 0.5, 10.0)
	_rng.seed = seed_value
	position = Vector3(
		_rng.randf_range(area.position.x, area.end.x),
		0.0,
		_rng.randf_range(area.position.y, area.end.y)
	)
	rig = CharacterRig.new()
	rig.name = "Rig"
	rig.build(def, 0.5)
	add_child(rig)
	_pick_target()


func tick(delta: float, player_pos: Vector3) -> void:
	if rig == null:
		return

	# Hostile gang member: walk straight at the player.
	if hostile:
		var to := player_pos - position
		to.y = 0.0
		if to.length() > 1.6:
			var chase := to.normalized()
			position += chase * chase_speed * delta
			rotation.y = lerp_angle(rotation.y, atan2(-chase.x, -chase.z), clampf(8.0 * delta, 0.0, 1.0))
			rig.set_locomotion(chase_speed)
			return

	# Step aside if the player is right on top of us.
	var to_player := player_pos - position
	to_player.y = 0.0
	if to_player.length() < 1.1:
		var push := -to_player.normalized() * 1.6
		position += push * delta * 2.4

	if _pause > 0.0:
		_pause -= delta
		rig.set_locomotion(0.0)
		# Idle look-around: turn slowly while stopped.
		rotation.y += sin(_step_phase * 0.7) * delta * 0.5
		_step_phase += delta
		return

	var flat := Vector3(_target.x - position.x, 0.0, _target.z - position.z)
	if flat.length() < 0.6:
		_pick_target()
		return

	var dir := flat.normalized()
	position += dir * _speed * delta
	var target_yaw := atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, target_yaw, clampf(6.0 * delta, 0.0, 1.0))
	rig.set_locomotion(_speed)
	_step_phase += delta


func _pick_target() -> void:
	if use_zone:
		_target = Vector3(
			_rng.randf_range(zone.position.x + 2.0, zone.end.x - 2.0),
			0.0,
			_rng.randf_range(zone.position.y + 2.0, zone.end.y - 2.0)
		)
		if _rng.randf() < 0.30:
			_pause = _rng.randf_range(0.8, 2.6)
		return
	# Mostly walk along the same footpath; sometimes cross to the other side.
	if _rng.randf() < 0.22 and not _crossing:
		_crossing = true
		_speed = CROSS_SPEED
		var other_side := -signf(footpath_x)
		_target = Vector3(other_side * (road_half + 1.2), 0.0, clampf(position.z + _rng.randf_range(-6.0, 6.0), -lane_half + 4.0, lane_half - 4.0))
	else:
		if _crossing:
			_crossing = false
			_speed = WALK
		var side := signf(footpath_x)
		_target = Vector3(side * (road_half + _rng.randf_range(1.0, 2.2)), 0.0, clampf(position.z + _rng.randf_range(-14.0, 14.0), -lane_half + 4.0, lane_half - 4.0))
	# One in three stops for a moment, so the crowd is not a conveyor belt.
	if _rng.randf() < 0.30:
		_pause = _rng.randf_range(0.8, 2.6)
