## GameData — global constants, enums and lookup tables shared across the game.
class_name GameData

# ---------------------------------------------------------------------------
# Factions
# ---------------------------------------------------------------------------
enum Faction {
	RED,
	BLUE,
	GREEN,
	YELLOW,
}

## Number of units each faction starts with.
const UNITS_PER_FACTION: int = 3

## Hit-points every unit starts with.
const UNIT_MAX_HP: int = 10

## Damage dealt per successful hit.
const COMBAT_DAMAGE: int = 1

## Probability (0–1) that a single attack roll lands.
const COMBAT_HIT_CHANCE: float = 0.65

## Albedo colour for each faction's unit capsule.
const FACTION_COLORS: Dictionary = {
	Faction.RED:    Color(0.90, 0.15, 0.15),
	Faction.BLUE:   Color(0.20, 0.40, 0.95),
	Faction.GREEN:  Color(0.15, 0.75, 0.20),
	Faction.YELLOW: Color(0.90, 0.80, 0.10),
}

## Display name for each faction.
const FACTION_NAMES: Dictionary = {
	Faction.RED:    "Red",
	Faction.BLUE:   "Blue",
	Faction.GREEN:  "Green",
	Faction.YELLOW: "Yellow",
}

## Colour used in the HUD label for each faction.
const FACTION_HUD_COLORS: Dictionary = {
	Faction.RED:    "#e84040",
	Faction.BLUE:   "#4070f0",
	Faction.GREEN:  "#30c040",
	Faction.YELLOW: "#e8cc20",
}

# ---------------------------------------------------------------------------
# Terrain types
# ---------------------------------------------------------------------------
enum TerrainType {
	WATER,
	PLAINS,
	FOREST,
	DESERT,
	MOUNTAINS,
	METAL_DEPOSIT,  # Resource tile inspired by Full Metal Planet
}

# ---------------------------------------------------------------------------
# Visual properties per terrain
# ---------------------------------------------------------------------------

## Albedo colour shown on the tile mesh.
const TERRAIN_COLORS: Dictionary = {
	TerrainType.WATER:        Color(0.13, 0.32, 0.72),
	TerrainType.PLAINS:       Color(0.42, 0.68, 0.22),
	TerrainType.FOREST:       Color(0.10, 0.38, 0.10),
	TerrainType.DESERT:       Color(0.87, 0.76, 0.32),
	TerrainType.MOUNTAINS:    Color(0.55, 0.55, 0.55),
	TerrainType.METAL_DEPOSIT: Color(0.72, 0.42, 0.10),
}

## World-space Y height per integer tile level.
## Level −2 → y = −0.80  |  Level 0 → y = 0.00  |  Level +5 → y = +2.00
const LEVEL_STEP: float   = 0.40
const TILE_LEVEL_MIN: int = -2
const TILE_LEVEL_MAX: int =  5

## Short pillar height sitting on top of the level baseline — purely visual.
const TERRAIN_PILLAR_HEIGHT: Dictionary = {
	TerrainType.WATER:         0.08,
	TerrainType.PLAINS:        0.12,
	TerrainType.FOREST:        0.18,
	TerrainType.DESERT:        0.14,
	TerrainType.MOUNTAINS:     0.30,
	TerrainType.METAL_DEPOSIT: 0.14,
}

## Display name used in UI tooltips.
const TERRAIN_NAMES: Dictionary = {
	TerrainType.WATER:        "Water",
	TerrainType.PLAINS:       "Plains",
	TerrainType.FOREST:       "Forest",
	TerrainType.DESERT:       "Desert",
	TerrainType.MOUNTAINS:    "Mountains",
	TerrainType.METAL_DEPOSIT: "Metal Deposit",
}

# ---------------------------------------------------------------------------
# Hex grid geometry
# ---------------------------------------------------------------------------

## Circumradius of each hex tile (centre → vertex, world units).
const HEX_SIZE: float = 1.0

## Fraction of full radius used for the rendered mesh; leaves a visible gap.
const HEX_MESH_RATIO: float = 0.94
