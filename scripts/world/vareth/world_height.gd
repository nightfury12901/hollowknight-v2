extends RefCounted
## Ground height for the whole connected world: the Sanctuary's imported terrain east of the
## seam, Vareth's generated terrain west of it. The game uses this wherever it used the
## Sanctuary HeightField, so gravity, spawning, camera and underground checks work in both.

const SEAM_X := -131.0
const EAST_X := 131.0     # Aetherion's escarpment begins

var sanctuary  # HeightField (sanctuary/height_field.gd)
var vareth     # VarethTerrain
var aetherion  # AetherionTerrain (null with --no-aetherion)
var far        # far_terrain.gd of the far region that is open, if one is
const FAR_Z := 600.0

func _init(sanctuary_hf, vareth_terrain) -> void:
	sanctuary = sanctuary_hf
	vareth = vareth_terrain

var ready: bool:
	get:
		return sanctuary != null and sanctuary.ready

var min_h: float:
	get:
		return minf(sanctuary.min_h, -40.0)

var max_h: float:
	get:
		return maxf(sanctuary.max_h, 240.0 if aetherion != null else 80.0)

func height_at(x: float, z: float) -> float:
	if z > FAR_Z and far != null:
		return far.height_at(x, z)
	if x < SEAM_X and vareth != null:
		return vareth.height_at(x, z)
	if x > EAST_X and aetherion != null:
		return aetherion.height_at(x, z)
	return sanctuary.height_at(x, z)

func footprint_range(center: Vector3, half_x: float, half_z: float, yaw: float = 0.0) -> Vector2:
	if center.z > FAR_Z and far != null:
		return far.footprint_range(center, half_x, half_z, yaw)
	if center.x < SEAM_X and vareth != null:
		return vareth.footprint_range(center, half_x, half_z, yaw)
	if center.x > EAST_X and aetherion != null:
		return aetherion.footprint_range(center, half_x, half_z, yaw)
	return sanctuary.footprint_range(center, half_x, half_z, yaw)
