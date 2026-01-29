extends Node3D

@onready var game_manager: Node = $GameManager
@onready var player: CharacterBody3D = $Player
@onready var ui: CanvasLayer = $UI
@onready var time_label: Label = $UI/TimeLabel
@onready var phase_label: Label = $UI/PhaseLabel
@onready var prompt_label: Label = $UI/PromptLabel
@onready var win_screen: Control = $UI/WinScreen
@onready var start_screen: Control = $UI/StartScreen
@onready var start_button: Button = $UI/StartScreen/StartButton

# Audio
@onready var jetbridge_audio: AudioStreamPlayer = $JetbridgeAudio
@onready var plane_audio: AudioStreamPlayer = $PlaneAudio

# Scene containers
@onready var jetbridge_scene: Node3D = $Scenes/Jetbridge
@onready var aisle_scene: Node3D = $Scenes/Aisle
@onready var seat_scene: Node3D = $Scenes/Seat

# Trigger zones
@onready var jetbridge_end_trigger: Area3D = $Scenes/Jetbridge/EndTrigger
@onready var aisle_end_trigger: Area3D = $Scenes/Aisle/EndTrigger
@onready var seat_trigger: Area3D = $Scenes/Seat/SeatTrigger

# Spawn points
@onready var jetbridge_spawn: Node3D = $Scenes/Jetbridge/SpawnPoint
@onready var aisle_spawn: Node3D = $Scenes/Aisle/SpawnPoint
@onready var seat_spawn: Node3D = $Scenes/Seat/SpawnPoint

var game_started: bool = false

var phase_texts = {
	0: "Walking down the jetbridge...",
	1: "Finding your seat...",
	2: "Take your seat",
	3: "Flight in progress - %s remaining",
	4: "YOU SURVIVED!"
}

func _ready():
	# Connect signals
	game_manager.phase_changed.connect(_on_phase_changed)
	game_manager.flight_time_updated.connect(_on_flight_time_updated)
	game_manager.game_won.connect(_on_game_won)
	start_button.pressed.connect(_on_start_button_pressed)

	jetbridge_end_trigger.triggered.connect(_on_jetbridge_end)
	aisle_end_trigger.triggered.connect(_on_aisle_end)
	seat_trigger.triggered.connect(_on_seat_taken)

	# Connect audio finished signals for looping
	jetbridge_audio.finished.connect(_on_jetbridge_audio_finished)
	plane_audio.finished.connect(_on_plane_audio_finished)

	# Initial setup - show start screen
	start_screen.visible = true
	win_screen.visible = false
	time_label.visible = false
	phase_label.visible = false
	prompt_label.visible = false

	# Position player at jetbridge start but lock them
	player.global_transform = jetbridge_spawn.global_transform
	player.lock_movement()
	player.can_look = false

	# Hide other scenes initially (they're all loaded but we can toggle visibility)
	aisle_scene.visible = false
	seat_scene.visible = false

	# Keep mouse visible for start screen
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _on_start_button_pressed():
	game_started = true
	start_screen.visible = false
	phase_label.visible = true
	prompt_label.visible = true
	_update_phase_display(game_manager.GamePhase.JETBRIDGE)

	# Start jetbridge audio (looped)
	jetbridge_audio.play()

	# Unlock player
	player.unlock_movement()
	player.can_look = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _on_jetbridge_end():
	game_manager.advance_phase()
	# Teleport player to aisle start
	aisle_scene.visible = true
	player.global_transform = aisle_spawn.global_transform
	jetbridge_scene.visible = false

	# Switch to plane audio
	jetbridge_audio.stop()
	plane_audio.play()

func _on_aisle_end():
	game_manager.advance_phase()
	# Teleport player to seat area
	seat_scene.visible = true
	player.global_transform = seat_spawn.global_transform
	aisle_scene.visible = false

func _on_seat_taken():
	game_manager.advance_phase()
	# Lock player in seat and lower to sitting position
	player.sit_down()
	player.global_transform = seat_spawn.global_transform
	time_label.visible = true
	phase_label.visible = false
	prompt_label.visible = false

	# Set initial time display
	time_label.text = "Elapsed: %s\nRemaining: %s" % [game_manager.get_elapsed_time(), game_manager.get_remaining_time()]

	# Lower plane audio when YouTube starts
	plane_audio.volume_db = -20.0

	# Show YouTube screen (web export only)
	if OS.has_feature("web"):
		JavaScriptBridge.eval("showYouTubeScreen()")

func _on_phase_changed(new_phase):
	_update_phase_display(new_phase)

func _update_phase_display(phase):
	match phase:
		game_manager.GamePhase.JETBRIDGE:
			phase_label.text = phase_texts[0]
			prompt_label.text = "Walk to the end of the jetbridge (WASD to move)"
		game_manager.GamePhase.AISLE:
			phase_label.text = phase_texts[1]
			prompt_label.text = "Walk down the aisle to your seat"
		game_manager.GamePhase.SEATED:
			phase_label.text = phase_texts[2]
			prompt_label.text = "Press E to sit down"
		game_manager.GamePhase.FLIGHT_IN_PROGRESS:
			prompt_label.text = "Just... sit there. For 8 hours."
		game_manager.GamePhase.VICTORY:
			phase_label.text = phase_texts[4]

func _on_flight_time_updated(elapsed: float, remaining: float):
	time_label.text = "Elapsed: %s\nRemaining: %s" % [game_manager.get_elapsed_time(), game_manager.get_remaining_time()]
	phase_label.text = phase_texts[3] % game_manager.get_remaining_time()

func _on_game_won():
	win_screen.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	plane_audio.stop()

func _on_jetbridge_audio_finished():
	# Loop jetbridge audio if we're still in jetbridge phase
	if game_manager.current_phase == game_manager.GamePhase.JETBRIDGE:
		jetbridge_audio.play()

func _on_plane_audio_finished():
	# Loop plane audio if we're in aisle, seated, or flight phases
	if game_manager.current_phase in [game_manager.GamePhase.AISLE, game_manager.GamePhase.SEATED, game_manager.GamePhase.FLIGHT_IN_PROGRESS]:
		plane_audio.play()
