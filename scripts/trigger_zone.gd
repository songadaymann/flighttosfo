extends Area3D

@export var trigger_name: String = "default"
@export var prompt_text: String = "Press E to continue"
@export var auto_trigger: bool = true  # Set to false if you want to require E press

var player_in_zone: bool = false
var has_triggered: bool = false
var is_active: bool = false

signal triggered

func _ready():
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	# Small delay before trigger becomes active (prevents instant trigger on scene start)
	await get_tree().create_timer(0.5).timeout
	is_active = true

func _on_body_entered(body):
	if body.is_in_group("player"):
		player_in_zone = true
		if is_active and auto_trigger and not has_triggered:
			has_triggered = true
			triggered.emit()

func _on_body_exited(body):
	if body.is_in_group("player"):
		player_in_zone = false

func _process(_delta):
	if is_active and not auto_trigger and player_in_zone and Input.is_action_just_pressed("interact"):
		if not has_triggered:
			has_triggered = true
			triggered.emit()
