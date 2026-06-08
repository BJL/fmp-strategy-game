## WaterSurface — a full-map translucent disc representing the sea surface.
## Its Y position tracks the current sea level emitted by TideManager.
## Tiles with level <= current tide_level are submerged under this disc.
class_name WaterSurface
extends MeshInstance3D


func _ready() -> void:
	var cyl := CylinderMesh.new()
	cyl.top_radius      = 100.0
	cyl.bottom_radius   = 100.0
	cyl.height          = 0.04
	cyl.radial_segments = 64
	cyl.rings           = 1
	self.mesh = cyl

	var mat := StandardMaterial3D.new()
	mat.albedo_color    = Color(0.10, 0.38, 0.78, 0.70)
	mat.transparency    = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness       = 0.05
	mat.metallic        = 0.20
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS
	mat.cull_mode       = BaseMaterial3D.CULL_DISABLED
	material_override   = mat


## Called by TideManager.tide_updated signal.
## tide_level is an integer tile level; multiply by LEVEL_STEP for world Y.
func update_tide(tide_level: int) -> void:
	position.y = tide_level * GameData.LEVEL_STEP
