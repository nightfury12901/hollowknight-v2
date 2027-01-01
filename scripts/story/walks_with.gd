extends Node3D
## Somebody who walks with Kael: a few steps behind, over the ground he has just been over, so that she is never in a wall or in his way.
## She stops when he stops and looks where he looks. In a fight she keeps back and nothing touches her.

const Actor := preload("res://scripts/story/actor.gd")
const GAP := 2.6
var g
var who
var trail: Array[Vector3] = []
var gait := ""
var speed := 0.0

func begin(game, kind: String, at: Vector3) -> void:
	g = game
	name = "WalksWith"
	who = Actor.new()
	add_child(who)
	who.setup(kind)
	who.at(at, g.player.rotation.y)
	who.play("Idle", 0.0)
	trail = [at]

func feet() -> Vector3: return g.player.global_position + Vector3.DOWN * 0.92

func _process(delta: float) -> void:
	if g == null or not is_instance_valid(g.player) or not is_instance_valid(who):
		return
	visible = not (g.cinematic != null and g.cinematic.active)
	var k := feet()
	if trail[-1].distance_to(k) > 14.0:      # he was carried somewhere: she is there too
		var b: Vector3 = g.player.global_transform.basis.z
		trail = [k + Vector3(b.x, 0, b.z) * GAP]
		who.global_position = trail[0]
	if trail[-1].distance_to(k) > 0.35 and g.player.is_on_floor():
		trail.append(k)
	var left := 0.0
	var p: Vector3 = who.global_position
	for q in trail:
		left += p.distance_to(q)
		p = q
	left += p.distance_to(k)
	var want := 0.0
	if left > GAP and trail.size() > 1:
		want = clampf((left - GAP) * 2.4, 0.9, 10.5)
	speed = lerpf(speed, want, minf(1.0, delta * 6.0))
	var go := speed * delta
	while go > 0.0 and trail.size() > 1:
		var to := trail[0] - (who.global_position as Vector3)
		if to.length() <= go:
			who.global_position = trail[0]
			go -= to.length()
			trail.pop_front()
			continue
		who.global_position += to.normalized() * go
		var f := Vector3(to.x, 0, to.z)
		if f.length() > 0.02:
			who.global_rotation.y = lerp_angle(who.global_rotation.y, atan2(-f.x, -f.z), minf(1.0, delta * 9.0))
		go = 0.0
	var w := "Idle" if speed < 0.35 else "Walk_Loop" if speed < 3.0 else "Jog_Fwd_Loop"
	if w != gait:
		gait = w
		who.play(w, 0.3)
	elif who.ap != null and w != "Idle":
		who.ap.speed_scale = clampf(speed / (1.35 if w == "Walk_Loop" else 3.7), 0.6, 1.8)
	if w == "Idle" and who.ap != null:
		who.ap.speed_scale = 1.0
