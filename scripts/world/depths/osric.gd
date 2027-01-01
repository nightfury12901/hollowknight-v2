extends Node3D
## The Hollow King, before anybody called him that: a man of fifty in old grey clothes, who walks at Kael's pace, stops when he stops, and
## answers. He goes from one broken kingdom to the next; what he says is in story/chapter7.gd.

const Actor := preload("res://scripts/story/actor.gd")
var w        # walk.gd
var g
var who
var i := 0
var leaving := false
var _said := -1
var _gait := ""
var _hold := 0.0

func begin(walk) -> void:
	w = walk
	g = w.g
	who = Actor.new()
	add_child(who)
	who.setup("osric")
	i = 0
	while i < w.ROAD.size() - 1 and GameState.has_flag("walk.%d" % i):
		i += 1
	who.at(w.spot(i), PI * 0.5)
	_play("Idle")

func _play(c: String) -> void:
	if c == _gait: return
	_gait = c
	if who.has(c): who.play(c, 0.35)

func feet() -> Vector3: return g.player.global_position + Vector3.DOWN * 0.92

func leave() -> void:
	leaving = true
	who.fade(0.0, 1.6)
	get_tree().create_timer(1.8).timeout.connect(func():
		w.osric = null
		queue_free())

func step(delta: float) -> void:
	if leaving or not is_instance_valid(who): return
	var here: Vector3 = who.global_position
	var him := feet()
	visible = not (g.cinematic != null and g.cinematic.active)
	if here.distance_to(him) > 90.0: return
	var to: Vector3 = w.spot(i)
	to.y = here.y
	var left := here.distance_to(to)
	_hold = maxf(0.0, _hold - delta)
	if left > 0.15 and here.distance_to(him) < 9.5:      # he won't go on without him
		var d := (to - here).normalized()
		# round the bridge's two heights
		var p := here + d * minf(left, 1.75 * delta)
		var hit: Dictionary = g._get_direct_space_state().intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.6, p + Vector3.DOWN * 3.0, 1))
		if not hit.is_empty(): p.y = lerpf(here.y, hit.position.y, minf(1.0, delta * 12.0))
		who.global_position = p
		who.global_rotation.y = lerp_angle(who.global_rotation.y, atan2(-d.x, -d.z), minf(1.0, delta * 5.0))
		_play("Walk_Loop")
		return
	_play("Idle")
	if here.distance_to(him) < 22.0:
		var f := him - here
		who.global_rotation.y = lerp_angle(who.global_rotation.y, atan2(-f.x, -f.z), minf(1.0, delta * 3.0))
	if left > 0.15: return
	if _said != i and here.distance_to(him) < 6.5 and g.story != null and g.can_travel():
		_said = i
		var id: String = w.ROAD[i][2]
		_hold = 0.4
		if id != "":
			GameState.set_flag("walk.at." + id)
			_hold = g.story.walk_says(id) if g.story.has_method("walk_says") else 3.0
	elif _said == i and _hold <= 0.0 and i < w.ROAD.size() - 1:
		GameState.set_flag("walk.%d" % i)
		i += 1
