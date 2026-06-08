## HexGrid — manages the collection of HexTile nodes and
## converts between axial coordinates and world positions.
##
## Coordinate system: flat-top axial (q, r).
## World conversion (HEX_SIZE = circumradius R):
##   x = R * 1.5 * q
##   z = R * (sqrt(3) * r  +  sqrt(3)/2 * q)
## All six neighbours of (q, r) are exactly sqrt(3)*R world-units away.
class_name HexGrid
extends Node3D

# Dictionary<Vector2i, HexTile> — axial key → tile node
var _tiles: Dictionary = {}


# ---------------------------------------------------------------------------
# Public API
# ---------------------------------------------------------------------------

## Spawn and register a tile at axial position (q, r).
func add_tile(q: int, r: int, terrain: GameData.TerrainType, level: int = 0) -> HexTile:
	var tile := HexTile.new()
	add_child(tile)
	tile.name = "Tile_%d_%d" % [q, r]
	tile.setup(q, r, terrain, level)
	var xz: Vector3 = axial_to_world(q, r)
	tile.position = Vector3(xz.x, 0.0, xz.z)
	_tiles[Vector2i(q, r)] = tile
	return tile


## Return the tile at axial (q, r), or null if absent.
func get_tile(q: int, r: int) -> HexTile:
	return _tiles.get(Vector2i(q, r), null)


## All registered tiles as an Array[HexTile].
func get_all_tiles() -> Array[HexTile]:
	var result: Array[HexTile] = []
	for tile: HexTile in _tiles.values():
		result.append(tile)
	return result


func tile_count() -> int:
	return _tiles.size()


## Convert axial coordinates to a 3-D world position (y = 0).
func axial_to_world(q: int, r: int) -> Vector3:
	var s: float = GameData.HEX_SIZE
	var wx: float = s * 1.5 * q
	var wz: float = s * (sqrt(3.0) * r + sqrt(3.0) * 0.5 * q)
	return Vector3(wx, 0.0, wz)


## Convert a world XZ position back to the nearest axial tile key.
func world_to_axial(world_pos: Vector3) -> Vector2i:
	var s: float = GameData.HEX_SIZE
	var fq: float = (2.0 / 3.0 * world_pos.x) / s
	var fr: float = (-1.0 / 3.0 * world_pos.x + sqrt(3.0) / 3.0 * world_pos.z) / s
	return _axial_round(fq, fr)


## The six axial direction vectors for neighbour lookup.
const DIRECTIONS: Array[Vector2i] = [
	Vector2i( 1,  0), Vector2i( 1, -1), Vector2i( 0, -1),
	Vector2i(-1,  0), Vector2i(-1,  1), Vector2i( 0,  1),
]


## Return all existing neighbour tiles of (q, r).
func get_neighbours(q: int, r: int) -> Array[HexTile]:
	var result: Array[HexTile] = []
	for d: Vector2i in DIRECTIONS:
		var t: HexTile = get_tile(q + d.x, r + d.y)
		if t != null:
			result.append(t)
	return result


# ---------------------------------------------------------------------------
# Private
# ---------------------------------------------------------------------------

func _axial_round(fq: float, fr: float) -> Vector2i:
	var fs: float = -fq - fr
	var rq: int = roundi(fq)
	var rr: int = roundi(fr)
	var rs: int = roundi(fs)
	var dq: float = absf(rq - fq)
	var dr: float = absf(rr - fr)
	var ds: float = absf(rs - fs)
	if dq > dr and dq > ds:
		rq = -rr - rs
	elif dr > ds:
		rr = -rq - rs
	return Vector2i(rq, rr)
