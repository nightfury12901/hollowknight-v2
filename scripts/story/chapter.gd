extends RefCounted
## What every chapter can say. See story.gd for what each part is.

const V := "VOICE"
const K := "KAEL"
var s        # story.gd
var g        # the game
var c        # cinematic.gd

func places() -> Array: return []
func glimpses() -> Array: return []
func meets() -> Array: return []           # encounters that have a meeting scene "meet_<id>"
func shots(_id: String) -> Array: return []
func furnish() -> void: pass
func flag(_id: String) -> void: pass
func fight_over() -> void: pass
func tick(_kael: Vector3) -> void: pass
func frame(_delta: float) -> void: pass
func hushes(_kael: Vector3) -> bool: return false

func gy(x: float, z: float) -> Vector3: return Vector3(x, g.kit.gy(x, z), z)
## The way from a to b, flat, as the turn of a body that faces it.
func toward(a: Vector3, b: Vector3) -> float: return atan2(-(b.x - a.x), -(b.z - a.z))

## A small thing made of one of the project's own pieces or a plain shape with a material.
func thing(parent: Node, mesh: Mesh, at: Transform3D, col: Color, rough := 0.8, metal := 0.0, glow := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = glow
	mi.material_override = m
	parent.add_child(mi)
	mi.transform = at
	return mi

func lathe(profile: PackedVector2Array, n := 20) -> ArrayMesh:      # a turned shape: cups, stems
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in profile.size() - 1:
		for j in n:
			var a := TAU * j / n
			var b := TAU * (j + 1) / n
			var p := func(q: Vector2, w: float) -> Vector3: return Vector3(cos(w) * q.x, q.y, sin(w) * q.x)
			for v in [p.call(profile[i], a), p.call(profile[i + 1], b), p.call(profile[i + 1], a), p.call(profile[i], a), p.call(profile[i], b), p.call(profile[i + 1], b)]:
				st.set_smooth_group(0)
				st.add_vertex(v)
	st.index()
	st.generate_normals()
	return st.commit()

func cup() -> ArrayMesh:
	return lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.028, 0.0), Vector2(0.036, 0.035), Vector2(0.040, 0.092), Vector2(0.036, 0.092), Vector2(0.032, 0.022), Vector2(0.0, 0.014)]))

## The kael_model's own bones, in the world.
func bone(n: String) -> Transform3D:
	var km = g.kael_model
	return km.sk.global_transform * km.sk.get_bone_global_pose(int(km.bone[n]))

## His face: [where, which way it looks, which way is up for it].
func face() -> Array:
	var km = g.kael_model
	var i := int(km.bone["head"])
	var turn: Basis = (km.sk.global_transform.basis * km.sk.get_bone_global_pose(i).basis * km.sk.get_bone_global_rest(i).basis.inverse()).orthonormalized()
	return [km.sk.global_transform * km.sk.get_bone_global_pose(i).origin + turn * Vector3(0, 0.085, 0.07), turn * Vector3.BACK, turn * Vector3.UP]

## A lens on his face from `d` metres, `a` degrees round to his left, `h` up.
func on_face(d: float, a := 25.0, h := 0.0) -> Array:
	var f := face()
	var n: Vector3 = f[1]
	var flat := (n * Vector3(1, 0, 1)).normalized() if absf(n.y) < 0.8 else n
	var p: Vector3 = f[0]
	return [p + flat.rotated(Vector3.UP, deg_to_rad(a)) * d + Vector3.UP * h, p]
