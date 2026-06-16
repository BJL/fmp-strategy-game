## HexTile — one cell of the hex map.
## Stores axial coordinates (q, r) and terrain type,
## and builds its own 3-D visual (extruded hexagonal prism).
class_name HexTile
extends Node3D

# Axial grid coordinates
var q: int = 0
var r: int = 0
var terrain: GameData.TerrainType = GameData.TerrainType.PLAINS
## Integer level from TILE_LEVEL_MIN (deep seafloor) to TILE_LEVEL_MAX (high peak).
## Determines the tile's world-space Y baseline: position.y = level * LEVEL_STEP.
var level: int = 0

## Building placed on this tile, or null if none.
var building: Building = null

# Kept for runtime interaction (highlighting, selection, etc.)
var _mesh_instance: MeshInstance3D


## Initialise data and spawn the visual mesh.
func setup(
		tile_q: int, tile_r: int,
		tile_terrain: GameData.TerrainType, tile_level: int = 0) -> void:
	q = tile_q
	r = tile_r
	terrain = tile_terrain
	level = tile_level
	_build_visual()


## Spawn a building on this tile.  rng is provided by the caller for determinism.
func spawn_building(rng: RandomNumberGenerator) -> void:
	var base_y: float = level * GameData.LEVEL_STEP + GameData.TERRAIN_PILLAR_HEIGHT[terrain]
	building = Building.new()
	building.setup(base_y, rng)
	add_child(building)


## Replace the tile's albedo (used for selection / highlight feedback).
func set_highlight(color: Color) -> void:
	if _mesh_instance and _mesh_instance.material_override:
		(_mesh_instance.material_override as StandardMaterial3D).albedo_color = color


func reset_color() -> void:
	if _mesh_instance and _mesh_instance.material_override:
		(_mesh_instance.material_override as StandardMaterial3D).albedo_color = \
			GameData.TERRAIN_COLORS[terrain]


# ---------------------------------------------------------------------------
# Private
# ---------------------------------------------------------------------------

func _build_visual() -> void:
	_mesh_instance = MeshInstance3D.new()
	add_child(_mesh_instance)

	# CylinderMesh with 6 radial segments = hexagonal prism.
	var mesh := CylinderMesh.new()
	var radius: float = GameData.HEX_SIZE * GameData.HEX_MESH_RATIO
	# Pillar extends from the world floor up to this tile's surface.
	var floor_y: float = GameData.TILE_LEVEL_MIN * GameData.LEVEL_STEP
	var top_y: float   = level * GameData.LEVEL_STEP + GameData.TERRAIN_PILLAR_HEIGHT[terrain]
	var h: float       = top_y - floor_y
	mesh.top_radius    = radius
	mesh.bottom_radius = radius
	mesh.height        = h
	mesh.radial_segments = 6
	mesh.rings = 1
	_mesh_instance.mesh = mesh

	# Centre the cylinder so its bottom is at floor_y and top at top_y.
	_mesh_instance.position.y = floor_y + h * 0.5

	# The default CylinderMesh first vertex is at +X (flat-top orientation).
	# Rotate 30° so edges face ±Z — aligns with the flat-top axial layout.
	_mesh_instance.rotation_degrees.y = 30.0

	_apply_material()


func _apply_material() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = GameData.TERRAIN_COLORS[terrain]

	match terrain:
		GameData.TerrainType.WATER:
			mat.roughness = 0.08
			mat.metallic  = 0.15
		GameData.TerrainType.METAL_DEPOSIT:
			mat.metallic  = 0.75
			mat.roughness = 0.25
		_:
			mat.roughness = 0.85
			mat.metallic  = 0.0

	_mesh_instance.material_override = mat
