## World — top-level scene script.
## Bootstraps the environment, camera, and procedural hex map.
extends Node3D

const MAP_RADIUS: int = 24  # hex disc radius (tiles = 3*r^2 + 3*r + 1)
const MAP_SEED:   int = 42  # change to get a different layout

## Axial-coordinate spawn centres — one per cardinal extreme of the hex disc.
## RED = +q axis, BLUE = -q axis, GREEN = -r axis, YELLOW = +r axis.
const FACTION_SPAWN_TARGETS: Dictionary = {
	GameData.Faction.RED:    Vector2i( MAP_RADIUS,        0),
	GameData.Faction.BLUE:   Vector2i(-MAP_RADIUS,        0),
	GameData.Faction.GREEN:  Vector2i(       0, -MAP_RADIUS),
	GameData.Faction.YELLOW: Vector2i(       0,  MAP_RADIUS),
}

var hex_grid: HexGrid
var map_generator: MapGenerator
var tide_manager: TideManager
var water_surface: WaterSurface
var turn_manager: TurnManager
var hud: HudOverlay
var day_night: DayNightManager

var _sun: DirectionalLight3D
var _world_env: WorldEnvironment
var _units: Array[Unit] = []
var _game_over: bool = false
var _combat_rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_setup_environment()
	_setup_lighting()
	_setup_camera()
	_generate_map()
	_setup_tide()
	_setup_turns()
	_setup_day_night()
	_setup_buildings()
	_setup_units()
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


## Connect building lights to the day/night cycle and set the correct initial state.
func _setup_buildings() -> void:
	day_night.time_of_day_changed.connect(_on_time_of_day_changed)
	_on_time_of_day_changed(day_night.phase)


## Spawn GameData.UNITS_PER_FACTION units for each faction near its corner.
func _setup_units() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = MAP_SEED + 31337
	# Build a list of all dry (non-water) tiles once.
	var passable: Array[HexTile] = []
	for t: HexTile in hex_grid.get_all_tiles():
		if t.terrain != GameData.TerrainType.WATER:
			passable.append(t)

	var unit_index: int = 0
	for faction: GameData.Faction in GameData.Faction.values():
		var target: Vector2i = FACTION_SPAWN_TARGETS[faction]
		# Sort passable tiles by axial distance to the faction's spawn centre.
		var sorted_tiles: Array[HexTile] = passable.duplicate()
		sorted_tiles.sort_custom(func(a: HexTile, b: HexTile) -> bool:
			return _axial_dist(Vector2i(a.q, a.r), target) \
				 < _axial_dist(Vector2i(b.q, b.r), target)
		)
		var spawned: int = 0
		for tile: HexTile in sorted_tiles:
			if spawned >= GameData.UNITS_PER_FACTION:
				break
			# Skip tiles already occupied by another unit.
			var occupied: bool = false
			for u: Unit in _units:
				if u.current_tile == tile:
					occupied = true
					break
			if occupied:
				continue
			var unit := Unit.new()
			unit.name = "Unit_%d" % unit_index
			add_child(unit)
			unit.setup(tile, hex_grid, rng, tide_manager, faction)
			_units.append(unit)
			unit_index += 1
			spawned += 1


func _setup_hud() -> void:
	hud = HudOverlay.new()
	hud.name = "HUD"
	add_child(hud)
	# Connect tide changes so the HUD updates immediately when level changes.
	tide_manager.tide_updated.connect(_on_tide_updated)
	_refresh_hud()


func _on_turn_ended(_turn: int) -> void:
	if _game_over:
		return
	var alive: Array[Unit] = _units.filter(func(u: Unit) -> bool: return u.is_alive())

	# 1. Movement phase.
	# Each unit either ATTACKS (if already adjacent to an enemy) or MOVES.
	# Build a live occupied set so no two units step onto the same tile.
	var occupied: Dictionary = {}
	for u: Unit in alive:
		occupied[Vector2i(u.current_tile.q, u.current_tile.r)] = true

	for unit: Unit in alive:
		# Skip movement if an adjacent enemy is already reachable — attack instead.
		if _has_adjacent_enemy(unit, alive):
			continue
		# Free the unit's current tile, move, then mark the new tile.
		occupied.erase(Vector2i(unit.current_tile.q, unit.current_tile.r))
		var target: HexTile = _nearest_enemy_tile(unit, alive)
		unit.advance(target, occupied)
		occupied[Vector2i(unit.current_tile.q, unit.current_tile.r)] = true

	# 2. Combat phase — adjacent enemy pairs exchange damage.
	_process_combat()
	# 3. Remove dead units.
	_cleanup_dead()
	# 4. Victory check.
	_check_victory()
	_refresh_hud()


## Return true when *unit* has at least one enemy unit on a directly adjacent tile.
func _has_adjacent_enemy(unit: Unit, alive: Array[Unit]) -> bool:
	var neighbours: Array[HexTile] = hex_grid.get_neighbours(
		unit.current_tile.q, unit.current_tile.r)
	for other: Unit in alive:
		if other.faction != unit.faction and other.current_tile in neighbours:
			return true
	return false


## Return the tile of the closest living enemy unit, or null.
func _nearest_enemy_tile(unit: Unit, alive: Array[Unit]) -> HexTile:
	var best_tile: HexTile = null
	var best_dist: int = 999999
	for other: Unit in alive:
		if other.faction == unit.faction or other == unit:
			continue
		var d: int = _axial_dist(
			Vector2i(unit.current_tile.q, unit.current_tile.r),
			Vector2i(other.current_tile.q, other.current_tile.r)
		)
		if d < best_dist:
			best_dist = d
			best_tile = other.current_tile
	var flood: int = maxi(tide_manager.current_level, tide_manager.predicted_level(1))
	# Don't pass a flooded tile as target.
	if best_tile != null and best_tile.level <= flood:
		return null
	return best_tile


## Resolve one round of adjacent combat.
## Each unit independently attacks every adjacent enemy with a random hit roll.
## Multiple units may gang up on one target — each rolls separately.
func _process_combat() -> void:
	var alive: Array[Unit] = _units.filter(func(u: Unit) -> bool: return u.is_alive())
	for attacker: Unit in alive:
		if not attacker.is_alive():
			continue
		var neighbours: Array[HexTile] = hex_grid.get_neighbours(
			attacker.current_tile.q, attacker.current_tile.r)
		for defender: Unit in alive:
			if defender == attacker or defender.faction == attacker.faction:
				continue
			if not defender.is_alive():
				continue
			if not defender.current_tile in neighbours:
				continue
			# Random hit roll — each attacker rolls independently.
			if _combat_rng.randf() < GameData.COMBAT_HIT_CHANCE:
				defender.take_damage(GameData.COMBAT_DAMAGE)
				var mid: Vector3 = (attacker.position + defender.position) * 0.5
				_spawn_combat_particles(mid)


## Remove units that have died and free their nodes.
func _cleanup_dead() -> void:
	var dead: Array[Unit] = _units.filter(func(u: Unit) -> bool: return not u.is_alive())
	for u: Unit in dead:
		_units.erase(u)
		u.queue_free()


## Spawn a burst of glowing spark particles at *pos* to represent a fight.
func _spawn_combat_particles(pos: Vector3) -> void:
	var gp := GPUParticles3D.new()
	gp.position    = pos + Vector3(0.0, 0.15, 0.0)
	gp.amount      = 24
	gp.lifetime    = 0.55
	gp.one_shot    = true
	gp.explosiveness = 0.85
	gp.emitting    = false  # will be started after setup

	var pm := ParticleProcessMaterial.new()
	pm.emission_shape         = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.08
	pm.direction              = Vector3(0.0, 1.0, 0.0)
	pm.spread                 = 60.0
	pm.initial_velocity_min   = 1.2
	pm.initial_velocity_max   = 3.0
	pm.gravity                = Vector3(0.0, -4.0, 0.0)
	pm.scale_min              = 0.05
	pm.scale_max              = 0.12
	pm.color                  = Color(1.0, 0.92, 0.30, 1.0)
	gp.process_material = pm

	var spark_mesh := SphereMesh.new()
	spark_mesh.radius = 0.04
	spark_mesh.height = 0.08
	var spark_mat := StandardMaterial3D.new()
	spark_mat.albedo_color            = Color(1.0, 0.90, 0.25)
	spark_mat.emission_enabled        = true
	spark_mat.emission                = Color(1.0, 0.75, 0.10)
	spark_mat.emission_energy_multiplier = 4.0
	spark_mesh.material               = spark_mat
	gp.draw_pass_1 = spark_mesh

	add_child(gp)
	gp.emitting = true
	get_tree().create_timer(gp.lifetime + 0.15).timeout.connect(gp.queue_free)


## Check if only one faction remains; print/announce winner.
func _check_victory() -> void:
	if _game_over:
		return
	var factions_alive: Array = []
	for u: Unit in _units:
		if u.is_alive() and not factions_alive.has(u.faction):
			factions_alive.append(u.faction)
	if factions_alive.size() <= 1:
		_game_over = true
		var winner: String = "Nobody"
		if factions_alive.size() == 1:
			winner = GameData.FACTION_NAMES[factions_alive[0]]
		print("[FMP] GAME OVER — %s wins!" % winner)
		hud.show_winner(winner,
			"" if factions_alive.is_empty() else GameData.FACTION_HUD_COLORS[factions_alive[0]])
		turn_manager.pause()


## Axial hex distance between two axial positions.
static func _axial_dist(a: Vector2i, b: Vector2i) -> int:
	return (abs(a.x - b.x) + abs(a.y - b.y) + abs(a.x + a.y - b.x - b.y)) / 2


func _on_tide_updated(_level: int) -> void:
	_refresh_hud()


func _on_time_of_day_changed(new_phase: String) -> void:
	var is_night: bool = new_phase == "Night"
	for tile: HexTile in hex_grid.get_all_tiles():
		if tile.building != null:
			tile.building.set_night_lights(is_night)


func _refresh_hud() -> void:
	# Build faction status: Dictionary<Faction, Array[Unit]> mapping each faction
	# to its surviving units.
	var faction_units: Dictionary = {}
	for f: GameData.Faction in GameData.Faction.values():
		faction_units[f] = []
	for u: Unit in _units:
		if u.is_alive():
			faction_units[u.faction].append(u)
			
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
		day_night.phase,
		faction_units
	)
