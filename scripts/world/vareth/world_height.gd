extends RefCounted
## Ground height for the whole connected world: the Sanctuary's imported terrain east of the
## seam, Vareth's generated terrain west of it. The game uses this wherever it used the
## Sanctuary HeightField, so gravity, spawning, camera and underground checks work in both.

const SEAM_X := -131.0

var sanctuary  # HeightField (sanctuary/height_field.gd)
var vareth     # VarethTerrain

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
		return maxf(sanctuary.max_h, 80.0)

func height_at(x: float, z: float) -> float:
	if x < SEAM_X and vareth != null:
		return vareth.height_at(x, z)
	return sanctuary.height_at(x, z)

func footprint_range(center: Vector3, half_x: float, half_z: float, yaw: float = 0.0) -> Vector2:
	if center.x < SEAM_X and vareth != null:
		return vareth.footprint_range(center, half_x, half_z, yaw)
	return sanctuary.footprint_range(center, half_x, half_z, yaw)
