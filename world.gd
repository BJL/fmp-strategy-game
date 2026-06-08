## World — top-level scene script.
## Bootstraps the environment, camera, and procedural hex map.
extends Node3D

const MAP_RADIUS: int = 24  # hex disc radius (tiles = 3*r^2 + 3*r + 1)
const MAP_SEED:   int = 42  # change to get a different layout

var hex_grid: HexGrid
var map_generator: MapGenerator
var tide_manager: TideManager
var water_surface: WaterSurface
var turn_manager: TurnManager
var hud: HudOverlay
var day_night: DayNightManager

var _sun: DirectionalLight3D
var _world_env: WorldEnvironment


func _ready() -> void:
	_setup_environment()
	_setup_lighting()
	_setup_camera()
	_generate_map()
	_setup_tide()
	_setup_turns()
	_setup_day_night()
	_setup_hud()
	print("[FMP] Map ready — %d tiles, radius %d, seed %d" \
		% [hex_grid.tile_count(), MAP_RADIUS, MAP_SEED])


# ---------------------------------------------------------------------------
# Setup helpers
# ---------------------------------------------------------------------------

func _setup_environment() -> void:
	var env := Environment.new()
	env.background_mode        = Environment.BG_COLOR
	env.background_color       = Color(0.07, 0.07, 0.12)
	env.ambient_light_source   = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color    = Color(0.50, 0.55, 0.62)
	env.ambient_light_energy   = 0.55

	_world_env = WorldEnvironment.new()
	_world_env.environment = env
	add_child(_world_env)


func _setup_lighting() -> void:
	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-50.0, -35.0, 0.0)
	_sun.light_energy     = 1.4
	_sun.shadow_enabled   = true
	add_child(_sun)


func _setup_camera() -> void:
	var camera := CameraController.new()
	camera.name = "Camera"
	add_child(camera)


func _generate_map() -> void:
	hex_grid = HexGrid.new()
	hex_grid.name = "HexGrid"
	add_child(hex_grid)

	map_generator = MapGenerator.new()
	map_generator.generate(hex_grid, MAP_RADIUS, MAP_SEED)


func _setup_tide() -> void:
	water_surface = WaterSurface.new()
	water_surface.name = "WaterSurface"
	add_child(water_surface)

	tide_manager = TideManager.new()
	tide_manager.name = "TideManager"
	add_child(tide_manager)
	tide_manager.tide_updated.connect(water_surface.update_tide)


## TurnManager must be created after TideManager so the connection order is correct.
func _setup_turns() -> void:
	turn_manager = TurnManager.new()
	turn_manager.name = "TurnManager"
	add_child(turn_manager)
	# Each time a turn ends, advance the tide by one step.
	turn_manager.turn_ended.connect(tide_manager.advance)
	turn_manager.turn_ended.connect(_on_turn_ended)


func _setup_day_night() -> void:
	day_night = DayNightManager.new()
	day_night.name = "DayNightManager"
	day_night.sun       = _sun
	day_night.world_env = _world_env
	add_child(day_night)
	turn_manager.turn_ended.connect(day_night.advance)


func _setup_hud() -> void:
	hud = HudOverlay.new()
	hud.name = "HUD"
	add_child(hud)
	# Connect tide changes so the HUD updates immediately when level changes.
	tide_manager.tide_updated.connect(_on_tide_updated)
	_refresh_hud()


func _on_turn_ended(_turn: int) -> void:
	_refresh_hud()


func _on_tide_updated(_level: int) -> void:
	_refresh_hud()


func _refresh_hud() -> void:
	hud.refresh(
		turn_manager.turn_number,
		tide_manager.day,
		tide_manager.day_turn,
		tide_manager.current_level,
		tide_manager.tide_label(),
		tide_manager.turns_until_high(),
		tide_manager.level_at_next_high(),
		tide_manager.turns_until_low(),
		tide_manager.level_at_next_low(),
		day_night.phase
	)
