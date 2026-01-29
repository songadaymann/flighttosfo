extends CharacterBody3D

@export var walk_speed: float = 3.0
@export var mouse_sensitivity: float = 0.002

var camera: Camera3D
var footsteps_audio: AudioStreamPlayer
var can_move: bool = true
var can_look: bool = true
var is_seated: bool = false
var seated_base_rotation: float = 0.0
var is_walking: bool = false

signal reached_trigger(trigger_name: String)

func _ready():
	camera = $Camera3D
	footsteps_audio = $FootstepsAudio
	footsteps_audio.finished.connect(_on_footsteps_finished)
	# Don't capture mouse here - let main.gd control it based on game state

func _unhandled_input(event):
	if event is InputEventMouseMotion and can_look:
		rotate_y(-event.relative.x * mouse_sensitivity)
		camera.rotate_x(-event.relative.y * mouse_sensitivity)
		camera.rotation.x = clamp(camera.rotation.x, -PI/2, PI/2)

		# Limit horizontal rotation when seated (90 degrees each way = 180 total)
		if is_seated:
			var angle_diff = wrapf(rotation.y - seated_base_rotation, -PI, PI)
			if angle_diff > PI/2:
				rotation.y = seated_base_rotation + PI/2
			elif angle_diff < -PI/2:
				rotation.y = seated_base_rotation - PI/2

	if event.is_action_pressed("ui_cancel"):
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _physics_process(delta):
	if not can_move:
		return

	var input_dir = Vector2.ZERO
	if Input.is_action_pressed("move_forward"):
		input_dir.y -= 1
	if Input.is_action_pressed("move_back"):
		input_dir.y += 1
	if Input.is_action_pressed("move_left"):
		input_dir.x -= 1
	if Input.is_action_pressed("move_right"):
		input_dir.x += 1

	input_dir = input_dir.normalized()

	var direction = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()

	if direction:
		velocity.x = direction.x * walk_speed
		velocity.z = direction.z * walk_speed
		# Start footsteps if walking and not already playing
		if not is_walking:
			is_walking = true
			footsteps_audio.play()
	else:
		velocity.x = move_toward(velocity.x, 0, walk_speed)
		velocity.z = move_toward(velocity.z, 0, walk_speed)
		# Stop footsteps when not moving
		if is_walking:
			is_walking = false
			footsteps_audio.stop()

	# Simple gravity
	if not is_on_floor():
		velocity.y -= 9.8 * delta

	move_and_slide()

func lock_movement():
	can_move = false
	velocity = Vector3.ZERO
	# Stop footsteps
	is_walking = false
	footsteps_audio.stop()

func sit_down():
	lock_movement()
	# Lower camera to seated height
	camera.position.y = 0.6
	# Lock view completely - staring at the seatback screen
	is_seated = true
	can_look = false
	# Reset camera to look straight ahead
	camera.rotation.x = 0

func unlock_movement():
	can_move = true

func _on_footsteps_finished():
	# Loop footsteps if still walking
	if is_walking:
		footsteps_audio.play()
