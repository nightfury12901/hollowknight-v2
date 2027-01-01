extends "res://scripts/story/chapter.gd"
## What Chapters 7, 8 and 9 share: people put into a scene, lenses on faces, and Kael going thin.

const Z := 3100.0
const LAND := Vector3(0, 33.2, 3498.0)
const A := "AERA"
const HK := "HOLLOW KING"
const Actor := preload("res://scripts/story/actor.gd")
const AsAera := preload("res://scripts/story/as_aera.gd")
const Helped := preload("res://scripts/story/helped.gd")
const Crown := preload("res://scripts/world/depths/crown.gd")
const UP := Vector3.UP

static func w(x: float, y: float, z: float) -> Vector3: return Vector3(x, y, z + Z)
func here() -> bool: return g.far != null and g.far.ID == "depths"
func has(f: String) -> bool: return GameState.has_flag(f)
func hushes(_kael: Vector3) -> bool: return has("powers.taken")

func _yaw(d: Vector3) -> float: return atan2(-d.x, -d.z)
func _on(who, d: Vector3, dist: float, a := 24.0, up := 0.0) -> Array:
	var p: Vector3 = who.bone_at("head") + UP * 0.09 if is_instance_valid(who) else s.kael() + UP * 1.7
	return [p + d.rotated(UP, deg_to_rad(a)) * dist + UP * up, p]
func _lamp(p: Vector3, col: Color, energy: float, reach := 7.0) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = reach
	g.world_root.add_child(l)
	l.global_position = p
	c.actors.append(l)
	return l
func _node(p: Vector3) -> Node3D:
	var n := Node3D.new()
	g.world_root.add_child(n)
	n.global_position = p
	c.actors.append(n)
	return n
func _who(kind: String, p: Vector3, yaw: float, clip := "Idle", size := 1.0):
	var n = Actor.new()
	g.world_root.add_child(n)
	n.process_mode = Node.PROCESS_MODE_ALWAYS
	if not n.setup(kind, "", size):
		n.queue_free()
		return null
	n.at(p, yaw)
	n.play(clip, 0.0, 1.0, true, fmod(absf(p.x * 0.37 + p.z * 0.61), 0.9))
	c.actors.append(n)
	return n
func _her(n, clip := "", mood := {}, tears := 0.0, loop := true, rate := 0.7) -> void:
	if n == null or not is_instance_valid(n): return
	if clip != "" and n.has(clip): n.play(clip, 0.5, 1.0, loop)
	n.feel(mood, rate)
	n.weep(tears)
func _blink(t: float, at: float) -> float: return smoothstep(at, at + 0.1, t) * (1.0 - smoothstep(at + 0.16, at + 0.32, t))
func _says(t: float, a: float, b: float) -> float: return 0.5 * smoothstep(a, a + 0.1, t) * (1.0 - smoothstep(b - 0.2, b, t))

## A scene that would be played with the player standing somewhere else: put back however it ends.
func _return_to(p: Vector3, yaw: float) -> void:
	c.after.append(func():
		g.player.visible = true
		thin(1.0)
		g._place_player(p, yaw)
		g._update_zone(4.0))

## How much of him there is (1 = all). He goes in specks, like a thing seen through snow, and it shows in every renderer.
func thin(k: float) -> void:
	var km = g.get("kael_model")
	if km != null and km.has_method("thin") and is_instance_valid(km.get("root")): km.thin(km.root, k)

func film(name_: String, secs: float, o := {}) -> Dictionary:
	return {"dur": secs, "film": "res://assets/cine/%s.ogv" % name_, "hand": 0.0}.merged(o, true)

## Every thread a brighter thing than the last: from the Crown to the edges of the room.
func threads(from: Vector3, n: int, far := 26.0, seed_ := 3) -> Array:
	var out := []
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	for i in n:
		var a := TAU * (i + rng.randf_range(-0.3, 0.3)) / n
		var to := from + Vector3(cos(a) * far, rng.randf_range(-1.0, 15.0), sin(a) * far)
		var t: MeshInstance3D = g.combat.powers.thread(from, to, 0.0, Color("#ffdcae"), 0.0045)
		t.set_meta("ends", [from, to])
		out.append(t)
	return out
