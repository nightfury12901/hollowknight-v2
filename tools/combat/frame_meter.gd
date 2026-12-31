extends RefCounted
## Measures what the player can see in a boss fight, on every frame that is his to play: is the boss's head in the
## picture (and clear of its health bar), is Kael in it from head to feet, how tall does he stand, is anything solid
## between the lens and either of them, and how fast does the view turn.
const ProfileFor := preload("res://scripts/combat/boss_camera.gd").PROFILES
var n := 0
var head := 0
var feet := 0
var both := 0
var blocked_k := 0
var blocked_b := 0
var tall := 0.0
var size: Array = []
var jumps := 0
var where: Array = []
var inside := 0                # frames with the lens in among him
var all := 0
var in_where: Array = []
var _was := Quaternion.IDENTITY
var cam2

func _within(g) -> void:
	if g.current_encounter == "" or not is_instance_valid(g.enemy) or g.player_dead or g.combat.paired.on or g.cinematic != null and g.cinematic.active or not g.combat.giant.feels():
		return
	all += 1
	var p: Vector3 = g.camera.global_position
	if p.distance_to(g.combat.giant.clear_of(p)) > 0.5:
		inside += 1
		if inside % 10 == 1:
			var ctl = g.combat.duel.controller()
			in_where.append("%.1f:%s" % [all / 60.0, str(ctl.state) if ctl != null else ""])

func sample(g) -> void:
	_within(g)
	if g.current_encounter == "" or not is_instance_valid(g.enemy) or g.enemy_dead or g.player_dead or g.cinematic != null and g.cinematic.active or g.combat.giant.playing():
		return
	var kind := String(g.encounters[g.current_encounter]["kind"])
	if not ProfileFor.has(kind):
		return
	if cam2 == null:
		cam2 = preload("res://scripts/combat/boss_camera.gd").new()
		cam2.g = g
	cam2.prof = ProfileFor[kind]
	var cam: Camera3D = g.camera
	var vs := Vector2(g.render_viewport.size)
	var at := func(p: Vector3) -> Vector2: return Vector2(-9, -9) if cam.is_position_behind(p) else cam.unproject_position(p) / vs
	var k: Vector3 = g.player.global_position
	var top: Vector3 = cam2.top_of(g.enemy)
	var h: Vector2 = at.call(top)
	var a: Vector2 = at.call(k + Vector3.UP * 0.9)
	var b: Vector2 = at.call(k + Vector3.DOWN * 0.85)
	n += 1
	var ok_h := h.x > 0.0 and h.x < 1.0 and h.y > 0.03 and h.y < 1.0
	var ok_k := a.x > 0.0 and a.x < 1.0 and a.y > 0.0 and b.y < 1.01 and b.y > 0.0
	head += int(ok_h)
	feet += int(ok_k)
	both += int(ok_h and ok_k)
	tall += clampf(b.y - a.y, 0.0, 1.5)
	size.append(snappedf(b.y - a.y, 0.01))
	var space: PhysicsDirectSpaceState3D = g.player.get_world_3d().direct_space_state
	var ex: Array[RID] = [g.player.get_rid(), g.enemy.get_rid()]
	ex.append_array(g.clear_view.rids)
	for t in [k + Vector3.UP * 0.4, g.enemy.global_position + Vector3.UP * 1.0]:
		var q := PhysicsRayQueryParameters3D.create(cam.global_position, t, 1 | 2, ex)
		var hit := space.intersect_ray(q)
		if not hit.is_empty() and (hit["position"] as Vector3).distance_to(t) > 1.0:
			if t.distance_to(k) < 1.0:
				blocked_k += 1
			else:
				blocked_b += 1
	var r := cam.global_basis.get_rotation_quaternion()
	if n > 1 and rad_to_deg(r.angle_to(_was)) > 9.0:
		jumps += 1
		var ctl = g.combat.duel.controller()
		where.append("%.1f:%s/%s %d" % [n / 60.0, str(ctl.state) if ctl != null else "", g.combat.atk, roundi(rad_to_deg(r.angle_to(_was)))])
	_was = r

func report() -> String:
	if n == 0:
		return "FRAMING none"
	size.sort()
	var f := 100.0 / n
	return "FRAMING boss head seen %.0f%%, Kael whole %.0f%%, both %.0f%%, wall before Kael %.1f%%, before boss %.1f%%, Kael fills %.2f of the height (%.2f to %.2f), jumps %d, frames %d, lens in him %.1f%% %s %s" % [head * f, feet * f, both * f, blocked_k * f, blocked_b * f, tall / n, size[size.size() / 10], size[size.size() * 9 / 10], jumps, n, 100.0 * inside / maxi(1, all), str(in_where.slice(0, 14)), str(where.slice(0, 12))]
