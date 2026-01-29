extends Node

enum GamePhase {
	JETBRIDGE,
	AISLE,
	SEATED,
	FLIGHT_IN_PROGRESS,
	VICTORY
}

var current_phase: GamePhase = GamePhase.JETBRIDGE
var flight_duration: float = 8.0 * 60.0 * 60.0  # 8 hours in seconds
var flight_time_elapsed: float = 0.0
var flight_started: bool = false

# For testing, you can set this to a smaller value
@export var test_mode: bool = false
@export var test_flight_duration: float = 30.0  # 30 seconds for testing

signal phase_changed(new_phase: GamePhase)
signal flight_time_updated(elapsed: float, remaining: float)
signal game_won

func _ready():
	if test_mode:
		flight_duration = test_flight_duration
		print("TEST MODE: Flight duration set to ", test_flight_duration, " seconds")

func _process(delta):
	if flight_started and current_phase == GamePhase.FLIGHT_IN_PROGRESS:
		flight_time_elapsed += delta
		var remaining = flight_duration - flight_time_elapsed
		flight_time_updated.emit(flight_time_elapsed, remaining)

		if flight_time_elapsed >= flight_duration:
			_win_game()

func advance_phase():
	match current_phase:
		GamePhase.JETBRIDGE:
			current_phase = GamePhase.AISLE
		GamePhase.AISLE:
			current_phase = GamePhase.SEATED
		GamePhase.SEATED:
			current_phase = GamePhase.FLIGHT_IN_PROGRESS
			flight_started = true

	phase_changed.emit(current_phase)
	print("Phase changed to: ", GamePhase.keys()[current_phase])

func _win_game():
	current_phase = GamePhase.VICTORY
	flight_started = false
	game_won.emit()
	print("YOU WIN! You survived an 8-hour flight!")

func format_time(time_in_seconds: float) -> String:
	var hours = int(time_in_seconds / 3600)
	var minutes = int(fmod(time_in_seconds, 3600) / 60)
	var seconds = int(fmod(time_in_seconds, 60))
	return "%02d:%02d:%02d" % [hours, minutes, seconds]

func get_elapsed_time() -> String:
	return format_time(flight_time_elapsed)

func get_remaining_time() -> String:
	return format_time(max(0, flight_duration - flight_time_elapsed))
