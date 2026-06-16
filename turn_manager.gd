## TurnManager — drives the turn cycle for the whole game.
##
## Auto-advances every AUTO_TURN_SECONDS seconds.
## Space or Enter also ends the current turn immediately.
class_name TurnManager
extends Node

signal turn_started(turn_number: int)
signal turn_ended(turn_number: int)

## Seconds between automatic turn advances (set to 0 to disable).
const AUTO_TURN_SECONDS: float = 1.5

var turn_number: int = 1

@onready var _timer: Timer = _make_timer()


func _ready() -> void:
	turn_started.emit(turn_number)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed and not key.echo:
			if key.keycode == KEY_SPACE or key.keycode == KEY_ENTER:
				_timer.stop()
				end_turn()
				_timer.start()


## Manually advance to the next turn (also called by the auto-timer).
func end_turn() -> void:
	turn_ended.emit(turn_number)
	turn_number += 1
	print("[TurnManager] Turn %d" % turn_number)
	turn_started.emit(turn_number)


## Stop the auto-advance timer (called when the game is over).
func pause() -> void:
	_timer.stop()


func _make_timer() -> Timer:
	var t := Timer.new()
	t.wait_time = AUTO_TURN_SECONDS
	t.autostart = AUTO_TURN_SECONDS > 0.0
	t.timeout.connect(end_turn)
	add_child(t)
	return t
