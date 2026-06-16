## DayNightManager — animates sun and sky colour each turn to simulate a day/night cycle.
##
## Keyed to TideManager.TURNS_PER_DAY (24 turns = one day).
## hour 0 = midnight, hour 6 = sunrise, hour 12 = noon, hour 18 = sunset.
##
## References sun and world_env must be assigned by World BEFORE add_child.
class_name DayNightManager
extends Node

signal time_of_day_changed(phase: String)

## DirectionalLight3D to animate.  Assigned by World before entering the tree.
var sun: DirectionalLight3D
## WorldEnvironment whose Environment resource is mutated.  Assigned by World.
var world_env: WorldEnvironment

## Current phase label exposed to the HUD.
var phase: String = "Night"

var _day_turn: int = 0


func _ready() -> void:
	_apply(0)


## Called each turn via TurnManager.turn_ended.
func advance(turn_number: int) -> void:
	_day_turn = turn_number % TideManager.TURNS_PER_DAY
	_apply(_day_turn)


# ---------------------------------------------------------------------------
# Private helpers
# ---------------------------------------------------------------------------

## Sun elevation above the horizon in degrees.
## Sine curve peaking at +80° at noon (hour 12), –80° at midnight.
func _elevation(hour: int) -> float:
	return sin((hour - 6.0) / 12.0 * PI) * 80.0


## Strength of the orange horizon glow near sunrise (hour 6) and sunset (hour 18).
func _horizon_glow(hour: int) -> float:
	var d: float = minf(absf(hour - 6.0), absf(hour - 18.0))
	return clampf(1.0 - d / 2.5, 0.0, 1.0)


## Phase name for a given hour.
func _phase_name(hour: int) -> String:
	var p: String
	if hour < 6:       p = "Night"
	elif hour < 8:     p = "Dawn"
	elif hour < 11:    p = "Morning"
	elif hour < 14:    p = "Noon"
	elif hour < 17:    p = "Afternoon"
	elif hour < 19:    p = "Dusk"
	else:              p = "Night"
	return p


## Apply lighting and sky values for the given hour (0–23).
func _apply(hour: int) -> void:
	var elev: float  = _elevation(hour)
	# night_ratio: 1.0 at deep night, 0.0 during full daylight
	var night: float = clampf(-elev / 40.0, 0.0, 0.8)
	var glow: float  = _horizon_glow(hour)

	# -- Directional light (sun) --
	# rotation_degrees.x = –elevation so light points down when sun is high
	sun.rotation_degrees.x = -elev
	sun.light_energy       = clampf(elev / 80.0 * 1.4, 0.0, 1.4)

	var day_white: Color  = Color(1.00, 0.98, 0.95)
	var dawn_orange: Color = Color(1.00, 0.48, 0.12)
	# Blend toward orange only when close to the horizon
	var horizon_blend: float = glow * clampf(1.0 - elev / 30.0, 0.0, 1.0)
	sun.light_color = day_white.lerp(dawn_orange, horizon_blend)

	# -- Ambient light --
	var env: Environment = world_env.environment
	env.ambient_light_energy = lerpf(0.55, 0.10, night)
	env.ambient_light_color  = Color(0.50, 0.55, 0.62).lerp(Color(0.10, 0.12, 0.20), night)

	# -- Background sky colour --
	var sky_day:   Color = Color(0.07, 0.25, 0.55)
	var sky_night: Color = Color(0.02, 0.02, 0.07)
	var sky_glow:  Color = Color(0.28, 0.10, 0.03)
	var sky: Color = sky_day.lerp(sky_night, night)
	# Add warm glow near sunrise/sunset when sun is still near the horizon
	sky = sky.lerp(sky_glow, glow * clampf(1.0 - elev / 20.0, 0.0, 1.0))
	env.background_color = sky

	# -- Phase signal --
	var new_phase: String = _phase_name(hour)
	if new_phase != phase:
		phase = new_phase
		time_of_day_changed.emit(phase)
		print("[DayNight] %s (hour %d, elev %.0f°)" % [phase, hour, elev])
