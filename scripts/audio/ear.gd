extends Node
## What Kael hears of the world itself: the place's own air, something far off now and then, and his feet.
## The recordings are cut by tools/audio/prepare_sounds.py into assets/audio/recorded; without them, or with `--old-sounds`,
## the older made-up sounds play as they did. Tests are silent unless `--music` asks (as scripts/audio/score.gd).

const DIR := "res://assets/audio/recorded/"
const VARETH := {"water": "falls", "under": "hall", "basin": "cave"}      # the rest of it is forest
## Per land: what is heard far away, and how many seconds lie between.
const FAR := {"sanctuary": ["far_bell", 70.0], "ashen": ["far_metal", 34.0], "drowned": ["far_bell", 60.0], "frost": ["far_ice", 32.0], "depths": ["far_boom", 46.0], "aetherion": ["wind_rush", 26.0]}
const GROUND := {"sanctuary": "stone", "vareth": "grass", "aetherion": "stone", "ashen": "sand", "drowned": "stone", "frost": "snow", "depths": "stone"}
const STRIDE := 1.25          # metres to a step, walking; a run takes longer ones
const STEP_DB := -9.0
const BED_DB := -5.0
const FAR_DB := -16.0

var g
var bed := ""
var steps := 0                # for the tests
var ground := ""
var _a: Array[AudioStreamPlayer] = []
var _i := 0
var _feet: Array[AudioStreamPlayer] = []
var _fi := 0
var _far_t := 20.0
var _far: AudioStreamPlayer
var _went := 0.0
var _was := Vector3.INF
var _air := 0.0
var _takes := {}
var _last := {}
var _tick := 0.0

static func on() -> bool: return ResourceLoader.exists(DIR + "bed_forest.ogg") and not OS.get_cmdline_user_args().has("--old-sounds")

func setup(game) -> void:
	g = game
	process_mode = Node.PROCESS_MODE_ALWAYS
	preload("res://scripts/combat/feel.gd").buses()
	for i in 2: _a.append(_player("Master"))
	for i in 3: _feet.append(_player("Master"))
	_far = _player("Master")

func _player(bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	p.volume_db = -80.0
	add_child(p)
	return p

func _take(n: String) -> AudioStream:
	if not _takes.has(n):
		var t := []
		for i in 6:
			if ResourceLoader.exists(DIR + n + "_%d.wav" % i): t.append(load(DIR + n + "_%d.wav" % i))
		_takes[n] = t
	var l: Array = _takes[n]
	if l.is_empty(): return null
	var k := randi() % l.size()
	if l.size() > 1 and k == int(_last.get(n, -1)): k = (k + 1) % l.size()
	_last[n] = k
	return l[k]

func inside() -> bool: return g.underground_mix > 0.5

func wants() -> String:
	var l: String = g.land_of(g.player.global_position)
	if l == "vareth":
		var life = g.vareth.get("life") if g.vareth != null else null
		return VARETH.get(life.current_kind if life != null and "current_kind" in life else "", "forest")
	if l == "depths": return "cave"
	return "hall" if inside() else l

func under_foot() -> String:
	var l: String = g.land_of(g.player.global_position)
	if g.far != null and l == "drowned" and g.player.global_position.y < 12.3: return "water"
	var laid := _laid()
	if laid != "": return laid
	if inside(): return "stone"
	var hit: KinematicCollision3D = g.player.get_last_slide_collision()
	if l in ["vareth", "frost", "ashen"] and hit != null and not _is_earth(hit.get_collider()): return "stone"      # a floor somebody laid
	return GROUND.get(l, "stone")

## A rug or boards right under him (the slabs of the far lands say what they are made of).
func _laid() -> String:
	for w in ["cloth", "wood"]:
		for n in get_tree().get_nodes_in_group("foot_" + w):
			var m := n as MeshInstance3D
			if m == null or not m.is_visible_in_tree(): continue
			var q: Vector3 = m.global_transform.affine_inverse() * (g.player.global_position - Vector3(0, 1.0, 0))
			var h: Vector3 = (m.mesh as BoxMesh).size * 0.5
			if absf(q.x) < h.x and absf(q.z) < h.z and absf(q.y - h.y) < 0.35: return w
	return ""

func _is_earth(n) -> bool:
	return n is Node and (n as Node).find_children("*", "CollisionShape3D", false, false).any(func(c): return c.shape is HeightMapShape3D or c.shape is ConcavePolygonShape3D)

func _process(delta: float) -> void:
	if g == null or not is_instance_valid(g.player): return
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.4
		var w := wants()
		if w != bed: _go(w)
	var hush := 0.25 if g.is_paused else (0.5 if g.cinematic != null and g.cinematic.active else 1.0)
	for i in 2:
		if not _a[i].playing: continue
		var goal := db_to_linear(BED_DB) * hush if i == _i else 0.0
		var v := move_toward(db_to_linear(_a[i].volume_db), goal, delta * 0.28)
		_a[i].volume_db = linear_to_db(maxf(v, 0.0001))
		if goal == 0.0 and v <= 0.0002: _a[i].stop()
	if g.is_paused or g.get_tree().paused: return
	_distant(delta)

func _physics_process(delta: float) -> void:      # he moves here, so his steps are counted here
	if g != null and is_instance_valid(g.player) and not g.is_paused and not g.get_tree().paused: _walk(delta)

func _go(b: String) -> void:
	bed = b
	var path := DIR + "bed_" + b + ".ogg"
	if not ResourceLoader.exists(path):
		push_warning("no air for " + b)
		return
	if _a[1 - _i].playing and _a[1 - _i].stream.resource_path == path:      # it had only begun to leave
		_i = 1 - _i
		return
	if _a[_i].playing: _i = 1 - _i
	var s := load(path) as AudioStreamOggVorbis
	s.loop = true
	_a[_i].stream = s
	_a[_i].volume_db = -80.0
	_a[_i].play(randf() * 40.0)

func _distant(delta: float) -> void:
	var l: String = g.land_of(g.player.global_position)
	if not FAR.has(l) or inside() and l != "depths" or (g.cinematic != null and g.cinematic.active) or g.current_encounter != "": return
	_far_t -= delta
	if _far_t > 0.0: return
	_far_t = float(FAR[l][1]) * randf_range(0.7, 1.5)
	_far.stream = _take(FAR[l][0])
	_far.volume_db = FAR_DB + randf_range(-4.0, 0.0)
	_far.pitch_scale = randf_range(0.82, 1.0)
	_far.play()

func _walk(delta: float) -> void:
	var pl = g.player
	var p: Vector3 = pl.global_position
	if _was == Vector3.INF or _was.distance_to(p) > 3.0:      # put down somewhere else
		_was = p
		return
	var d := Vector2(p.x - _was.x, p.z - _was.z).length()
	_was = p
	if g.swimming(): return
	if not pl.is_on_floor():
		_air += delta
		return
	if _air > 0.28: _step(3.0, 0.86)      # he lands
	if _air > 0.0: _went = 0.0
	_air = 0.0
	var speed := d / maxf(delta, 0.001)
	if speed < 0.6:
		_went = STRIDE * 0.6
		return
	_went += d
	if _went >= STRIDE * clampf(0.55 + speed * 0.115, 0.7, 1.7):
		_went = 0.0
		_step(clampf((speed - 4.0) * 0.6, -3.0, 2.5), 1.0)

func _step(more: float, pitch: float) -> void:
	ground = under_foot()
	var s := _take("step_" + ground)
	if s == null: return
	steps += 1
	var f := _feet[_fi]
	_fi = (_fi + 1) % _feet.size()
	f.stream = s
	f.volume_db = STEP_DB + more + randf_range(-1.5, 0.5)
	f.pitch_scale = pitch * randf_range(0.92, 1.08)
	f.play()
