## In a boss fight nothing may come between the lens and the fight. Anything slim enough to stand round (pillars,
## candle stands, gravestones, roots) no longer pushes the camera in, and whatever stands in the line of sight to Kael
## or to the boss thins to a ghost until it is out of it. It keeps its collision and its shadow; walls and ground are
## never touched.
extends RefCounted

const REACH := 26.0          # metres round the place the fight began
const WIDE := 3.9            # slim: a camera may pass through it
const BROAD := 7.5           # and this is a wall or a floor, which stays
const GHOST := 0.9
const HOLD := 0.3

var rids: Array[RID] = []
var on_for := ""
var ghosts := {}             # node -> [how thin now, seconds since it was last in the way, its own transparency, its own shadow]
var forward := RenderingServer.get_current_rendering_method() == "forward_plus"
var _t := 0.0
var _wall := false           # something too broad to fade stands before Kael

var _after := 0.0            # the fight is over but the camera is still among its pillars
var _at := Vector3.ZERO      # where the boss was last
func update(g, encounter: String) -> Array[RID]:
	if encounter != "":
		_after = 14.0
	elif on_for != "" and _after > 0.0:
		_after -= g.get_process_delta_time()
		encounter = on_for
	if encounter != on_for:
		_restore()
		rids.clear()
		on_for = encounter
		if encounter != "":
			_gather(g)
	if on_for == "":
		if not ghosts.is_empty():
			_restore()
		return rids
	var dt: float = g.get_process_delta_time()
	_t -= dt
	for n in ghosts.keys():
		if is_instance_valid(n):
			ghosts[n][1] += dt
		else:
			ghosts.erase(n)
	if _t <= 0.0:
		_t = 0.05
		_look(g)
		_great_tree(g)
	for n in ghosts.keys():
		var gh: Array = ghosts[n]
		var want := _gone(n) if float(gh[1]) < HOLD else 0.0
		gh[0] = move_toward(float(gh[0]), want, dt * ((14.0 if on_for.contains("monarch") else 6.0) if want > 0.0 else 3.0))
		if float(gh[0]) <= 0.0:
			_give_back(n)
			ghosts.erase(n)
		elif forward:
			n.transparency = maxf(float(gh[2]), float(gh[0]))
		elif float(gh[0]) > 0.4:
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	return rids

## A candle stand at nine tenths is a row of flames with nothing under them: what is that small goes altogether.
func _gone(n: GeometryInstance3D) -> float:
	var s := n.get_aabb().size * n.global_transform.basis.get_scale()
	if n.name.begins_with("ik_violet") or _sap.has(n):      # it shines: nine tenths gone it still lights the lens
		return 1.0
	return 1.0 if maxf(s.x, s.z) < 1.4 and s.y < 2.6 else GHOST

func _look(g) -> void:
	var lens: Transform3D = g.camera.global_transform
	var eye := lens.origin
	var scenario: RID = (g.player as Node3D).get_world_3d().scenario
	var k: Vector3 = g.player.global_position
	var b := _at
	if is_instance_valid(g.enemy):
		var ctl = g.combat.duel.controller()
		b = g.enemy.global_position
		var br = ctl.get("body_root") if ctl != null else null
		if br is Node3D:
			_body = br
		if ctl != null and ctl.has_method("view_point"):
			var v: Vector3 = ctl.view_point()
			b = Vector3(v.x, b.y, v.z)
		_at = b
	var mine: Array[RID] = [g.player.get_rid()]
	if is_instance_valid(g.enemy):
		mine.append(g.enemy.get_rid())
	var up: float = 1.2
	if g.combat.huge > 0.5 and g.combat.giant.head != Vector3.ZERO:
		up = g.combat.giant.head.y - b.y - 1.0
	var till := eye.distance_to(k)
	_foreground(g, lens, till, scenario)
	var marks := [k + Vector3.UP * 0.55, k + Vector3.DOWN * 0.45, b + Vector3.UP * up, b + Vector3.UP * up * 0.45, b.lerp(k, 0.5) + Vector3.UP * 0.6]
	_wall = false
	for m in marks:
		for id in RenderingServer.instances_cull_ray(eye - lens.basis.z * 0.3, m, scenario):
			var n := instance_from_id(id) as GeometryInstance3D
			if n == null or not n.is_visible_in_tree():
				continue
			if ghosts.has(n):
				ghosts[n][1] = 0.0
				continue
			if not _may(g, n):
				continue
			var box := n.global_transform * n.get_aabb()
			if OS.get_cmdline_user_args().has("--what-blocks"):
				print("BLOCKS %s %s" % [n.get_path(), box.size])
			if maxf(box.size.x, box.size.z) > _broad() and not _goes(n) or box.size.y < 0.35:
				_wall = _wall or box.size.y > 1.5 and m == marks[0]
				continue
			# Only what stands on this side of Kael: what is beyond him is part of the fight.
			var near := Vector3(clampf(eye.x, box.position.x, box.end.x), clampf(eye.y, box.position.y, box.end.y), clampf(eye.z, box.position.z, box.end.z))
			if near.distance_to(eye) > till - 0.5:
				continue
			ghosts[n] = [0.0, 0.0, n.transparency, n.cast_shadow]
	if _wall and not rids.is_empty():      # a post of a wall that cannot be faded: the camera has to respect it after all
		var h: Dictionary = g._get_direct_space_state().intersect_ray(PhysicsRayQueryParameters3D.create(marks[0], eye, 1 | 2 | 8, mine))
		if not h.is_empty() and rids.has(h["rid"]):
			rids.erase(h["rid"])

## The near ground of the picture: anything standing between the lens's own plane and Kael's, whether or not it is on a line to someone.
func _foreground(g, lens: Transform3D, till: float, scenario: RID) -> void:
	var cam: Camera3D = g.camera
	var h := tan(deg_to_rad(cam.fov * 0.5)) * 0.94
	var vs := Vector2(g.render_viewport.size)
	var w := h * vs.x / maxf(1.0, vs.y)
	var far := maxf(1.0, till * 0.9)
	var pts := PackedVector3Array([lens.origin])
	for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		pts.append(lens * Vector3(c.x * w * far, c.y * h * far, -far))
	var mid := lens * Vector3(0, 0, -far * 0.75)
	var planes: Array[Plane] = []
	for t in [[0, 1, 2], [0, 2, 3], [0, 3, 4], [0, 4, 1], [1, 2, 3]]:
		var p := Plane(pts[t[0]], pts[t[1]], pts[t[2]])
		if p.distance_to(mid) > 0.0:
			p = -p
		planes.append(p)
	var foot: float = g.player.global_position.y - 0.9
	for id in RenderingServer.instances_cull_convex(planes, scenario):
		var n := instance_from_id(id) as GeometryInstance3D
		if n == null or not n.is_visible_in_tree() or not (_may(g, n) or (n is GPUParticles3D or n is CPUParticles3D or n.name.begins_with("Flame")) and not g.combat.fx.is_ancestor_of(n) and not g.fx3d.is_ancestor_of(n)):
			continue
		var box := n.global_transform * n.get_aabb()
		if OS.get_cmdline_user_args().has("--what-blocks") and maxf(box.size.x, box.size.z) > _wide() and box.end.y > foot + 1.0 and maxf(box.size.x, box.size.z) < 60.0:
			print("NEAR %s %s at %s" % [n.get_path(), box.size, box.get_center()])
		if maxf(box.size.x, box.size.z) > _wide() and not _goes(n) or box.end.y < foot + 0.55:
			continue
		if (box.get_center() - lens.origin).dot(-lens.basis.z) > till - 0.3:
			continue
		if ghosts.has(n):
			ghosts[n][1] = 0.0
		else:
			ghosts[n] = [0.0, 0.0, n.transparency, n.cast_shadow]

## Among the great roots of the Heartwood nothing is slim: a root as long as a house may still be thinned while it is
## in the way. What is wider than this there is ground.
func _wide() -> float: return 21.5 if on_for.contains("monarch") else WIDE * 1.3
## The arch behind him in the Gate-Breaker's yard is wider than a wall and still has to go when it is in the way.
## So have the roots that broke into the Guardian's hall.
const GO := {"gatebreaker": ["sn_road_gate"], "ilyra": ["roots"], "monarch": ["vr_root_crown"]}
func _goes(n: Node) -> bool:
	for k in GO.get(on_for, []):
		if String(n.get_path()).contains(k):
			return true
	return false
func _broad() -> float: return 21.5 if on_for.contains("monarch") else BROAD
## The great trunk of the Heartwood is one tree in a batch of one, and its crown covers the whole basin: its box says
## nothing. It goes when the lens is in it, or when it stands between the lens and one of the two.
var _tree: GeometryInstance3D
func _great_tree(g) -> void:
	if not on_for.contains("monarch") or not is_instance_valid(_tree):
		return
	var eye: Vector3 = g.camera.global_position
	var hub := Vector2(_tree_at.x, _tree_at.z)
	var a := Vector2(eye.x, eye.z)
	for m: Vector3 in [g.player.global_position, _at]:
		var b := Vector2(m.x, m.z)
		if b.distance_to(hub) < 4.6 and a.distance_to(hub) > 6.0 and m.y > -20.0:
			continue      # he is on it
		var q := Geometry2D.get_closest_point_to_segment(hub, a, b)
		if q.distance_to(hub) < 4.6 and q.distance_to(b) > 0.4:
			_hide(_tree)
			for n in _sap:
				_hide(n)
			return
	for n in _sap:      # the amber at its foot shines through anything: it goes as soon as the lens is close to it
		if is_instance_valid(n) and (n.global_transform * n.get_aabb()).grow(1.2).has_point(eye):
			_hide(n)

func _hide(n) -> void:
	if not is_instance_valid(n):
		return
	if ghosts.has(n):
		ghosts[n][1] = 0.0
	else:
		ghosts[n] = [0.0, 0.0, n.transparency, n.cast_shadow]
var _sap: Array = []
var _tree_at := Vector3.ZERO
var _body: Node3D            # the boss's own body, which is not always part of what is struck
func _may(g, n: GeometryInstance3D) -> bool:
	if n.get_parent() != null and n.get_parent().has_meta("in_the_fight"):      # what the two of them are fighting with is never thinned
		return false
	if is_instance_valid(_body) and (_body == n or _body.is_ancestor_of(n)):
		return false
	return not (n is MultiMeshInstance3D or n is CPUParticles3D or n is GPUParticles3D or n is Label3D or g.player.is_ancestor_of(n) or (is_instance_valid(g.enemy) and g.enemy.is_ancestor_of(n)) or g.combat.fx.is_ancestor_of(n) or n.is_in_group("fight_piece") and not n.get_parent().has_meta("thins") or g.fx3d.is_ancestor_of(n))

func _give_back(n) -> void:
	if is_instance_valid(n):
		n.transparency = float(ghosts[n][2])
		n.cast_shadow = ghosts[n][3]

func _restore() -> void:
	for n in ghosts:
		_give_back(n)
	ghosts.clear()

## The engine's own list of what is near: walking the whole world for it would stop the game.
func _gather(g) -> void:
	_tree = null
	_sap.clear()
	if on_for.contains("monarch"):
		_tree_at = load("res://scripts/world/vareth/monarch_fight.gd").TRUNK
		for n in g.world_root.find_children("elder_beech*", "MultiMeshInstance3D", true, false):
			if n.multimesh.instance_count == 1 and Vector2((n.global_transform * n.multimesh.get_instance_transform(0)).origin.x - _tree_at.x, (n.global_transform * n.multimesh.get_instance_transform(0)).origin.z - _tree_at.z).length() < 3.0:
				_tree = n
		for w in g.world_root.find_children("*", "MeshInstance3D", true, false):
			var path := String(w.get_path())
			if path.contains("rl_wound") or path.contains("vr_root_crown"):
				_sap.append(w)
	var at: Vector3 = g.player.global_position
	var world: World3D = (g.player as Node3D).get_world_3d()
	var ball := SphereShape3D.new()
	ball.radius = REACH
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = ball
	q.transform = Transform3D(Basis.IDENTITY, at)
	q.collision_mask = 1 | 2 | 8
	for hit in world.direct_space_state.intersect_shape(q, 600):
		var body = hit["collider"]
		if not body is StaticBody3D or rids.has(hit["rid"]) or body.shape_owner_get_owner(body.shape_find_owner(hit["shape"])) == null:
			continue
		var slim := true         # every piece of it has to be: one body may carry a whole wall
		var box := AABB()
		var first := true
		for own in body.get_shape_owners():
			for i in body.shape_owner_get_shape_count(own):
				var s: Shape3D = body.shape_owner_get_shape(own, i)
				var half := Vector3.ZERO
				if s is BoxShape3D: half = s.size * 0.5
				elif s is CylinderShape3D or s is CapsuleShape3D: half = Vector3(s.radius, s.height * 0.5, s.radius)
				elif s is SphereShape3D: half = Vector3.ONE * s.radius
				elif s is ConvexPolygonShape3D:
					for p in s.points: half = half.max(p.abs())
				else:
					slim = false
				var b: AABB = (body as Node3D).global_transform * body.shape_owner_get_transform(own) * AABB(-half, half * 2.0)
				box = b if first else box.merge(b)
				first = false
		if slim and maxf(box.size.x, box.size.z) < WIDE and box.position.y > at.y - 3.0:
			rids.append(hit["rid"])
	for p in g.get_tree().get_nodes_in_group("crown_pillars"):      # the Crown's own columns, however far off the fight began
		for c in p.cols:
			for b in c["n"].bodies:
				if is_instance_valid(b[0]) and not rids.has(b[0].get_rid()):
					rids.append(b[0].get_rid())
