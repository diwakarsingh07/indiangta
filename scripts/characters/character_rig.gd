class_name CharacterRig
extends Node3D
## Low-poly character with a jointed skeleton and procedural locomotion.
##
## Joints are real pivots (hips -> spine -> chest -> head, hip -> knee -> ankle,
## shoulder -> elbow), so movement is body movement, not a sliding block: legs
## bend at the knee, arms at the elbow, the pelvis rolls and the shoulders
## counter-rotate, and the whole body bobs on each step.
##
## Secondary motion is a set of damped springs: the chest, the seat (hips) and
## the hair lag behind the body bob, overshoot and settle. Amplitudes scale with
## ground speed, so walking reads soft and a sprint reads loose.
##
## Still primitives (~40 boxes) inside the pedestrian budget
## (docs/ART_STYLE_GUIDE.md). The Blender rig replaces the meshes at M3; the
## joint names and the animation API stay the same.

const WALK_SPEED := 2.4
const SPRINT_SPEED := 4.8


## Damped spring used for every secondary motion. Two substeps keep it stable
## from 30 fps upward.
class Spring:
	var value := 0.0
	var velocity := 0.0
	var stiffness := 150.0
	var damping := 10.0

	func follow(target: float, delta: float) -> float:
		var h := delta * 0.5
		for _i in 2:
			var acc := -stiffness * (value - target) - damping * velocity
			velocity += acc * h
			value += velocity * h
		return value


var def: CharacterDef

var _body: Node3D
var _hips: Node3D
var _seat: Node3D
var _spine: Node3D
var _chest: Node3D
var _head: Node3D
var _hair: Node3D
var _hat: Node3D

var _legs: Array[Node3D] = []
var _knees: Array[Node3D] = []
var _ankles: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _elbows: Array[Node3D] = []
var _hands: Array[Node3D] = []

var _chest_base := Vector3.ZERO
var _seat_base := Vector3.ZERO
var _head_base := Vector3.ZERO

var _speed := 0.0
var _airborne := false
var _air_blend := 0.0
var _attack_p := -1.0
var _combat := false
var _armed := false
var _combat_blend := 0.0
var _kick := 0.0
var _cur_speed := 0.0
var _phase := 0.0
var _t := 0.0
var _breath := 0.0

## 1.0 = hero rig (face, hair sides, belt, shoulder strip). 0.5 = crowd rig:
## the same body and walk, about half the boxes.
var _detail := 1.0

var _chest_y := Spring.new()
var _seat_y := Spring.new()
var _hair_x := Spring.new()
var _hair_z := Spring.new()
var _hat_x := Spring.new()


func build(d: CharacterDef, detail := 1.0) -> void:
	def = d
	_detail = detail
	var h := d.height_m
	var head_w := h * 0.125
	var neck_h := h * 0.035
	var chest_h := h * 0.165
	var waist_h := h * 0.11
	var hip_h := h * 0.105
	var leg_h := h - (head_w + neck_h + chest_h + waist_h + hip_h)

	# --- skeleton ---------------------------------------------------------
	_body = _node("Body", Vector3.ZERO, self)
	_hips = _node("Hips", Vector3(0, leg_h, 0), _body)
	_seat = _node("Seat", Vector3.ZERO, _hips)
	_spine = _node("Spine", Vector3(0, hip_h + waist_h * 0.5, 0), _hips)
	_chest = _node("Chest", Vector3(0, waist_h * 0.5 + chest_h * 0.5, 0), _spine)
	_head = _node("Head", Vector3(0, chest_h * 0.5 + neck_h + head_w * 0.6, 0), _chest)
	_hair = _node("Hair", Vector3(0, head_w * 0.55, head_w * 0.14), _head)
	_hat = _node("Hat", Vector3(0, head_w * 0.54, 0), _head)

	_chest_base = _chest.position
	_seat_base = _seat.position
	_head_base = _head.position

	# Secondary-motion springs: soft enough to overshoot and settle visibly.
	_chest_y.stiffness = 190.0
	_chest_y.damping = 8.5
	_seat_y.stiffness = 130.0
	_seat_y.damping = 7.5
	_hair_x.stiffness = 70.0
	_hair_x.damping = 5.0
	_hair_z.stiffness = 70.0
	_hair_z.damping = 5.0
	_hat_x.stiffness = 120.0
	_hat_x.damping = 8.0

	# --- hips / waist / chest --------------------------------------------
	# Slightly narrower and shallower than the raw hip measurement: at hip width
	# the shorts read as a barrel around her rather than as shorts.
	_box(Vector3(d.hip_m * 0.97, hip_h, d.hip_m * 0.58), Vector3(0, hip_h * 0.5, 0), d.trousers, "hips", _seat)
	if _detail >= 0.6:
		_box(Vector3(d.waist_m * 1.02, h * 0.030, d.waist_m * 0.63), Vector3(0, hip_h * 0.92, 0), Palette.DEEP_SHADOW, "belt", _seat)

	# A crop top leaves the midriff bare; a full top covers it.
	var waist_colour: Color = d.skin if d.top == "crop" else d.shirt
	_box(Vector3(d.waist_m, waist_h, d.waist_m * 0.60), Vector3.ZERO, waist_colour, "waist", _spine)
	if d.top == "crop":
		_box(Vector3(d.waist_m * 1.04, waist_h * 0.26, d.waist_m * 0.64), Vector3(0, waist_h * 0.37, 0), d.shirt, "crop_hem", _spine)

	_box(Vector3(d.chest_m, chest_h, d.chest_m * 0.60), Vector3.ZERO, d.shirt, "chest", _chest)
	if _detail >= 0.6:
		_box(Vector3(d.shoulder_m, chest_h * 0.16, d.chest_m * 0.58), Vector3(0, chest_h * 0.42, 0), d.shirt.darkened(0.08), "shoulders", _chest)
	_box(Vector3(head_w * 0.44, neck_h, head_w * 0.44), Vector3(0, chest_h * 0.5 + neck_h * 0.5, 0), d.skin, "neck", _chest)

	# --- legs: hip -> knee -> ankle --------------------------------------
	var thigh_h := (leg_h) * 0.53
	var calf_h := (leg_h) * 0.47
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var hip_joint := _node("Leg%s" % ("L" if i == 0 else "R"), Vector3(side * d.hip_m * 0.215, 0.0, 0.0), _hips)
		var knee_joint := _node("Knee%s" % ("L" if i == 0 else "R"), Vector3(0, -thigh_h, 0), hip_joint)
		var ankle_joint := _node("Ankle%s" % ("L" if i == 0 else "R"), Vector3(0, -calf_h, 0), knee_joint)

		if d.bottom == "shorts":
			# Denim stops mid-thigh; below the cuff the leg is bare skin.
			var shorts_h := thigh_h * 0.42
			var bare_h := thigh_h - shorts_h
			_box(Vector3(d.thigh_m * 0.93, shorts_h, d.thigh_m * 0.90), Vector3(0, -shorts_h * 0.5, 0), d.trousers, "shorts_leg", hip_joint)
			_box(Vector3(d.thigh_m * 0.99, leg_h * 0.020, d.thigh_m * 0.94), Vector3(0, -shorts_h, 0), d.trousers.darkened(0.16), "shorts_cuff", hip_joint)
			_box(Vector3(d.thigh_m * 0.95, bare_h, d.thigh_m * 0.88), Vector3(0, -(shorts_h + bare_h * 0.5), 0), d.skin, "thigh", hip_joint)
		else:
			_box(Vector3(d.thigh_m, thigh_h, d.thigh_m * 0.95), Vector3(0, -thigh_h * 0.5, 0), d.trousers, "thigh", hip_joint)
		# Calf hangs off the knee, so the knee bend actually folds the leg.
		_box(Vector3(d.thigh_m * 0.74, calf_h, d.thigh_m * 0.74), Vector3(0, -calf_h * 0.5, 0), d.skin if d.bottom == "shorts" else d.trousers, "calf", knee_joint)
		_foot(ankle_joint, d, leg_h)

		_legs.append(hip_joint)
		_knees.append(knee_joint)
		_ankles.append(ankle_joint)

	# --- arms: shoulder -> elbow -> hand ---------------------------------
	var arm_h := h * 0.40
	var upper_h := arm_h * 0.42
	var fore_h := arm_h * 0.32
	var hand_h := arm_h * 0.26
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var shoulder := _node("Arm%s" % ("L" if i == 0 else "R"), Vector3(side * (d.shoulder_m * 0.5 - d.arm_m * 0.30), chest_h * 0.34, 0.0), _chest)
		var elbow := _node("Elbow%s" % ("L" if i == 0 else "R"), Vector3(0, -upper_h, 0), shoulder)
		if d.top == "crop":
			# Short sleeve over a bare, toned arm.
			var sleeve_h := upper_h * 0.48
			_box(Vector3(d.arm_m * 1.14, sleeve_h, d.arm_m * 1.14), Vector3(0, -sleeve_h * 0.5, 0), d.shirt, "sleeve", shoulder)
			_box(Vector3(d.arm_m, upper_h - sleeve_h, d.arm_m), Vector3(0, -(sleeve_h + (upper_h - sleeve_h) * 0.5), 0), d.skin, "upper_arm", shoulder)
		else:
			_box(Vector3(d.arm_m, upper_h, d.arm_m), Vector3(0, -upper_h * 0.5, 0), d.shirt, "upper_arm", shoulder)
		_box(Vector3(d.arm_m * 0.86, fore_h, d.arm_m * 0.86), Vector3(0, -fore_h * 0.5, 0), d.skin, "forearm", elbow)
		var hand := _node("Hand%s" % ("L" if i == 0 else "R"), Vector3(0, -fore_h, 0), elbow)
		_box(Vector3(d.arm_m * 0.78, hand_h, d.arm_m * 0.78), Vector3(0, -hand_h * 0.5, 0), d.skin.darkened(0.04), "hand", hand)
		_arms.append(shoulder)
		_elbows.append(elbow)
		_hands.append(hand)

	# --- head, face, hair ------------------------------------------------
	_box(Vector3(head_w, head_w * 1.16, head_w * 1.0), Vector3.ZERO, d.skin, "head", _head)
	_face(head_w, 0.0)
	_build_hair(head_w, d)


func _build_hair(head_w: float, d: CharacterDef) -> void:
	# Hair hangs on the Hair pivot so it can swing behind the head.
	var o := _hair.position
	match d.headgear:
		"cap":
			_box(Vector3(head_w * 1.06, head_w * 0.26, head_w * 1.04), Vector3(0, head_w * 0.56, 0) - o, d.accent, "cap", _hair)
			_box(Vector3(head_w * 0.98, head_w * 0.09, head_w * 0.52), Vector3(0, head_w * 0.43, -head_w * 0.66) - o, d.accent, "cap_brim", _hair)
		"bun":
			_box(Vector3(head_w * 1.10, head_w * 0.32, head_w * 1.08), Vector3(0, head_w * 0.52, 0) - o, d.hair, "hair_top", _hair)
			_box(Vector3(head_w * 0.50, head_w * 0.46, head_w * 0.50), Vector3(0, head_w * 0.92, head_w * 0.26) - o, d.hair, "bun", _hair)
			_box(Vector3(head_w * 0.26, head_w * 0.18, head_w * 0.26), Vector3(head_w * 0.10, head_w * 1.14, head_w * 0.28) - o, d.hair.lightened(0.14), "bun_knot", _hair)
			_box(Vector3(head_w * 0.07, head_w * 0.50, head_w * 0.07), Vector3(-head_w * 0.40, head_w * 0.06, head_w * 0.46) - o, d.hair, "strand_L", _hair)
			_box(Vector3(head_w * 0.06, head_w * 0.40, head_w * 0.06), Vector3(head_w * 0.43, head_w * 0.02, head_w * 0.44) - o, d.hair, "strand_R", _hair)
		"ponytail":
			_box(Vector3(head_w * 1.08, head_w * 0.30, head_w * 1.06), Vector3(0, head_w * 0.54, 0) - o, d.hair, "hair_top", _hair)
			_box(Vector3(head_w * 0.94, head_w * 0.62, head_w * 0.28), Vector3(0, head_w * 0.16, head_w * 0.52) - o, d.hair, "hair_back", _hair)
			_box(Vector3(head_w * 0.32, head_w * 0.90, head_w * 0.32), Vector3(0, -head_w * 0.34, head_w * 0.60) - o, d.hair, "ponytail", _hair)
		_:
			_box(Vector3(head_w * 1.06, head_w * 0.24, head_w * 1.04), Vector3(0, head_w * 0.54, 0) - o, d.hair, "hair", _hair)
	# Side hair volume softens the head silhouette.
	if _detail >= 0.75:
		_box(Vector3(head_w * 0.14, head_w * 0.62, head_w * 0.90), Vector3(-head_w * 0.52, head_w * 0.12, 0) - o, d.hair, "hair_side_L", _hair)
		_box(Vector3(head_w * 0.14, head_w * 0.62, head_w * 0.90), Vector3(head_w * 0.52, head_w * 0.12, 0) - o, d.hair, "hair_side_R", _hair)
	if d.headgear == "bun" and _detail >= 0.75:
		# Small gold hoops catch the street light.
		_box(Vector3(head_w * 0.05, head_w * 0.13, head_w * 0.05), Vector3(-head_w * 0.55, -head_w * 0.17, 0), d.accent, "earring_L", _head)
		_box(Vector3(head_w * 0.05, head_w * 0.13, head_w * 0.05), Vector3(head_w * 0.55, -head_w * 0.17, 0), d.accent, "earring_R", _head)

	match d.carry:
		"courier_bag":
			_box(Vector3(def.shoulder_m * 0.55, def.height_m * 0.19, def.height_m * 0.09), Vector3(0, -def.height_m * 0.02, def.chest_m * 0.38), def.accent, "courier_bag", _chest)
		"satchel":
			_box(Vector3(def.shoulder_m * 0.42, def.height_m * 0.14, def.height_m * 0.07), Vector3(0, -def.height_m * 0.22, def.chest_m * 0.36), def.accent, "satchel", _spine)


func _foot(ankle: Node3D, d: CharacterDef, leg_h: float) -> void:
	var w := d.thigh_m
	if d.footwear == "sandals":
		# Bare foot on a thin sole, two straps and a low heel.
		_box(Vector3(w * 0.80, leg_h * 0.020, w * 1.24), Vector3(0, leg_h * 0.010, -w * 0.18), Palette.DEEP_SHADOW, "sole", ankle)
		_box(Vector3(w * 0.64, leg_h * 0.040, w * 0.60), Vector3(0, leg_h * 0.040, -w * 0.26), d.skin, "foot", ankle)
		_box(Vector3(w * 0.70, leg_h * 0.026, w * 0.14), Vector3(0, leg_h * 0.048, -w * 0.40), Palette.DEEP_SHADOW, "strap_toe", ankle)
		_box(Vector3(w * 0.64, leg_h * 0.028, w * 0.12), Vector3(0, leg_h * 0.060, w * 0.06), Palette.DEEP_SHADOW, "strap_ankle", ankle)
		_box(Vector3(w * 0.18, leg_h * 0.085, w * 0.16), Vector3(0, leg_h * 0.043, w * 0.26), Palette.DEEP_SHADOW, "heel", ankle)
	else:
		_box(Vector3(w * 0.82, leg_h * 0.055, w * 1.30), Vector3(0, leg_h * 0.028, -w * 0.16), Palette.DEEP_SHADOW, "shoe", ankle)


func _face(head_w: float, head_y: float) -> void:
	if _detail < 0.75:
		return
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


# --- animation ---------------------------------------------------------------

## Ground speed in m/s. 0 stands still, WALK_SPEED walks, SPRINT_SPEED runs.
func set_locomotion(speed: float) -> void:
	_speed = maxf(speed, 0.0)


## In the air: the walk cycle is overridden by a tuck pose (knees up, arms out)
## so a jump reads as a jump instead of a standing pose sliding upward.
func set_airborne(value: bool) -> void:
	_airborne = value


## Kept for callers that only know moving/not moving.
func set_moving(moving: bool) -> void:
	set_locomotion(WALK_SPEED if moving else 0.0)


## Hand pivot for the held weapon (0 = left, 1 = right).
func hand_node(side: int) -> Node3D:
	if _hands.is_empty():
		return null
	return _hands[clampi(side, 0, _hands.size() - 1)]


## Swing progress 0..1, or negative to hand the arm back to the walk cycle.
func set_attack(progress: float) -> void:
	_attack_p = progress


## Combat stance: both arms forward, barrels level. Turned on only while the
## player aims or fires, so the arms rest at the sides the rest of the time.
func set_combat(value: bool) -> void:
	_combat = value


## A firearm is in the hand: the gun points down along the leg when not aiming.
func set_armed(value: bool) -> void:
	_armed = value


## Small arm kick on each shot, so firing reads even from behind the character.
func kick(amount: float) -> void:
	_kick = maxf(_kick, amount)


func _process(delta: float) -> void:
	if _legs.is_empty():
		return
	_t += delta
	# Ease toward the requested speed so starts and stops are not snaps.
	_cur_speed = move_toward(_cur_speed, _speed, delta * 9.0)
	var run := clampf((_cur_speed - WALK_SPEED) / (SPRINT_SPEED - WALK_SPEED), 0.0, 1.0)
	var walk := clampf(_cur_speed / WALK_SPEED, 0.0, 1.0)
	var idle := 1.0 - clampf(_cur_speed / 0.9, 0.0, 1.0)

	# Stride phase advances with distance covered, not with wall-clock time.
	if _cur_speed > 0.12:
		_phase = fmod(_phase + delta * (2.4 + _cur_speed * 1.15), TAU)

	var swing := sin(_phase)
	var hip_amp := deg_to_rad(lerp(18.0, 44.0, run)) * walk
	var knee_amp := deg_to_rad(lerp(30.0, 82.0, run)) * walk

	# Legs: hip swings fore/aft, the knee folds as the foot lifts and passes.
	_legs[0].rotation.x = hip_amp * swing
	_legs[1].rotation.x = -hip_amp * swing
	var knee_l := -knee_amp * maxf(0.0, cos(_phase)) - deg_to_rad(4.0) * walk
	var knee_r := -knee_amp * maxf(0.0, cos(_phase + PI)) - deg_to_rad(4.0) * walk
	_knees[0].rotation.x = knee_l
	_knees[1].rotation.x = knee_r
	# Ankles counter-rotate so the foot lands close to flat.
	_ankles[0].rotation.x = -(_legs[0].rotation.x + knee_l) * 0.55
	_ankles[1].rotation.x = -(_legs[1].rotation.x + knee_r) * 0.55

	# Arms swing opposite the legs, elbows fold more the faster she moves.
	var arm_amp := deg_to_rad(lerp(16.0, 52.0, run)) * walk
	var elbow_base := deg_to_rad(lerp(12.0, 62.0, run))
	_arms[0].rotation.x = -arm_amp * swing
	_arms[1].rotation.x = arm_amp * swing
	_elbows[0].rotation.x = -(elbow_base + deg_to_rad(26.0) * maxf(0.0, -swing))
	_elbows[1].rotation.x = -(elbow_base + deg_to_rad(26.0) * maxf(0.0, swing))
	var arm_out := deg_to_rad(lerp(7.0, 13.0, run))
	_arms[0].rotation.z = arm_out
	_arms[1].rotation.z = -arm_out

	# Pelvis: vertical bob on every step, lateral weight shift, roll and twist.
	var bob_amp := (0.014 + 0.034 * run) * walk
	var bob_target := -bob_amp * (0.5 - 0.5 * cos(2.0 * _phase))
	var sway_amp := (0.010 + 0.030 * run) * walk
	var sway_target := sway_amp * swing
	_body.position.y = bob_target
	_hips.position.x = sway_target
	_hips.rotation.z = deg_to_rad(lerp(2.2, 5.5, run)) * walk * swing
	var twist := -deg_to_rad(lerp(6.0, 15.0, run)) * walk * swing
	_hips.rotation.y = twist
	# Shoulders counter-rotate against the pelvis; torso leans into a run.
	var lean := deg_to_rad(1.5 + 8.0 * run) * walk
	_spine.rotation.y = -twist * 0.55
	_spine.rotation.x = lean
	_head.rotation.x = -lean * 0.75

	# Idle life: slow breathing and a weight shift, no clockwork movement.
	_breath += delta * (1.5 + run * 2.4)
	var breath := sin(_breath) * idle

	# Chest: lags the bob on a soft spring, so it lifts and settles after each
	# step. This is the bounce you see on a run; it is scaled by speed only.
	var chest_target := -bob_target * 0.65 + breath * 0.005
	_chest.position.y = _chest_base.y + _chest_y.follow(chest_target, delta)
	_chest.rotation.x = deg_to_rad(1.2) * breath + _chest_y.velocity * 0.020

	# Seat (hips) bounces on its own, slower spring — the lower-body echo.
	_seat.position.y = _seat_base.y + _seat_y.follow(-bob_target * 0.5, delta)
	_seat.rotation.x = _seat_y.velocity * 0.016

	# Head stays level while the body moves under it.
	_head.position.y = _head_base.y - _chest_y.value * 0.45

	# Airborne tuck, blended in/out so take-off and landing are not snaps.
	_air_blend = move_toward(_air_blend, 1.0 if _airborne else 0.0, delta * 9.0)
	if _air_blend > 0.001:
		var b := _air_blend
		_legs[0].rotation.x = lerp(_legs[0].rotation.x, deg_to_rad(34.0), b)
		_knees[0].rotation.x = lerp(_knees[0].rotation.x, deg_to_rad(-76.0), b)
		_legs[1].rotation.x = lerp(_legs[1].rotation.x, deg_to_rad(-22.0), b)
		_knees[1].rotation.x = lerp(_knees[1].rotation.x, deg_to_rad(-28.0), b)
		_ankles[0].rotation.x = lerp(_ankles[0].rotation.x, deg_to_rad(22.0), b)
		_ankles[1].rotation.x = lerp(_ankles[1].rotation.x, deg_to_rad(10.0), b)
		_arms[0].rotation.x = lerp(_arms[0].rotation.x, deg_to_rad(-26.0), b)
		_arms[1].rotation.x = lerp(_arms[1].rotation.x, deg_to_rad(22.0), b)
		_elbows[0].rotation.x = lerp(_elbows[0].rotation.x, deg_to_rad(-58.0), b)
		_elbows[1].rotation.x = lerp(_elbows[1].rotation.x, deg_to_rad(-58.0), b)
		_arms[0].rotation.z = lerp(_arms[0].rotation.z, deg_to_rad(26.0), b)
		_arms[1].rotation.z = lerp(_arms[1].rotation.z, deg_to_rad(-26.0), b)

	# Combat stance: both arms reach forward and the barrels stay level. The
	# shoulder and elbow pitch forward (positive X); the hand pivot cancels that
	# pitch (-96 deg), so the gun's -Z muzzle points forward, never at the sky.
	_combat_blend = move_toward(_combat_blend, 1.0 if _combat else 0.0, delta * 8.0)
	if _combat_blend > 0.001 and _hands.size() >= 2:
		var cb := _combat_blend
		_arms[0].rotation.x = lerp(_arms[0].rotation.x, deg_to_rad(46.0), cb)
		_arms[0].rotation.z = lerp(_arms[0].rotation.z, deg_to_rad(-9.0), cb)
		_elbows[0].rotation.x = lerp(_elbows[0].rotation.x, deg_to_rad(50.0), cb)
		_hands[0].rotation.x = lerp(_hands[0].rotation.x, deg_to_rad(-96.0), cb)
		_arms[1].rotation.x = lerp(_arms[1].rotation.x, deg_to_rad(42.0), cb)
		_arms[1].rotation.z = lerp(_arms[1].rotation.z, deg_to_rad(9.0), cb)
		_elbows[1].rotation.x = lerp(_elbows[1].rotation.x, deg_to_rad(54.0), cb)
		_hands[1].rotation.x = lerp(_hands[1].rotation.x, deg_to_rad(-96.0), cb)
		_kick = move_toward(_kick, 0.0, delta * 0.45)
		_arms[1].rotation.x -= _kick
	elif _armed and _hands.size() >= 2:
		# Relaxed carry: arms hang and the gun points down beside the leg.
		var rest := deg_to_rad(-24.0)
		_hands[0].rotation.x = lerp(_hands[0].rotation.x, rest, 1.0 - _combat_blend)
		_hands[1].rotation.x = lerp(_hands[1].rotation.x, rest, 1.0 - _combat_blend)

	# Weapon swing overrides the right arm: wind up behind, strike through,
	# recover. Released the moment the pack sets the progress negative.
	if _attack_p >= 0.0:
		var t := clampf(_attack_p, 0.0, 1.0)
		var angle: float
		if t < 0.30:
			angle = lerpf(0.0, -105.0, t / 0.30)
		elif t < 0.55:
			angle = lerpf(-105.0, 48.0, (t - 0.30) / 0.25)
		else:
			angle = lerpf(48.0, 0.0, (t - 0.55) / 0.45)
		_arms[1].rotation.x = deg_to_rad(angle)
		_arms[1].rotation.z = deg_to_rad(-10.0)
		_elbows[1].rotation.x = deg_to_rad(-20.0 - 35.0 * sin(t * PI))
		_spine.rotation.y += deg_to_rad(-18.0 * sin(t * PI))

	# Hair trails the bob and the sway, then overshoots and settles. Longer
	# styles (bun, ponytail) are built on the same pivot, so they swing more.
	var hair_gain := 3.0 if def.headgear in ["bun", "ponytail"] else 1.2
	_hair.rotation.x = _hair_x.follow(-bob_target * hair_gain * 3.0 + deg_to_rad(7.0 * run) + deg_to_rad(18.0) * _air_blend, delta)
	_hair.rotation.z = _hair_z.follow(-sway_target * hair_gain * 3.0, delta)
	if def.headgear == "cap":
		_hat.rotation.x = _hat_x.follow(-bob_target * 2.0 + lean * 0.4, delta)


# --- helpers -----------------------------------------------------------------

func _node(node_name: String, pos: Vector3, parent: Node3D) -> Node3D:
	var node := Node3D.new()
	node.name = node_name
	node.position = pos
	parent.add_child(node)
	return node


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
