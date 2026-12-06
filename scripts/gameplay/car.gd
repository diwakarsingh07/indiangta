extends CharacterBody3D
## Arcade car: W/S throttle, A/D steer, Space brake. Car camera is a child
## Camera3D activated when the player enters.

@export var max_speed := 18.0
@export var accel := 12.0
@export var steer_speed := 2.6
@export var friction := 6.0
@export var brake_force := 20.0

var speed := 0.0
var _steer := 0.0
var _occupied := false
var camera: Camera3D

func _ready() -> void:
	# Visual: box body + 4 wheels
	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.8, 0.7, 3.6)
	body.mesh = bm
	body.position = Vector3(0, 0.5, 0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.15, 0.35, 0.85)
	body.material_override = mat
	add_child(body)

	for i in 4:
		var w := MeshInstance3D.new()
		var wm := CylinderMesh.new()
		wm.top_radius = 0.32
		wm.bottom_radius = 0.32
		wm.height = 0.22
		w.mesh = wm
		w.rotation.z = PI * 0.5
		var x := 0.95 if (i % 2 == 0) else -0.95
		var z := 1.2 if (i < 2) else -1.2
		w.position = Vector3(x, 0.32, z)
		add_child(w)

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.8, 1.0, 3.6)
	col.shape = shape
	col.position = Vector3(0, 0.7, 0)
	add_child(col)

	if camera == null:
		camera = Camera3D.new()
		camera.name = "Camera3D"
		camera.position = Vector3(0, 4.5, 8.0)
		camera.rotation_degrees = Vector3(-22, 0, 0)
		add_child(camera)
	camera.current = false

func enter() -> void:
	_occupied = true
	camera.current = true

func exit() -> void:
	_occupied = false
	camera.current = false

func is_occupied() -> bool:
	return _occupied

func _physics_process(delta: float) -> void:
	if not _occupied:
		return
	var throttle := 0.0
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		throttle += 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		throttle -= 1.0
	var steer_input := 0.0
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		steer_input -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		steer_input += 1.0
	# Phone: the same virtual stick you walk with drives the car. Stick up is
	# forward (the joystick's Y is negative up), stick down reverses.
	var j := Game.joystick_dir
	if j.length() > 0.12:
		throttle = clampf(throttle - j.y, -1.0, 1.0)
		steer_input = clampf(steer_input + j.x, -1.0, 1.0)

	# Accelerate / decelerate
	if throttle != 0.0:
		speed = move_toward(speed, throttle * max_speed, accel * delta)
	else:
		speed = move_toward(speed, 0.0, friction * delta)
	if Input.is_physical_key_pressed(KEY_SPACE):
		speed = move_toward(speed, 0.0, brake_force * delta)

	# Steering only when moving
	if absf(speed) > 0.5:
		var turn := steer_input * steer_speed * delta * (clampf(absf(speed) / max_speed, 0.3, 1.0))
		rotation.y += turn * signf(speed)

	# Move
	var forward := -transform.basis.z
	velocity = forward * speed
	# Gravity
	if not is_on_floor():
		velocity.y -= 9.8 * delta
	move_and_slide()