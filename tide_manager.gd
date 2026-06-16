## TideManager — tide keyed to the 24-turn day cycle.
##
## Day cycle  : TURNS_PER_DAY = 24 turns
## Tide cycle : HIGH every 12 turns (half a day), LOW at turns 0 and 24.
## Tide does NOT change every turn — it only updates when the computed
## integer level differs from the previous one (smooth step across the cycle).
##
## Spring/neap modulation runs over DAYS_PER_SPRING_NEAP days.
## Full range:
##   Spring high : +2   Spring low : -1
##   Neap   high : +1   Neap   low :  0
class_name TideManager
extends Node

## Emitted only when the integer level actually changes.
signal tide_updated(tide_level: int)

## Turns in one full day.
const TURNS_PER_DAY: int           = 24
## Days per spring/neap cycle.
const DAYS_PER_SPRING_NEAP: int    = 14
## Mean sea level in tile-level units.
const TIDE_MEAN_LEVEL: float       = 0.5
## Half-amplitude at neap tide.
const NEAP_AMPLITUDE: float        = 0.5
## Half-amplitude at spring tide.
const SPRING_AMPLITUDE: float      = 1.5

## Current integer tide level (-1 … +2).
var current_level: int = 0
## Turn within the current day (0 … TURNS_PER_DAY-1).
var day_turn: int = 0
## Completed day count (starts at 0).
var day: int = 0

var _turn: int = 0   # global turn counter


func _ready() -> void:
	current_level = _compute_level(_turn)
	tide_updated.emit(current_level)


## Called each turn via TurnManager.turn_ended.
func advance(turn_number: int) -> void:
	_turn    = turn_number
	@warning_ignore("integer_division")
	day      = _turn / TURNS_PER_DAY
	day_turn = _turn % TURNS_PER_DAY

	var new_level: int = _compute_level(_turn)
	if new_level != current_level:
		current_level = new_level
		tide_updated.emit(current_level)


## Human-readable tide state label.
func tide_label() -> String:
	var next: int = _compute_level(_turn + 1)
	if next > current_level:
		return "Rising"
	if next < current_level:
		return "Falling"
	var peak: int = _compute_level(_turn + TURNS_PER_DAY % 4)
	return "High tide" if peak <= current_level else "Low tide"


## Turns until the next high-tide peak (local sine maximum).
func turns_until_high() -> int:
	for i: int in range(1, TURNS_PER_DAY * 2 + 1):
		if _tide_sine(_turn + i) >= _tide_sine(_turn + i - 1) \
				and _tide_sine(_turn + i) > _tide_sine(_turn + i + 1):
			return i
	@warning_ignore("integer_division")
	return TURNS_PER_DAY / 2


## Integer tide level at the next high-tide peak.
func level_at_next_high() -> int:
	return _compute_level(_turn + turns_until_high())


## Turns until the next low-tide trough (local sine minimum).
func turns_until_low() -> int:
	for i: int in range(1, TURNS_PER_DAY * 2 + 1):
		if _tide_sine(_turn + i) <= _tide_sine(_turn + i - 1) \
				and _tide_sine(_turn + i) < _tide_sine(_turn + i + 1):
			return i
	@warning_ignore("integer_division")
	return TURNS_PER_DAY / 2


## Integer tide level at the next low-tide trough.
func level_at_next_low() -> int:
	return _compute_level(_turn + turns_until_low())


## Predicted integer tide level *turns_ahead* turns in the future.
func predicted_level(turns_ahead: int) -> int:
	return _compute_level(_turn + turns_ahead)


# ---------------------------------------------------------------------------
# Private
# ---------------------------------------------------------------------------

## Raw (unrounded) tide value at a given step — used for peak/trough detection.
func _tide_sine(step: int) -> float:
	var tide_phase: float   = step * TAU / (TURNS_PER_DAY * 0.5)
	var spring_phase: float = step * TAU / (TURNS_PER_DAY * DAYS_PER_SPRING_NEAP)
	var spring_factor: float = (1.0 + sin(spring_phase)) * 0.5
	var amplitude: float = lerpf(NEAP_AMPLITUDE, SPRING_AMPLITUDE, spring_factor)
	return TIDE_MEAN_LEVEL + amplitude * sin(tide_phase)


func _compute_level(step: int) -> int:
	return roundi(_tide_sine(step))
