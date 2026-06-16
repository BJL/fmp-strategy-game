## MapGenerator — procedural hex-map generation using layered FastNoiseLite.
##
## Two noise layers drive terrain classification:
##   elevation  →  water / plains / mountains
##   moisture   →  desert / plains / forest / metal deposits
class_name MapGenerator
extends RefCounted

## Probability that an eligible tile (level 3–5) receives a building.
const BUILDING_CHANCE: float = 0.35

var _noise_elevation: FastNoiseLite
var _noise_moisture: FastNoiseLite


func _init() -> void:
	_noise_elevation = FastNoiseLite.new()
	_noise_elevation.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise_elevation.frequency  = 0.08

	_noise_moisture = FastNoiseLite.new()
	_noise_moisture.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise_moisture.frequency  = 0.12

## Populate *grid* with tiles covering a hex disc of the given *radius*.
## Uses cube-coordinate constraint (q + r + s = 0) for a clean disc shape.
func generate(grid: HexGrid, radius: int, map_seed: int = 0) -> void:
	_noise_elevation.seed = map_seed
	_noise_moisture.seed  = map_seed + 1337

	var rng := RandomNumberGenerator.new()
	rng.seed = map_seed + 7919

	for q: int in range(-radius, radius + 1):
		var r_min: int = maxi(-radius, -q - radius)
		var r_max: int = mini( radius, -q + radius)
		for r: int in range(r_min, r_max + 1):
			var elev: float  = _noise_elevation.get_noise_2d(float(q), float(r))
			var moist: float = _noise_moisture.get_noise_2d(float(q), float(r))
			var lv: int = _elevation_to_level(elev)
			var tile: HexTile = grid.add_tile(q, r, _classify(lv, moist), lv)
			if lv >= 3 and rng.randf() < BUILDING_CHANCE:
				tile.spawn_building(rng)


# ---------------------------------------------------------------------------
# Private
# ---------------------------------------------------------------------------

## Map noise elevation (≈ −1 … +1) to an integer tile level.
## Bias of +2.5 shifts the water/land threshold to elev ≤ −0.4,
## giving approximately 70% land tiles and 30% water.
func _elevation_to_level(elev: float) -> int:
	return clampi(int(round(elev * 5.0 + 1.5)), GameData.TILE_LEVEL_MIN, GameData.TILE_LEVEL_MAX)


## Assign terrain type from integer level and moisture noise.
## Levels ≤ 0 become seafloor (WATER); high-level tiles become mountains.
func _classify(lv: int, moist: float) -> GameData.TerrainType:
	if lv <= 0:
		return GameData.TerrainType.WATER
	if lv >= 5 or (lv == 4 and moist > -0.10):
		return GameData.TerrainType.MOUNTAINS
	if moist < -0.30:
		return GameData.TerrainType.DESERT
	if moist > 0.28:
		return GameData.TerrainType.FOREST
	if lv >= 3 and absf(moist) < 0.12:
		return GameData.TerrainType.METAL_DEPOSIT
	return GameData.TerrainType.PLAINS
