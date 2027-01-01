extends RefCounted
## The Rootbound Monarch (BOSS_BIBLE, user decision "canon plus the brief's phases").
## An old civic warden fused with the forest: stone armour, roots, a broken bronze Crown, a sap core.
##  Discovery        It is part of the basin until Kael is close (monarch_grove.gd). It stands; only then has it a name.
##  Stage 1 (100-70%) The king's challenge: Royal Sweep, Crownfall (both arms, roots out along six lines), Root Snare,
##                   King's Grasp, Stonebreaker, a bash up close. What it does depends on how far off Kael is.
##  Stage 2 (70-40%) The forest wakes. It roots itself at the great trunk where no blade matters, and the basin fights:
##                   roots from below and above, tides across the floor, hedges. Three growth nodes hold it up; they are
##                   broken, it climbs, and Kael climbs after it to the last one on the trunk.
##  Stage 3 (40-15%) The broken king: stone cracked open, heart bare. Faster and wilder, with longer openings. Its heart
##                   (from in front) takes far more than its stone. Monarch's Descent, Wildwood Barrage, Last Decree.
##  Stage 4 (15-0%)  The last root: it plants both arms and the whole basin rises. Live through it and it is spent.
##                   Spent, it kneels, tries one more blow, and Kael cuts the root that feeds it ([F], then [LMB]).
##                   Then it yields, and the choice opens: offer the sap core back, or sever the bindings.
## The game's single enemy slot is the hit target; the Monarch's body is a separate node so the
## target can sit on the growth node while the body clings to the trunk.
##
## Combat is driven by the animation: at setup a method track is added to each attack clip
## (EVENTS) that calls MonarchAnimEvents.fire() on the impact frames. The telegraph fills with the
## clip's own progress toward its impact event, the hitbox opens on that event and closes on the
## clip's off event, and each swing can damage Kael once. Each attack has a design tell length;
## the clip plays at the speed that puts its impact event exactly at the end of the tell.
## A watchdog forces an event that never arrives (clip missing or stalled) and logs it.
##
## Models: "monarch_v3" (humanoid, golem base CC-BY, the default) or "monarch" (the v1 quadruped,
## kept as the rollback). Launch with --monarch-v1 to fight the old one, or set DEFAULT_MODEL.

const CharacterModel := preload("res://scripts/world/sanctuary/character_model.gd")
const MonarchEvents := preload("res://scripts/world/vareth/monarch_anim_events.gd")
const ENEMY_HALF := 1.15
const Rig := preload("res://scripts/world/vareth/monarch_rig.gd")
const Slabs := preload("res://scripts/combat/upheaval.gd")
const Grove := preload("res://scripts/world/vareth/monarch_grove.gd")
const AT := [0.70, 0.40, 0.15]      # health where the next stage begins
const POST := Vector3(-440.0, -24.0, -51.5)   # where it roots itself for stage 2
const FLOOR := -24.0
const CENTER := Vector3(-440.0, -24.0, -40.0)
const TRUNK := Vector3(-440.0, -24.0, -58.5)
const NODE := Vector3(-438.5, -16.6, -57.2)
## v3 is the default since the 2026-12-20 verification pass. Rollback to the v1 quadruped: launch
## with --monarch-v1, or set this to "monarch". Saves hold only flags, so either loads any save.
const DEFAULT_MODEL := "monarch_v3"

## Per model: display scale, and where/how the body clings to the trunk in phase 2.
const MODELS := {
	# v3 hangs upright on the bark (the trunk's surface is 5.35 m from its centre), its feet above
	# the growth node and a little to the arena's left of it, so the node stays in view.
	"monarch_v3": {"scale": 1.25, "cling": Vector3(-1.6, 9.4, 4.5), "cling_rot": Vector3(-0.1, 0.2, 0.0)},
	"monarch": {"scale": 1.5, "cling": Vector3(0.0, 4.2, 2.2), "cling_rot": Vector3(-1.2, PI, 0.0)},
}
## Animation events per model: clip -> [[seconds, event], ...] (Blender frame f is at f / 24 s).
const EVENTS := {
	"monarch_v3": {
		"Sweep": [[1.042, "sweep_on"], [1.292, "sweep_off"]],
		"Attack": [[0.792, "hit_on"], [0.958, "hit_off"]],
		"RootSlam": [[1.208, "slam"], [1.333, "hit_off"]],
		"Crownfall": [[1.208, "crown"], [1.333, "hit_off"]],
		"Grab": [[0.833, "grab_on"], [1.083, "grab_off"]],
		"Erupt": [[0.917, "erupt"]],
		"Phase": [[0.833, "roar"]],
		"AttackR": [[0.792, "hit_on"], [0.958, "hit_off"]],
		"SweepL": [[1.042, "sweep_on"], [1.292, "sweep_off"]],
	},
	"monarch": {
		"Sweep": [[0.792, "sweep_on"], [0.958, "sweep_off"]],
		"Erupt": [[1.0, "erupt"]],
	},
}
## Attacks. tell: seconds from the start of the clip to its impact (phase 3 divides it by 1.35).
## box: hitbox in the Monarch's frame [forward min, forward max, half width]; the telegraph is
## drawn from the same box, so what is shown is what is hit. dmg: [phase 1, phase 3].
const ATTACKS := {
	"sweep": {"clip": "Sweep", "tell": 0.74, "on": "sweep_on", "off": "sweep_off", "box": [-0.5, 7.5, 5.3], "dmg": [26.0, 32.0], "cool": 1.4},
	"bash": {"clip": "Attack", "tell": 0.55, "on": "hit_on", "off": "hit_off", "box": [0.0, 4.6, 1.9], "dmg": [20.0, 24.0], "cool": 1.2},
	"cross": {"clip": "AttackR", "tell": 0.5, "on": "hit_on", "off": "hit_off", "box": [0.0, 4.6, 1.9], "dmg": [18.0, 22.0], "cool": 1.0},
	"backhand": {"clip": "SweepL", "tell": 0.66, "on": "sweep_on", "off": "sweep_off", "box": [-0.5, 7.5, 5.3], "dmg": [22.0, 27.0], "cool": 1.2},
	"slam": {"clip": "RootSlam", "tell": 0.8, "on": "slam", "off": "hit_off", "box": [1.5, 5.5, 1.6], "dmg": [24.0, 28.0], "cool": 1.8},
	"grab": {"clip": "Grab", "tell": 0.72, "on": "grab_on", "off": "grab_off", "box": [1.0, 7.4, 1.4], "dmg": [12.0, 14.0], "cool": 1.6},
	"erupt": {"clip": "Erupt", "tell": 0.0, "on": "erupt", "off": "", "box": [], "dmg": [0.0, 0.0], "cool": 3.0},
	"crownfall": {"clip": "Crownfall", "tell": 1.15, "on": "crown", "off": "hit_off", "box": [], "dmg": [26.0, 30.0], "cool": 1.6},
	"snare": {"clip": "Erupt", "tell": 0.0, "on": "erupt", "off": "", "box": [], "dmg": [0.0, 0.0], "cool": 2.0},
	"barrage": {"clip": "Erupt", "tell": 0.0, "on": "erupt", "off": "", "box": [], "dmg": [0.0, 0.0], "cool": 2.6},
}
const FROM_AFAR := ["erupt", "snare", "barrage"]
const CROWN_R := 3.7

## v3 limb hitboxes. The damage area of each arm attack follows the animated limb, from the elbow
## to the talon (or fist) tip, through the hit window; it is a strip `half width` wide round that
## segment. The telegraph is drawn from the same limb sampled across the window (SAMPLES strips), so
## the red area is where the arm actually passes. Models without these bones (v1) keep the boxes.
## [arm side, reach past the hand bone (model metres), half width (world metres)]
const LIMBS := {"sweep": ["r", 1.0, 1.0], "slam": ["r", 1.0, 1.2], "grab": ["r", 1.0, 0.95], "bash": ["l", 0.3, 1.05], "cross": ["r", 0.3, 1.05], "backhand": ["l", 1.0, 1.0]}
const HAND_LEN := 0.48
const SAMPLES := 11
static var _path_cache := {}

var g
var kind := DEFAULT_MODEL
var skel: Skeleton3D
## attack -> {"segs": [[Vector2, Vector2]...] in the boss frame (x right, y forward), "r": half width,
## "aim": angle of the limb's hit point right of forward, "range": Vector2(min, max) distance hit on that line}
var paths := {}
var body_root: Node3D
var model: Node3D
var ap: AnimationPlayer
var events_node: Node
var phase := 1
var sweep_no_opening := false   # decided per sweep: only some sweeps overextend
var state := "intro"
var t := 0.0
var cooldown := 2.0
var dir := Vector3.FORWARD
var tele_wide: Node3D            # the sweep telegraph (kept by name for the tests)
var teles := {}                  # attack -> telegraph node
var hazards: Array = []           # {"pos", "t", "max", "kind", "tele", "fx", "life", "wait"}
var wave_t := 0.0
var pod_t := 0.0
var shape: CapsuleShape3D
var node_glow: OmniLight3D
var defeated := false
var said := {}
var bark_mat: StandardMaterial3D
# Current attack.
var atk := ""
var atk_speed := 1.0
var atk_on_time := 0.0          # real seconds from the clip start to its impact event
var hit_open := false
var hit_done := false
var first_attack := "sweep"      # each ground phase opens with the sweep (it teaches the stagger)
var last_attack := ""
var hurt_t := 0.0
var hurt_cd := 0.0
var outside_hits := 0             # hits that landed outside the drawn telegraph (should stay 0)
var event_log: Array = []        # [event, source, state, t] for the tests and the report

func setup(game, _visual: Node3D) -> bool:
	g = game
	body_root = Node3D.new()
	body_root.name = "MonarchBody"
	g.world_root.add_child(body_root)
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("--move="):
			forced = a.trim_prefix("--move=")
	kind = DEFAULT_MODEL
	if "--monarch-v1" in args:
		kind = "monarch"
	elif "--monarch-v3" in args:
		kind = "monarch_v3"
	model = CharacterModel.spawn(body_root, kind, Vector3.ZERO, float(MODELS[kind]["scale"]))
	if model == null and kind != "monarch":
		kind = "monarch"
		model = CharacterModel.spawn(body_root, kind, Vector3.ZERO, float(MODELS[kind]["scale"]))
	if model == null:
		body_root.queue_free()
		return false
	_make_crownfall()
	_mirror("Attack", "AttackR")
	_mirror("Sweep", "SweepL")
	_install_events()
	_sample_paths()
	grove = g.monarch_grove() if g.has_method("monarch_grove") else null
	_dress_heart()
	if skel != null:
		rig = Rig.new()
		skel.add_child(rig)
		preload("res://scripts/combat/pose_settle.gd").give(skel)
		rig.setup(skel)
	tele_wide = _tele("sweep")
	bark_mat = StandardMaterial3D.new()
	bark_mat.albedo_color = Color("#2e241a")
	bark_mat.roughness = 0.95
	# A larger body for the ground phases.
	for c in g.enemy.get_children():
		if c is CollisionShape3D and (c as CollisionShape3D).shape is CapsuleShape3D:
			shape = (c as CollisionShape3D).shape.duplicate()
			(c as CollisionShape3D).shape = shape
	_set_radius(1.6)
	node_glow = OmniLight3D.new()
	node_glow.light_color = Color("#fff0b0")
	node_glow.light_energy = 0.0
	node_glow.omni_range = 6.0
	node_glow.position = NODE + Vector3(0, 0.8, 0)
	g.world_root.add_child(node_glow)
	# Its sap light: a warm glow at the core and a cold one behind the shoulders, to lift it off the dark wood.
	for e in [[Vector3(0.0, 2.6, -1.5), Color("#ffc873"), 1.5, 7.0], [Vector3(0.0, 4.6, 2.2), Color("#7fe0c8"), 1.3, 8.0]]:
		var l := OmniLight3D.new()
		l.position = e[0]
		l.light_color = e[1]
		l.light_energy = e[2]
		l.omni_range = e[3]
		body_root.add_child(l)
	core_light = body_root.get_child(-2) as OmniLight3D
	if has_clip("Stagger"):      # on its knees, as it was found
		_play("Stagger", 0.0, true, 0.0)
		ap.seek(1.0, true)
	return true

## Adds a method track to each attack clip that calls the events node on the impact frames.
## The imported clips are shared resources, so a clip that already has the track is left alone.
func _install_events() -> void:
	ap = CharacterModel.player_of(model)
	if ap == null:
		return
	events_node = MonarchEvents.new()
	events_node.name = "AnimEvents"
	model.add_child(events_node)
	events_node.fired.connect(_on_anim_event)
	var root := ap.get_node(ap.root_node)
	var path := root.get_path_to(events_node)
	var table: Dictionary = EVENTS.get(kind, {})
	for clip_name in table:
		if not ap.has_animation(clip_name):
			continue
		var a := ap.get_animation(clip_name)
		if a.find_track(path, Animation.TYPE_METHOD) != -1:
			continue
		var ti := a.add_track(Animation.TYPE_METHOD)
		a.track_set_path(ti, path)
		for ev in table[clip_name]:
			a.track_insert_key(ti, float(ev[0]), {"method": &"fire", "args": [String(ev[1])]})

## Samples each arm attack's limb across its hit window (once per model; cached).
func _sample_paths() -> void:
	var found := model.find_children("*", "Skeleton3D", true, false)
	if found.is_empty() or ap == null:
		return
	skel = found[0] as Skeleton3D
	if skel.find_bone("forearm_r") < 0 or skel.find_bone("hand_l") < 0:
		skel = null
		return
	if _path_cache.has(kind):
		paths = _path_cache[kind]
		return
	for an in LIMBS:
		var a: Dictionary = ATTACKS[an]
		var clip_name := String(a["clip"])
		var t_on := _event_time(clip_name, String(a["on"]))
		var t_off := _event_time(clip_name, String(a["off"]))
		if not has_clip(clip_name) or t_on < 0.0 or t_off <= t_on:
			continue
		var segs: Array = []
		ap.play(clip_name, 0.0)
		for k in range(SAMPLES):
			ap.seek(lerpf(t_on, t_off, float(k) / float(SAMPLES - 1)), true)
			segs.append(_limb_segment(LIMBS[an], Transform3D.IDENTITY))
		var r := float(LIMBS[an][2])
		var tip: Vector2 = segs[SAMPLES / 2][1]
		var aim := atan2(tip.x, tip.y) if an not in ["sweep", "backhand"] else 0.0
		var ray := Vector2(sin(aim), cos(aim))
		var lo := 99.0
		var hi := 0.0
		for i in range(1, 90):
			var q := ray * (float(i) * 0.1)
			for sg in segs:
				if _in_strip(q, sg[0], sg[1], r):
					lo = minf(lo, q.length())
					hi = maxf(hi, q.length())
					break
		paths[an] = {"segs": segs, "r": r, "aim": aim, "range": Vector2(lo, hi)}
	_path_cache[kind] = paths
	ap.stop()
	event_log.clear()

## The limb segment (elbow -> tip) projected to the floor, in the boss frame `frame` (x right, y
## forward). `frame` maps world to that frame; IDENTITY means the model's own frame.
func _limb_segment(limb: Array, frame: Transform3D) -> Array:
	var side := String(limb[0])
	var fa := skel.get_bone_global_pose(skel.find_bone("forearm_" + side))
	var hd := skel.get_bone_global_pose(skel.find_bone("hand_" + side))
	var tip := hd.origin + hd.basis.y.normalized() * (HAND_LEN + float(limb[1]))
	var a3: Vector3
	var b3: Vector3
	if frame == Transform3D.IDENTITY:
		a3 = body_root.to_local(skel.global_transform * fa.origin)
		b3 = body_root.to_local(skel.global_transform * tip)
	else:
		a3 = frame * (skel.global_transform * fa.origin)
		b3 = frame * (skel.global_transform * tip)
	return [Vector2(a3.x, -a3.z), Vector2(b3.x, -b3.z)]

## Inside the strip round segment a-b: along it (with `r` past each end) and within `r` of it.
func _in_strip(q: Vector2, a: Vector2, b: Vector2, r: float) -> bool:
	var ab := b - a
	var L := ab.length()
	if L < 0.01:
		return q.distance_to(a) <= r
	var u := ab / L
	var along := (q - a).dot(u)
	var across := absf((q - a).dot(Vector2(-u.y, u.x)))
	return along >= -r and along <= L + r and across <= r

## World -> boss frame (x right, -z forward) for the committed attack direction, at the feet.
func _frame_inv() -> Transform3D:
	var e: Vector3 = g.enemy.global_position
	var xf := Transform3D(Basis(Vector3.UP, atan2(-dir.x, -dir.z)), Vector3(e.x, e.y - ENEMY_HALF, e.z))
	return xf.affine_inverse()

## True when `pos` is inside the current attack's marked area (widened by margin): what the
## telegraph shows. Used by the play-test bot; the hit test itself is _check_hit.
func danger_at(pos: Vector3, margin: float = 0.0) -> bool:
	if atk == "" or (ATTACKS[atk]["box"] as Array).is_empty():
		return false
	var l := _frame_inv() * pos
	var q := Vector2(l.x, -l.z)
	if paths.has(atk):
		for sg in paths[atk]["segs"]:
			if _in_strip(q, sg[0], sg[1], float(paths[atk]["r"]) + margin):
				return true
		return false
	var box: Array = ATTACKS[atk]["box"]
	return q.y > float(box[0]) - margin and q.y < float(box[1]) + margin and absf(q.x) < float(box[2]) + margin

## Distances along the attack's line at which it lands (for choosing it and for the tests).
func hit_range(an: String) -> Vector2:
	if paths.has(an):
		return paths[an]["range"]
	var box: Array = ATTACKS[an]["box"]
	return Vector2(maxf(0.0, float(box[0])), float(box[1])) if not box.is_empty() else Vector2(0.0, 99.0)

func has_clip(clip_name: String) -> bool:
	return ap != null and ap.has_animation(clip_name)

## An attack is available when the model has its clip and that clip carries the impact event.
func can_attack(attack: String) -> bool:
	var a: Dictionary = ATTACKS[attack]
	return has_clip(String(a["clip"])) and _event_time(String(a["clip"]), String(a["on"])) >= 0.0

func _clip_len(clip_name: String) -> float:
	return ap.get_animation(clip_name).length if has_clip(clip_name) else 0.0

func _event_time(clip_name: String, event: String) -> float:
	for ev in EVENTS.get(kind, {}).get(clip_name, []):
		if String(ev[1]) == event:
			return float(ev[0])
	return -1.0

## Plays a clip at a speed; restart replays a one-shot from its start.
func _play(clip_name: String, blend: float = 0.25, restart: bool = false, speed: float = 1.0) -> void:
	CharacterModel.play(model, clip_name, restart, blend, speed)

func _tele(name: String) -> Node3D:
	if teles.has(name) and is_instance_valid(teles[name]):
		return teles[name]
	if paths.has(name):
		var pn := _make_path_tele(name)
		teles[name] = pn
		return pn
	var box: Array = ATTACKS[name]["box"]
	var n: Node3D = g.fx3d.make_telegraph(float(box[2]) * 2.0, float(box[1]) - float(box[0]))
	n.visible = false
	teles[name] = n
	return n

func free_fx() -> void:
	_free_walls()
	if g.combat != null and g.combat.giant != null:
		g.combat.giant.stop()
	for h in hazards:
		_clear_hazard(h)
	hazards.clear()
	for k in teles:
		if is_instance_valid(teles[k]):
			(teles[k] as Node3D).queue_free()
	teles.clear()
	if is_instance_valid(lane):
		lane.queue_free()
	if is_instance_valid(rock):
		rock.queue_free()
	for r in rocks:
		(r["n"] as Node).queue_free()
	rocks.clear()
	if is_instance_valid(feed) and not defeated:
		feed.queue_free()
	if is_instance_valid(node_glow):
		node_glow.queue_free()
	if not defeated and is_instance_valid(body_root):
		body_root.queue_free()

func _set_radius(r: float) -> void:
	if shape != null:
		shape.radius = r
		shape.height = maxf(2.3, r * 2.0 + 0.1)
		# Its foot stays where the body expects the ground: a fatter capsule must not lift the Monarch off the floor.
		if is_instance_valid(g.enemy):
			for c in g.enemy.get_children():
				if c is CollisionShape3D and c.shape == shape:
					c.position.y = shape.height * 0.5 - ENEMY_HALF

## Difficulty scales with Kael (as the Sentinel's does): health with his damage multiplier and
## its blows with his health, so the final boss of Vareth is a fight at any level.
const BASE_HEALTH := 3500.0
var hit_scale := 1.0

var _scaled := false

## Applied on the first update (the game sets the encounter's base health after setup()).
# --------------------------------------------------------------------------------- the basin's roots
## The forest fights on its side: a hedge of roots tears up out of the floor behind Kael and shuts part of the basin
## off for a while. It is solid to him. It is not solid to the Monarch, whose blows go straight through it.
var walls: Array = []          # {"root", "body", "a", "b", "t", "tele", "up"}
var wall_t := 7.0
const WALL_LIFE := 9.0

func _raise_wall() -> void:
	var p: Vector3 = g.player.global_position
	var e: Vector3 = g.enemy.global_position
	var away := Vector3(p.x - e.x, 0.0, p.z - e.z)
	away = away.normalized() if away.length() > 0.5 else Vector3.BACK
	var mid := Vector3(p.x, FLOOR, p.z) + away * 4.4
	if Vector2(mid.x - CENTER.x, mid.z - CENTER.z).length() > 18.0:
		return
	var side := away.cross(Vector3.UP)
	var tele: Node3D = g.fx3d.make_telegraph(1.8, 11.0)
	tele.global_position = mid + Vector3(0, 0.03, 0)
	tele.rotation.y = atan2(-side.x, -side.z)
	walls.append({"mid": mid, "side": side, "away": away, "t": 0.0, "tele": tele, "up": false})
	_say("wall", "THE BASIN CLOSES. THE MONARCH WILL BREAK ITS OWN ROOTS TO REACH YOU.")

func _update_walls(delta: float) -> void:
	for i in range(walls.size() - 1, -1, -1):
		var w: Dictionary = walls[i]
		w["t"] = float(w["t"]) + delta
		if not w["up"]:
			if is_instance_valid(w["tele"]):
				g.fx3d.set_telegraph(w["tele"], true, clampf(float(w["t"]) / 1.3, 0.0, 1.0))
			if float(w["t"]) > 1.3:
				_wall_up(w)
			continue
		var root: Node3D = w["root"]
		if not is_instance_valid(root):
			walls.remove_at(i)
			continue
		var k := float(w["t"]) - 1.3
		var gone := smoothstep(WALL_LIFE, WALL_LIFE + 1.0, k)
		for c in root.get_children():
			if c is MeshInstance3D:
				var q: float = k - 0.05 * c.get_index()
				Grove._born(c, clampf(1.0 - pow(1.0 - clampf(q / 0.5, 0.0, 1.0), 2.4), 0.0, 1.0) * (1.0 - gone * gone), exp(-maxf(0.0, q - 0.3) * 4.0) * 0.8)
		if k > WALL_LIFE + 0.4 and is_instance_valid(w["body"]):
			(w["body"] as Node).queue_free()
		if k > WALL_LIFE + 1.0:
			root.queue_free()
			walls.remove_at(i)
			continue
		var rel: Vector3 = g.enemy.global_position - (w["mid"] as Vector3)
		if phase != 2 and k > 0.4 and absf(rel.dot(w["away"])) < 2.2 and absf(rel.dot(w["side"])) < 6.2:
			_wall_break(i)

func _wall_up(w: Dictionary) -> void:
	w["up"] = true
	if is_instance_valid(w["tele"]):
		(w["tele"] as Node).queue_free()
	var root := Node3D.new()
	g.world_root.add_child(root)
	var mid: Vector3 = w["mid"]
	root.global_position = Vector3(mid.x, FLOOR - 0.15, mid.z)
	root.rotation.y = atan2(-(w["side"] as Vector3).x, -(w["side"] as Vector3).z)
	for k in 8:      # thick roots arching over one another, thorned, no two alike
		var m := MeshInstance3D.new()
		m.mesh = Grove.hedge_mesh(k % 4)
		m.material_override = Grove.live_mat("sick" if k % 3 == 1 else "root")
		m.set_instance_shader_parameter("seed", randf())
		Grove._born(m, 0.0)
		m.position = Vector3(randf_range(-0.55, 0.55), 0.0, -4.6 + 1.3 * k + randf_range(-0.3, 0.3))
		m.rotation = Vector3(randf_range(-0.12, 0.12), randf_range(-0.9, 0.9), randf_range(-0.28, 0.28))
		m.scale = Vector3(1.0, randf_range(0.72, 1.12), randf_range(0.8, 1.35))
		root.add_child(m)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(0.9, 3.6, 10.6)
	cs.shape = bx
	body.add_child(cs)
	g.world_root.add_child(body)
	body.global_position = Vector3(mid.x, FLOOR + 1.8, mid.z)
	body.rotation.y = root.rotation.y
	g.enemy.add_collision_exception_with(body)
	w["root"] = root
	w["body"] = body
	for s in [-3.6, 0.0, 3.6]:
		g.combat.fx.burst("stone", mid + (w["side"] as Vector3) * s, Vector3.UP, 1.4)
		g.combat.fx.burst("dust", mid + (w["side"] as Vector3) * s, Vector3.UP, 1.6)
	g.combat.sfx("slam", mid, 0.0, 0.7)
	g.cam_shake = maxf(g.cam_shake, 0.4)
	# Standing in it as it comes: thrown clear, on the side he was nearer to.
	var rel: Vector3 = g.player.global_position - mid
	if absf(rel.dot(w["away"])) < 1.2 and absf(rel.dot(w["side"])) < 5.8 and rel.y < 3.5:
		var out: Vector3 = (w["away"] as Vector3) * (1.0 if rel.dot(w["away"]) >= 0.0 else -1.0)
		g._place_player(g.player.global_position + out * (1.5 - absf(rel.dot(w["away"]))), g.player.rotation.y)
		g.boss_blow(14.0 * hit_scale, out, {"unblockable": true, "ranged": true})
		g.push_vel += out * 5.0

func _wall_break(i: int) -> void:
	var w: Dictionary = walls[i]
	walls.remove_at(i)
	var mid: Vector3 = w["mid"]
	for s in [-3.5, -1.2, 1.2, 3.5]:
		g.combat.fx.burst("wood", mid + (w["side"] as Vector3) * s + Vector3.UP * 1.4, -(w["away"] as Vector3), 2.0)
	g.combat.sfx("slam", mid, 2.0, 1.1)
	g.cam_shake = maxf(g.cam_shake, 0.5)
	if is_instance_valid(w["body"]):
		(w["body"] as Node).queue_free()
	var root: Node3D = w["root"]
	if is_instance_valid(root):
		var tw := root.create_tween()
		tw.set_parallel(true)
		var kids := root.get_children().filter(func(c): return c is MeshInstance3D)
		tw.tween_method(func(u: float):      # torn: what is left whips and goes back down
			for c in kids:
				Grove._born(c, 0.55 * (1.0 - u * u), 1.0 - u), 0.0, 1.0, 0.7)
		tw.chain().tween_callback(root.queue_free)

func _free_walls() -> void:
	for w in walls:
		for k in ["tele", "root", "body"]:
			if w.has(k) and is_instance_valid(w[k]):
				(w[k] as Node).queue_free()
	walls.clear()

static var _arches := {}
## One root: out of the ground, over, and back into it, thinning toward the end, with thorns along its back.
static func _root_arch(k: int) -> ArrayMesh:
	if _arches.has(k):
		return _arches[k]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rnd := RandomNumberGenerator.new()
	rnd.seed = 71 + k
	var hgt := rnd.randf_range(2.7, 3.7)
	var half := rnd.randf_range(1.5, 2.1)
	var lean := rnd.randf_range(-0.7, 0.7)
	var n := 16
	var sides := 8
	var pts: Array = []
	for i in n + 1:
		var u := float(i) / n
		pts.append(Vector3(lean * sin(u * PI) + 0.22 * sin(u * 11.0 + k * 1.7), hgt * sin(u * PI) * (1.0 + 0.06 * sin(u * 23.0)) - 0.3, lerpf(-half, half, u)))
	var rings: Array = []
	for i in n + 1:
		var tan := ((pts[mini(i + 1, n)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		var ax := tan.cross(Vector3.RIGHT).normalized()
		var ay := tan.cross(ax).normalized()
		var r := lerpf(0.5 - 0.03 * (k % 4), 0.13, pow(float(i) / n, 0.8)) * (1.0 + 0.16 * sin(i * 2.3 + k))
		var ring: Array = []
		for s in sides + 1:
			var an := TAU * float(s) / sides
			ring.append((pts[i] as Vector3) + (ax * cos(an) + ay * sin(an)) * r * (1.0 + 0.14 * sin(an * 3.0 + i * 0.6)))
		rings.append(ring)
	for i in n:
		for s in sides:
			for v in [[i, s], [i + 1, s], [i + 1, s + 1], [i, s], [i + 1, s + 1], [i, s + 1]]:
				st.set_uv(Vector2(float(v[1]) / sides * 1.5, float(v[0]) * 0.35))
				st.add_vertex(rings[v[0]][v[1]])
	for i in range(2, n - 1, 2):
		var c: Vector3 = pts[i]
		var up := Vector3(rnd.randf_range(-0.7, 0.7), 1.0, 0.0).normalized()
		var tip := c + up * rnd.randf_range(0.7, 1.05)
		for q in 4:
			var a0 := TAU * q / 4.0
			var a1 := TAU * (q + 1) / 4.0
			st.set_uv(Vector2(0, 0))
			st.add_vertex(c + up * 0.15 + Vector3(cos(a0), 0, sin(a0)) * 0.13)
			st.set_uv(Vector2(0.2, 0))
			st.add_vertex(c + up * 0.15 + Vector3(cos(a1), 0, sin(a1)) * 0.13)
			st.set_uv(Vector2(0.1, 1))
			st.add_vertex(tip)
	st.generate_normals()
	st.generate_tangents()
	_arches[k] = st.commit()
	return _arches[k]

## A staged look at it. `at` and `look` are world points.
func _shot(secs: float, a: Vector3, b: Vector3, look: Vector3, fov := 60.0) -> void:
	if g.combat == null or g.cinematic != null and g.cinematic.active:
		return
	g.combat.giant.g = g
	g.combat.giant.shot(secs, func(x: float): return a.lerp(b, smoothstep(0.0, 1.0, x)), func(_x: float): return look, {"fov": fov, "in": 0.45, "out": 0.7})

func _apply_scaling() -> void:
	_scaled = true
	var mult: float = maxf(1.0, float(g.damage_mult))
	g.enemy_max_health = BASE_HEALTH * mult
	g.enemy_health = g.enemy_max_health
	hit_scale = maxf(1.0, float(g.player_max_health) / 100.0) * 0.95

func begin() -> void:
	state = "intro"
	t = 0.0

func _say(key: String, text: String) -> void:
	if said.has(key):
		return
	said[key] = true
	g._show_message(text)

func _hp() -> float:
	return g.enemy_health / maxf(g.enemy_max_health, 1.0)

## Damage multiplier for a hit on the current target (0 blocks it).
# --- What this encounter remembers -------------------------------------------------------------------
var grove: Node3D
var rig                         # monarch_rig.gd
var string_n := 0               # blows still to come in this string
var lane: Node3D                # the mark of its charge
var rock: Node3D
var rocks: Array = []           # in the air: {"n","a","b","t","dur"}
var node = null                 # the growth node Kael is nearest to (stage 2)
var was_hp := 0.0
var core_light: OmniLight3D
var core_hit := 0.0
var core_hits := 0
var open_len := 1.7
var veiled := true              # no name and no health bar until it has stood up
var chain: Array = []           # Last Decree: what is still to come
var cmd_t := 0.0
var last_cmd := ""
var step := 0
var tries := 0
var severing := false
var overlay: ShaderMaterial
var crown: Node3D
var feed: Node3D                # the root that feeds it, out of its back to the trunk
var foot_t := 0.0
static var _met := false        # its rising is waited through once

func damage_scale() -> float:
	if defeated or state in ["intro", "climbing", "falling", "phase_shift", "plant", "rooted", "descent", "last_root", "doomed", "hold", "sever"]:
		if state == "rooted" and node != null:
			return 0.0 if float(node["open"]) < 0.5 else 1.6      # a stage of its own, not a chore
		return 0.0
	if phase == 2:
		return 1.0          # the target is a growth node now
	var heart := core_open()
	if state == "stagger":
		return (2.0 if phase < 3 else 2.2) if heart else 1.3      # the opening the whole fight is built round
	if phase >= 3:
		return 1.2 if heart else 0.75
	return 1.0

## Its heart is in its chest: it can only be reached from in front, and stone turns the blade until it is cracked open.
func core_open() -> bool:
	if phase == 2:
		return true
	if phase < 3 and state != "stagger":
		return false
	var to: Vector3 = (g.player.global_position - _pos()) * Vector3(1, 0, 1)
	return to.length() < 0.3 or (-(g.enemy as Node3D).global_basis.z).dot(to.normalized()) > 0.3

func hit_material() -> String: return "amber" if core_open() else "stone"

## A hit landed. Out of an attack it flinches; mid-attack it does not (it has the weight to swing
## through a sword), and a stagger or a phase change is not interrupted either.
func on_hurt(amount := 20.0) -> void:
	var from: Vector3 = (_pos() - g.player.global_position) * Vector3(1, 0, 1)
	if rig != null and phase != 2:
		rig.kick(from, clampf(amount / 20.0, 0.9, 2.6) * (1.5 if core_open() else 1.0))
		if amount > 38.0 and state in ["chase", "stagger"]:      # a heavy blow moves even this
			g.enemy.global_position += from.normalized() * 0.35
			g.combat.fx.burst("dust", Vector3(_pos().x, FLOOR, _pos().z), from, 1.6)
	if state == "rooted" and node != null:
		grove.node_hurt(node)
		return
	if core_open():
		core_hit = 1.0
		core_hits += 1
		g.combat.fx.burst("amber", heart_point(), dir, 1.7)
		g.combat.sfx("core_hit", heart_point(), 2.0, randf_range(0.8, 0.95))
		if phase >= 3 and core_hits % 7 == 0 and state == "chase":      # its heart struck again and again: it gives
			_open(1.5)
			return
	else:
		g.combat.fx.burst("stone", g.player.global_position + (_pos() - g.player.global_position).normalized() * 1.2 + Vector3.UP * 0.6, Vector3.UP, 1.0)
	if defeated or state != "chase" or hurt_cd > 0.0 or not has_clip("Hurt"):
		return
	hurt_t = 0.38
	hurt_cd = 0.9 if not core_open() else 0.7
	_play("Hurt", 0.08, true, 1.0 if core_open() else 1.5)

## Where its head is, for the camera: its body is not part of the hit target, so the camera cannot find it by itself.
var _head_b := -2
func head_point() -> Vector3:
	if _head_b == -2:
		_head_b = skel.find_bone("head") if skel != null else -1
	if _head_b < 0 or not is_instance_valid(skel) or state in ["climbing", "clinging"]:
		return g.enemy.global_position + Vector3.UP * 0.6
	return skel.global_transform * skel.get_bone_global_pose(_head_b).origin
## While it fights through its roots, he strikes a growth in the floor, but it is still the Monarch he is fighting.
## Up on the trunk the fight is on a deck four metres wide: it is watched from the open side of the basin, so that he,
## the growth he is cutting and what hangs on the bark above him are in one picture.
const DECK := NODE + Vector3(1.6, 0.0, 0.4)
const DECK_IN := Vector3(-0.68, 0.0, -0.73)
var _on_deck := false
func _deck_view() -> void:
	var k: Vector3 = g.player.global_position
	var up: bool = state == "clinging" and k.y > NODE.y - 0.4 and Vector2(k.x - DECK.x, k.z - DECK.z).length() < 3.2
	if up and not _on_deck and not g.combat.giant.playing():
		_on_deck = true
		var kael: Node3D = g.player
		g.combat.giant.shot(90.0, func(_x: float): return DECK.lerp(kael.global_position, 0.35) - DECK_IN * 6.6 + Vector3.UP * 2.3,
			func(_x: float): return kael.global_position.lerp(NODE, 0.4) + Vector3.UP * 0.9, {"hold": false, "fov": 64.0, "in": 0.7, "out": 0.6})
	elif not up and _on_deck:
		_on_deck = false
		if float(g.combat.giant._s.get("secs", 0.0)) == 90.0:      # not if its fall already has a view of its own
			g.combat.giant.release()

func view_point() -> Vector3:
	if state in ["climbing", "clinging"] and g.player.global_position.y > NODE.y - 1.5:
		return g.player.global_position + DECK_IN * 8.0
	return POST if state in ["rooted", "plant"] else g.enemy.global_position
func view_bias() -> float:
	if state == "rooted":
		return 1.2
	if state in ["last_root", "charge", "pounce"] or tide_t > 0.0:
		return 2.2
	if quake_t > 0.0 or atk in ["erupt", "barrage", "snare"]:
		return 1.4
	return -0.6 if core_open() or state in ["doomed", "sever"] else 0.0

func heart_point() -> Vector3:
	if skel != null:
		var b := skel.find_bone("chest")
		if b >= 0:
			return skel.global_transform * skel.get_bone_global_pose(b).origin - body_root.global_basis.z * 0.55
	return body_root.global_position + Vector3.UP * 3.0

## It is open for `secs`: down on a knee, heart bare.
func _open(secs: float) -> void:
	_cancel_attack()
	state = "stagger"
	t = 0.0
	open_len = secs
	_play("Stagger", 0.25, true, 1.0 if secs < 2.2 else 0.7)

## Its stance gives way (scripts/combat/duel.gd): down on one knee, the core open, for `secs`.
func break_stance(secs: float) -> bool:
	if defeated or phase == 2 or state in ["hold", "charge", "boulder", "intro", "falling", "phase_shift", "climbing", "plant", "descent", "last_root", "doomed", "sever"]:
		return false
	_open(secs)
	return true

## Called instead of a killing blow: the Monarch yields and the choice opens.
func on_defeated() -> void:
	if defeated or state in ["doomed", "sever"]:
		return
	if phase < 4 or state == "last_root":
		return          # it does not go down to one good blow: the stages turn in update()
	_cancel_attack()
	free_hazards_only()
	_free_walls()
	_kneel()

## After the choice: offered, it stays down and still; severed, it comes apart.
func resolve_pose(offered: bool) -> void:
	grove.after(offered)
	if kind == "monarch":
		_play("Idle" if offered else "Death", 0.15)
		return
	if offered:
		_play("Stagger", 0.4)
		if ap != null:
			ap.speed_scale = 0.35
	elif has_clip("Death"):
		_play("Death", 0.35, true)
		ap.seek(0.83, true)   # the Death clip opens from standing; it is already on one knee
		# What it was rooted in gives way with it.
		var o: Vector3 = body_root.global_position
		_quake(o, 13.0)
		_flash(o + Vector3.UP * 2.4, Color(1.0, 0.72, 0.35), 8.0, 20.0)
		for i in 6:
			var an := TAU * i / 6.0
			g.combat.fx.burst("amber", o + Vector3(sin(an), 2.0, cos(an)), Vector3(sin(an), 0.8, cos(an)), 2.6)

func free_hazards_only() -> void:
	hunts.clear()
	volley = 0
	for h in hazards:
		_clear_hazard(h)
	hazards.clear()
	for k in teles:
		if is_instance_valid(teles[k]):
			(teles[k] as Node3D).visible = false

func update(delta: float) -> bool:
	if not is_instance_valid(g.enemy):
		return true
	t += delta
	hurt_t = maxf(0.0, hurt_t - delta)
	hurt_cd = maxf(0.0, hurt_cd - delta)
	seize_cd -= delta
	snare_cd -= delta
	if quake_t > 0.0:
		quake_t -= delta
		g.cam_shake = maxf(g.cam_shake, 0.4 * quake_t)
	_update_hazards(delta)
	_update_walls(delta)
	_update_heart(delta)
	_tick_rocks(delta)
	_tick_hunts(delta)
	_tick_rig()
	_deck_view()
	if defeated:
		g.enemy.velocity = Vector3.ZERO
		if t > 2.6 and state == "yield":
			state = "done"
			g.monarch_yielded()
		return true
	if state == "hold":      # its fist is full; nothing else happens until that is settled
		g.enemy.velocity = Vector3.ZERO
		if t > 5.0 and not severing:
			state = "chase"
			t = 0.0
		return true
	var hp := _hp()
	if phase == 1 and hp <= AT[0] and state not in ["intro", "charge", "boulder", "pounce"]:
		g.enemy_health = maxf(g.enemy_health, g.enemy_max_health * AT[0])
		_start_phase_shift()
	elif phase == 2 and state == "clinging" and hp <= AT[1]:
		g.enemy_health = maxf(g.enemy_health, g.enemy_max_health * AT[1])
		_start_fall()
	elif phase == 3 and hp <= AT[2] and state not in ["falling", "phase_shift", "descent", "charge", "boulder", "pounce"]:
		g.enemy_health = maxf(g.enemy_health, g.enemy_max_health * AT[2])
		_start_last()
	match phase:
		1, 3:
			wall_t -= delta * (1.0 if phase == 1 else 1.7)
			if wall_t <= 0.0 and walls.is_empty() and state in ["chase", "stagger"] and _scaled:
				wall_t = 13.0
				_raise_wall()
			_ground(delta)
		2:
			_tree(delta)
		4:
			_last(delta)
	return true

# --------------------------------------------------------------------------------- ground ---------
func _ground(delta: float) -> void:
	var e: CharacterBody3D = g.enemy
	var p: Vector3 = g.player.global_position
	var to := Vector3(p.x - e.global_position.x, 0.0, p.z - e.global_position.z)
	var d := to.length()
	body_root.global_position = Vector3(e.global_position.x, e.global_position.y - ENEMY_HALF, e.global_position.z)
	body_root.rotation.y = e.rotation.y
	var fast := 1.35 if phase == 3 else 1.0
	cooldown -= delta * fast
	if state.ends_with("_tell") or state in ATTACKS:
		_attack_update(delta)
		return
	if not _scaled:
		_apply_scaling()
	match state:
		"intro":
			e.velocity = Vector3.ZERO
			_awaken(to, delta)
		"phase_shift":
			# Phase 3: it rises from the fall roaring.
			e.velocity = Vector3.ZERO
			_face(to)
			if t >= _clip_len("Phase") - 0.1:
				state = "chase"
				cooldown = 0.8
				first_attack = "sweep"
		"chase", "falling":
			if state == "falling":
				if t > 0.6 and step != 77:      # the deck throws him off: he lands in the clearing, on his back
					step = 77
					g._place_player(CENTER + Vector3(2.0, 1.6, 4.5), 0.0)
					g.combat.fig_dir = Vector3.BACK
					g.combat.play_action("fallen")
					g.combat.stun_t = 2.2
				if t < 1.6:
					return
				if has_clip("Phase"):
					state = "phase_shift"
					t = 0.0
					_play("Phase", 0.35, true)
					return
				state = "chase"
			if hurt_t > 0.0:
				e.velocity = Vector3.ZERO
				return
			if d > _approach():
				var run := d > _approach() + 1.6
				gait = move_toward(gait, (8.0 if run else 4.2) * (1.12 if phase == 3 else 1.0), delta * 16.0)
				var v := to.normalized() * gait
				e.velocity = Vector3(v.x, -0.5, v.z)
				e.move_and_slide()
				_hold_ground()
				_play("Walk", 0.3, false, 1.65)
				if gait < 5.0:
					_footfall(delta * 1.65, d)
			else:
				gait = 0.0
				e.velocity = Vector3.ZERO
				_play("Idle", 0.25)
			_face(to)
			# It opens each ground phase with the sweep, so it closes in first; if Kael keeps
			# away for a while it attacks at range anyway.
			if not chain.is_empty():
				if cooldown <= 0.0 and (_in_reach(chain[0], d) or cooldown < -0.45):
					_launch(chain.pop_front(), to)
			elif cooldown <= 0.0 and (first_attack == "" or _in_reach(first_attack, d) or cooldown < -2.5):
				_launch(_choose_attack(d), to)
		"descent":
			_descent(delta)
		"pounce":
			_pounce(delta)
		"hunt":
			e.velocity = Vector3.ZERO
			if t > 0.75:
				state = "chase"
				t = 0.0
				cooldown = 0.0
		"charge":
			_charge(delta)
		"boulder":
			_boulder(delta)
		"stagger":
			e.velocity = Vector3.ZERO
			if t > open_len:
				state = "chase"
				open_len = 1.7 if phase == 1 else 1.5
				cooldown = 0.7
				_play("Idle", 0.45)

var gait := 0.0                 # its speed over the ground just now
var last_root := ""             # what kind of root touched him last (tests)
var hunts: Array = []           # {"p","d","t","n"}: roots running under the floor after him

func _launch(pick: String, to: Vector3) -> void:
	gait = 0.0
	for id in teles:
		if is_instance_valid(teles[id]):
			(teles[id] as Node3D).visible = false
	match pick:
		"charge": _start_charge(to)
		"boulder": _start_boulder()
		"descent": _start_descent()
		"decree": _start_decree()
		"pounce": _start_pounce()
		"hunt": _start_hunt(to)
		_:
			if COMBOS.has(pick):      # blow on blow, each one at him: the next is already coming
				var c: Array = (COMBOS[pick] as Array).duplicate()
				last_attack = pick
				recent.append(pick)
				string_n = 0
				chain = c.slice(1)
				_launch(c[0], to)
				return
			_begin_attack(pick, to)

## Left, right, and what it ends on.
const COMBOS := {
	"one_two": ["bash", "cross", "slam"],
	"maul": ["cross", "bash", "cross", "backhand"],
	"reap": ["sweep", "backhand", "pounce"],
	"catch": ["bash", "cross", "grab"],
	"run_down": ["pounce", "cross", "bash", "sweep"],
}

## Off its hands and at him: low, fast, and straight at where he is.
func _start_pounce() -> void:
	last_attack = "pounce"
	state = "pounce"
	t = 0.0
	step = 0
	_play("RootSlam", 0.12, true, 1.208 / (POUNCE.x + POUNCE.y))
	g.combat.sfx("monarch_roar", _pos(), 2.0, 1.5)

const POUNCE := Vector2(0.42, 0.42)      # seconds gathering itself, seconds in the air
func _pounce(delta: float) -> void:
	var e: CharacterBody3D = g.enemy
	var k: Vector3 = g.player.global_position
	var base := FLOOR + ENEMY_HALF + 0.05
	var to := (k - e.global_position) * Vector3(1, 0, 1)
	e.velocity = Vector3.ZERO
	match step:
		0:
			if to.length() > 0.3:
				dir = dir.slerp(to.normalized(), 1.0 - exp(-delta * 12.0)).normalized()
			_face(dir)
			if t > POUNCE.x:
				step = 1
				t = 0.0
				leap_from = e.global_position
				var lead: Vector3 = (g.player.velocity * Vector3(1, 0, 1)).limit_length(6.0) * POUNCE.y * 0.6
				var goal: Vector3 = Vector3(k.x, FLOOR, k.z) + lead - dir * 1.7      # its fists arrive on him, not its feet
				var c := (goal - CENTER) * Vector3(1, 0, 1)
				goal = CENTER + c.limit_length(14.0)
				goal.z = maxf(goal.z, -45.0)
				drop_at = goal
				var way := (goal - leap_from) * Vector3(1, 0, 1)
				if way.length() > 1.0:
					dir = way.normalized()
				_face(dir)
				_disc(goal + dir * 1.7, 2.7, POUNCE.y)
				g.combat.fx.burst("dust", Vector3(leap_from.x, FLOOR, leap_from.z), -dir + Vector3.UP * 0.4, 2.6)
				g.combat.sfx("swing_heavy", _pos(), 5.0, 0.6)
				g.cam_shake = maxf(g.cam_shake, 0.35)
		1:
			var u := minf(1.0, t / POUNCE.y)
			e.global_position = Vector3(lerpf(leap_from.x, drop_at.x, u), base + sin(u * PI) * 2.0, lerpf(leap_from.z, drop_at.z, u))
			if u >= 1.0:
				step = 2
				t = 0.0
				e.global_position = Vector3(drop_at.x, base, drop_at.z)
				var at := drop_at + dir * 1.7
				_ring(at, 4.5, Color(1.0, 0.62, 0.3, 0.8), 0.4)
				_crack(at, 3.4, Color(1.0, 0.55, 0.2))
				for i in 6:
					var d := Vector3(sin(TAU * i / 6.0), 0.6, cos(TAU * i / 6.0))
					g.combat.fx.burst("dust", at, d, 2.2)
					g.combat.fx.burst("stone", at, d + Vector3.UP * 0.6, 1.6)
				g.combat.sfx("slam", at, 4.0, 0.6)
				g.cam_shake = maxf(g.cam_shake, 0.8)
				var away := (k - at) * Vector3(1, 0, 1)
				if away.length() < 2.7 and k.y < FLOOR + 2.8:
					var res: String = g.boss_blow((27.0 if phase >= 3 else 22.0) * hit_scale, dir, {"heavy": true, "unblockable": true})
					if res == "hit" and not g.player_dead:
						g.combat.hitstop(0.09)
						g.combat.clash.hurl(dir + away.normalized() * 0.4, 9.5, 5.6)
		2:
			if t > (0.18 if not chain.is_empty() else 0.4):
				state = "chase"
				t = 0.0
				cooldown = 0.0 if not chain.is_empty() else 0.45
	body_root.global_position = Vector3(e.global_position.x, e.global_position.y - ENEMY_HALF, e.global_position.z)
	body_root.rotation.y = e.rotation.y
var leap_from := Vector3.ZERO

## A fist into the floor, and something goes after him under it, turning as he turns.
func _start_hunt(to: Vector3) -> void:
	last_attack = "hunt"
	state = "hunt"
	t = 0.0
	dir = to.normalized() if to.length() > 0.1 else dir
	_face(dir)
	_play("RootSlam", 0.1, true, 2.1)
	_hunt(Vector3(_pos().x, FLOOR, _pos().z) + dir * 2.6, dir, 0.5)
	if phase >= 3:
		_hunt(Vector3(_pos().x, FLOOR, _pos().z) + dir * 2.2, dir.rotated(Vector3.UP, 0.8), 0.85)
	_say("hunt", "SOMETHING IS RUNNING UNDER THE FLOOR. TURN ACROSS IT.")

func _hunt(p: Vector3, d: Vector3, wait := 0.0) -> void:
	hunts.append({"p": p, "d": d.normalized(), "t": -wait, "n": 0})

func _tick_hunts(delta: float) -> void:
	for i in range(hunts.size() - 1, -1, -1):
		var h: Dictionary = hunts[i]
		h["t"] = float(h["t"]) + delta
		if float(h["t"]) < 0.0:
			continue
		h["t"] = -0.13
		var k: Vector3 = g.player.global_position
		var to := (k - (h["p"] as Vector3)) * Vector3(1, 0, 1)
		if to.length() > 0.4:      # it can turn, but not as short as he can
			h["d"] = (h["d"] as Vector3).rotated(Vector3.UP, clampf((h["d"] as Vector3).signed_angle_to(to, Vector3.UP), -0.2, 0.2))
		h["p"] = (h["p"] as Vector3) + (h["d"] as Vector3) * 1.35
		h["n"] = int(h["n"]) + 1
		_add_hazard(h["p"], "erupt", 0.34)
		if int(h["n"]) % 3 == 0:
			g.combat.sfx("root_burst", h["p"], -4.0, 1.3)
		if int(h["n"]) > 15 or Vector2(h["p"].x - CENTER.x, h["p"].z - CENTER.z).length() > 20.0:
			hunts.remove_at(i)

func _face(d: Vector3) -> void:
	if d.length() > 0.05:
		g.enemy.look_at(g.enemy.global_position + Vector3(d.x, 0.0, d.z), Vector3.UP)

## Kael is at a distance this attack can land at (eruptions and the slam's root line reach far).
func _in_reach(an: String, d: float) -> bool:
	if an in FROM_AFAR or an in ["descent", "decree", "charge", "boulder", "hunt"]:
		return true
	if an == "pounce":
		return d > 3.4
	if COMBOS.has(an):
		return _in_reach(COMBOS[an][0], d) or COMBOS[an][0] != "pounce" and d < 7.0
	if an == "crownfall":
		return d < 9.0
	var rg := hit_range(an)
	if an == "slam":
		return d >= rg.x + 0.2 and d <= 14.0
	return d >= rg.x + 0.2 and d <= rg.y - 0.25

## How close it walks in before it stands and fights.
func _approach() -> float:
	if paths.has("sweep"):
		return clampf(float(paths["sweep"]["range"].y) - 0.6, 2.6, 4.2)
	return 4.2

var recent: Array = []
var since_big := 0              # choices since it last charged or threw: it is never long without one
var forced := ""               # tests: --move=charge makes every choice that one

func _choose_attack(d: float) -> String:
	if forced != "":
		return forced
	var pick := _weigh(d)
	since_big = 0 if pick in ["charge", "boulder", "descent"] else since_big + 1
	return pick

func _weigh(d: float) -> String:
	if first_attack != "":
		var f := first_attack
		first_attack = ""
		if can_attack(f) and _in_reach(f, d):
			return f
	# Each attack is weighted; one Kael is out of reach of is not chosen.
	# Close: arms. A few steps off: the ground. Far: it comes on, and makes the ground do it.
	# What is aimed at him comes first; its other tricks are the seasoning.
	var opts: Array = [["sweep", 2.2], ["slam", 2.2], ["grab", 3.0 if seize_cd <= 0.0 else 0.8], ["one_two", 4.0], ["maul", 4.0], ["reap", 3.4], ["catch", 2.6 if seize_cd <= 0.0 else 0.0],
		["pounce", 1.5 if d < 6.0 else 5.0], ["run_down", 0.0 if d < 5.0 else 4.5], ["hunt", 1.0 if d < 6.0 else 3.0], ["crownfall", 1.0 if d < 6.0 else 0.0], ["erupt", 0.0 if d < 7.0 else 0.5], ["snare", 0.5 if d < 6.0 else 1.0]]
	opts.append_array([["charge", (1.4 if d < 6.0 else 4.5) * (8.0 if since_big >= 3 else 1.0)], ["boulder", 0.0 if d < 6.5 else 3.5]])
	if phase >= 3:
		opts.append_array([["barrage", 0.5 if d < 7.0 else 1.2], ["descent", 0.8 if d < 6.0 else 1.6], ["decree", 2.2]])
	var total := 0.0
	var pool: Array = []
	for o in opts:
		var w: float = float(o[1])
		if ATTACKS.has(o[0]) and not can_attack(String(o[0])) or w <= 0.0 or not _in_reach(String(o[0]), d):
			continue
		if o[0] == last_attack:
			w *= 0.04      # hardly ever the same thing twice
		if o[0] in recent:
			w *= 0.4
		pool.append([o[0], w])
		total += w
	if pool.is_empty():
		return "erupt"
	var r := randf() * total
	for o in pool:
		r -= float(o[1])
		if r <= 0.0:
			return String(o[0])
	return String(pool[-1][0])

# --------------------------------------------------------------------------------- attacks --------
func _begin_attack(name: String, to: Vector3) -> void:
	var a: Dictionary = ATTACKS[name]
	var clip_name := String(a["clip"])
	if not can_attack(name):
		cooldown = 1.0
		return
	atk = name
	sweep_no_opening = phase == 3 and randf() < 0.6 or not chain.is_empty() or phase == 1 and randf() < 0.3   # most of its sweeps leave it open; fewer once it is wild
	last_attack = name
	recent.append(name)
	if string_n <= 0 and chain.is_empty():
		string_n = [2, 2, 3].pick_random() if phase < 3 else [3, 3, 4].pick_random()
	string_n -= 1
	if recent.size() > 3:
		recent.pop_front()
	state = name + "_tell"
	t = 0.0
	dir = to.normalized() if to.length() > 0.05 else -g.enemy.global_transform.basis.z
	dir = dir.rotated(Vector3.UP, _aim_of(name))
	hit_open = false
	hit_done = false
	var fast := 1.35 if phase == 3 else 1.0
	var ev := _event_time(clip_name, String(a["on"]))
	var tell := float(a["tell"])
	atk_speed = fast if tell <= 0.0 or ev <= 0.0 else ev / tell * fast
	atk_on_time = ev / atk_speed if ev > 0.0 else 0.6
	_play(clip_name, 0.2, true, atk_speed)
	if not (a["box"] as Array).is_empty():
		_place_tele(name)
	match name:
		"erupt":
			var p: Vector3 = g.player.global_position
			var n := 3 if phase == 1 else 4
			for i in range(n):
				var off := Vector3(randf_range(-2.5, 2.5), 0.0, randf_range(-2.5, 2.5)) if i > 0 else Vector3.ZERO
				_add_hazard(Vector3(p.x, FLOOR, p.z) + off, "erupt", 0.25, true)
			if not can_attack("grab") and randf() < 0.4:
				_root_trap()   # the v1 model has no grab: its eruptions keep the old root trap
		"snare":
			var p: Vector3 = g.player.global_position
			var v: Vector3 = g.player.velocity * Vector3(1, 0, 1)
			_add_hazard(Vector3(p.x, FLOOR, p.z), "snare", 0.35, true)
			var lead := v.normalized() * 3.4 if v.length() > 1.0 else Vector3(3.4, 0, 0).rotated(Vector3.UP, randf() * TAU)
			_add_hazard(Vector3(p.x, FLOOR, p.z) + lead, "snare", 0.6, true)
		"barrage":
			_barrage(to)
		"crownfall":
			var foot := Vector3(g.enemy.global_position.x, FLOOR, g.enemy.global_position.z)
			_disc(foot, CROWN_R, atk_on_time)
			var a0 := atan2(to.x, to.z) + (PI / 6.0 if randf() < 0.35 else 0.0)
			for i in 6:      # six lines out of the blow; the ground between them is safe
				var d := Vector3(sin(a0 + TAU * i / 6.0), 0.0, cos(a0 + TAU * i / 6.0))
				for k in 3:
					_add_hazard(foot + d * (5.4 + 3.0 * k), "erupt", 0.14 + 0.2 * k, true)
		"slam":
			# The root line runs out from the slam along its direction, past the hitbox.
			var foot := Vector3(g.enemy.global_position.x, FLOOR, g.enemy.global_position.z)
			for i in range(4):
				_add_hazard(foot + dir * (6.5 + 2.4 * float(i)), "erupt", 0.12 + 0.12 * float(i), true)

func _aim_of(an: String) -> float:
	return float(paths[an]["aim"]) if paths.has(an) else 0.0

func _place_tele(name: String) -> void:
	var n := _tele(name)
	var e: CharacterBody3D = g.enemy
	var foot := e.global_position.y - ENEMY_HALF + 0.03
	if paths.has(name):
		n.global_transform = Transform3D(Basis(Vector3.UP, atan2(-dir.x, -dir.z)), Vector3(e.global_position.x, foot, e.global_position.z))
		return
	var box: Array = ATTACKS[name]["box"]
	var mid := (float(box[0]) + float(box[1])) * 0.5
	n.global_position = Vector3(e.global_position.x, foot, e.global_position.z) + dir * mid
	n.rotation = Vector3(0.0, atan2(-dir.x, -dir.z), 0.0)

func _show_tele(name: String, ramp: float) -> void:
	var n := _tele(name)
	if not paths.has(name):
		g.fx3d.set_telegraph(n, true, ramp)
		return
	# The same ramp as the box telegraphs: the fill sweeps out from the body, the rim rises.
	n.visible = true
	var r := clampf(ramp, 0.0, 1.0)
	var pre := 1.0 + 0.25 * smoothstep(0.72, 1.0, r) * absf(sin(Time.get_ticks_msec() * 0.025))
	var zm: ShaderMaterial = (n.get_meta("zone") as MeshInstance3D).material_override
	zm.set_shader_parameter("sweep", r)
	zm.set_shader_parameter("pulse", 8.0 + 26.0 * r)
	zm.set_shader_parameter("alpha", 0.52 + 0.34 * r)
	zm.set_shader_parameter("energy", (1.0 + 0.45 * r) * pre)
	var rim: MeshInstance3D = n.get_meta("rim")
	rim.scale = Vector3(1.0, 0.1 + 0.16 * r, 1.0)   # a lip of light on the ground, not a fence round it
	(rim.material_override as ShaderMaterial).set_shader_parameter("alpha", 0.34 + 0.4 * r)
	(rim.material_override as ShaderMaterial).set_shader_parameter("scroll", r * 14.0)
	(n.get_meta("light") as OmniLight3D).light_energy = (0.6 + 2.4 * r) * pre

## The marked area of a limb attack: the union of the sampled limb strips, as one floor shape with
## a glowing rim along its outline (built once per attack).
func _make_path_tele(name: String) -> Node3D:
	var outline := _union_outline(paths[name]["segs"], float(paths[name]["r"]))
	var root := Node3D.new()
	root.name = "MonarchTele_" + name
	g.world_root.add_child(root)
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for q in outline:
		lo = Vector2(minf(lo.x, q.x), minf(lo.y, q.y))
		hi = Vector2(maxf(hi.x, q.x), maxf(hi.y, q.y))
	var gy := 0.06
	# Floor fill. UV.x runs across, UV.y from the far end (0) to the body (1), so the shader's
	# sweep fills from the Monarch outward as on the box telegraphs.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tri := Geometry2D.triangulate_polygon(outline)
	for k in range(0, tri.size(), 3):
		for j in [0, 2, 1, 0, 1, 2]:   # both windings: visible whatever the outline's direction
			var q: Vector2 = outline[tri[k + j]]
			st.set_uv(Vector2((q.x - lo.x) / maxf(hi.x - lo.x, 0.01), 1.0 - clampf(q.y / maxf(hi.y, 0.01), 0.0, 1.0)))
			st.add_vertex(Vector3(q.x, gy, -q.y))
	var zone := MeshInstance3D.new()
	zone.mesh = st.commit()
	zone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	zone.material_override = g.fx3d._mat("res://assets/shaders/fx_ground.gdshader", {
		"shape": 1, "tint": g.fx3d.DANGER, "core_tint": Color("#ff6a5a"), "energy": 1.15, "fill": 1.0, "hatch": 10.0,
		"rect_aspect": hi.y / maxf(hi.x - lo.x, 0.01), "edge_x": 0.0, "edge_y": 0.0, "pulse": 9.0, "sweep": 0.0, "hatch_scroll": 2.2})
	root.add_child(zone)
	# The rim: a curtain along the outline, one metre tall, scaled with the ramp.
	var wt := SurfaceTool.new()
	wt.begin(Mesh.PRIMITIVE_TRIANGLES)
	var per := 0.0
	for k in range(outline.size()):
		per += outline[k].distance_to(outline[(k + 1) % outline.size()])
	var run := 0.0
	for k in range(outline.size()):
		var a2: Vector2 = outline[k]
		var b2: Vector2 = outline[(k + 1) % outline.size()]
		var u0 := run / per
		run += a2.distance_to(b2)
		var u1 := run / per
		var v := [Vector3(a2.x, gy, -a2.y), Vector3(b2.x, gy, -b2.y), Vector3(b2.x, gy + 0.24, -b2.y), Vector3(a2.x, gy + 0.24, -a2.y)]
		var uv := [Vector2(u0, 1), Vector2(u1, 1), Vector2(u1, 0), Vector2(u0, 0)]
		for j in [0, 1, 2, 0, 2, 3, 0, 2, 1, 0, 3, 2]:
			wt.set_uv(uv[j])
			wt.add_vertex(v[j])
	var rim := MeshInstance3D.new()
	rim.mesh = wt.commit()
	rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rim.material_override = g.fx3d._glow({"a": g.fx3d.DANGER, "b": Color("#ff6a5a")}, 1.05, {"profile": 1, "core_width": 0.2, "steps": 8.0, "glitch": 0.0, "rim_outline": 0.2})
	root.add_child(rim)
	var lt := OmniLight3D.new()
	lt.light_color = g.fx3d.DANGER
	lt.omni_range = 6.0
	lt.light_energy = 0.0
	var c := Vector2.ZERO
	for q in outline:
		c += q
	c /= float(outline.size())
	lt.position = Vector3(c.x, 0.7, -c.y)
	root.add_child(lt)
	root.set_meta("zone", zone)
	root.set_meta("rim", rim)
	root.set_meta("light", lt)
	root.set_meta("outline", outline)
	root.visible = false
	return root

## The outline of the union of the limb strips (consecutive samples overlap, so it is one shape).
func _union_outline(segs: Array, r: float) -> PackedVector2Array:
	var acc := PackedVector2Array()
	for sg in segs:
		var a2: Vector2 = sg[0]
		var b2: Vector2 = sg[1]
		var u := (b2 - a2).normalized() if a2.distance_to(b2) > 0.01 else Vector2(0, 1)
		var n := Vector2(-u.y, u.x) * r
		var rect := PackedVector2Array([a2 - u * r + n, b2 + u * r + n, b2 + u * r - n, a2 - u * r - n])
		if acc.is_empty():
			acc = rect
			continue
		var best := acc
		var best_area := -1.0
		for pl in Geometry2D.merge_polygons(acc, rect):
			var ar := absf(_area(pl))
			if ar > best_area:
				best_area = ar
				best = pl
		acc = best
	# Close the saw-teeth between the samples (grow, then shrink back): the marked ground only gains.
	var grown := Geometry2D.offset_polygon(acc, 0.7, Geometry2D.JOIN_ROUND)
	if grown.size() == 1:
		var closed := Geometry2D.offset_polygon(grown[0], -0.7, Geometry2D.JOIN_ROUND)
		if closed.size() == 1:
			return closed[0]
	return acc

func _area(pl: PackedVector2Array) -> float:
	var s2 := 0.0
	for k in range(pl.size()):
		s2 += pl[k].cross(pl[(k + 1) % pl.size()])
	return s2 * 0.5

## Progress of the current clip toward its impact event (0..1), read from the animation itself.
func _tell_progress() -> float:
	if atk == "" or not state.ends_with("_tell"):
		return 1.0
	var clip_name := String(ATTACKS[atk]["clip"])
	var ev := _event_time(clip_name, String(ATTACKS[atk]["on"]))
	if ap != null and String(ap.current_animation) == clip_name and ev > 0.0:
		return clampf(ap.current_animation_position / ev, 0.0, 1.0)
	return clampf(t / maxf(atk_on_time, 0.01), 0.0, 1.0)

func _attack_update(delta: float) -> void:
	var e: CharacterBody3D = g.enemy
	e.velocity = Vector3.ZERO
	var a: Dictionary = ATTACKS[atk]
	if state.ends_with("_tell"):
		# It keeps its aim on him through most of the wind-up, then commits.
		if _tell_progress() < (0.5 if atk == "crownfall" else 0.72):
			var p: Vector3 = g.player.global_position
			var to := Vector3(p.x - e.global_position.x, 0.0, p.z - e.global_position.z)
			if to.length() > 0.3:
				# It turns fast, but he can still get round it. It aims the
				# striking limb at Kael, not its own centre.
				var want := to.normalized().rotated(Vector3.UP, _aim_of(atk))
				var ang := dir.signed_angle_to(want, Vector3.UP)
				dir = dir.rotated(Vector3.UP, clampf(ang, -4.2 * delta, 4.2 * delta)).normalized()
		_lunge(delta)
		_face(dir)
		if not (a["box"] as Array).is_empty():
			_place_tele(atk)
			_show_tele(atk, _tell_progress())
		if t > atk_on_time + 0.5:
			_log_event(String(a["on"]), "watchdog")
			push_warning("Monarch: %s never fired %s; forced" % [a["clip"], a["on"]])
			_impact()
		return
	_face(dir)
	if hit_open:
		_check_hit()
		if t > 0.6:
			hit_open = false   # watchdog for a missing off event
	var clip_name := String(a["clip"])
	var done := t > _clip_len(clip_name) / maxf(atk_speed, 0.01) - atk_on_time - 0.15
	if not chain.is_empty() and t > 0.3:      # the next one is already on its way
		done = true
	if atk == "sweep" and t > 0.4 and not sweep_no_opening:
		# It overextends after the sweep: the growth node on its chest is exposed.
		_cancel_attack()
		state = "stagger"
		t = 0.0
		_play("Stagger", 0.3)
		_say("overextend", "IT OVEREXTENDS - THE SAP CORE IS EXPOSED.")
		return
	if atk == "crownfall" and t > 0.55 and chain.is_empty() or atk == "slam" and phase >= 3 and t > 0.55 and chain.is_empty() and randf() < delta * 6.0:
		if phase == 4:
			return
		_open(decree_open if decree_open > 0.0 else 1.6 if phase < 3 else 2.1)      # its arms are in the floor
		decree_open = 0.0
		return
	if done:
		# Less breathing room than before; in its last phase it barely pauses.
		cooldown = 0.0 if not chain.is_empty() or string_n > 0 and g.current_encounter == "monarch" and cooldown < 50.0 else float(a["cool"]) * (0.42 if phase < 3 else 0.34)
		_cancel_attack()
		state = "chase"
		t = 0.0

func _on_anim_event(event: String) -> void:
	_log_event(event, "anim")
	if defeated or not is_instance_valid(g.enemy):      # the fight can end on a swing
		return
	if event == "roar":
		if state in ["phase_shift", "intro"]:
			g.cam_shake = maxf(g.cam_shake, 0.7)
			g.play_rumble()
		return
	if atk == "":
		return
	var a: Dictionary = ATTACKS[atk]
	if state == atk + "_tell" and event == String(a["on"]):
		_impact()
	elif state == atk and event == String(a["off"]):
		hit_open = false

func _log_event(event: String, source: String) -> void:
	event_log.append([event, source, state, snappedf(t, 0.001)])
	if event_log.size() > 64:
		event_log.pop_front()

func _impact() -> void:
	var a: Dictionary = ATTACKS[atk]
	if teles.has(atk) and is_instance_valid(teles[atk]):
		(teles[atk] as Node3D).visible = false
	state = atk
	t = 0.0
	hit_open = not (a["box"] as Array).is_empty()
	hit_done = false
	var foot := Vector3(_pos().x, FLOOR, _pos().z)
	match atk:
		"slam":
			_quake(foot + dir.rotated(Vector3.UP, -_aim_of("slam")) * 4.4)
		"crownfall":
			_quake(foot + dir * 1.6, 13.0)
			var k: Vector3 = g.player.global_position
			if Vector2(k.x - foot.x, k.z - foot.z).length() < CROWN_R and k.y < FLOOR + 2.6:
				hit_done = true
				if g.boss_blow(float(a["dmg"][1 if phase >= 3 else 0]) * hit_scale, (k - foot) * Vector3(1, 0, 1), {"heavy": true, "unblockable": true}) == "hit" and not g.player_dead:
					g.combat.clash.hurl((k - foot) if Vector2(k.x - foot.x, k.z - foot.z).length() > 0.3 else dir, 10.0, 6.4)
		"sweep":
			g.combat.sfx("swing_heavy", _pos(), 5.0, 0.55)
			for i in 5:
				g.combat.fx.burst("dust", foot + dir.rotated(Vector3.UP, (i - 2) * 0.4) * 5.0, dir.cross(Vector3.UP), 2.0)
		"bash", "grab":
			g.combat.sfx("swing_heavy", _pos(), 3.0, 0.7)
	g.cam_shake = maxf(g.cam_shake, 0.5 if atk in ["sweep", "slam", "erupt", "crownfall"] else 0.25)
	for h in hazards:
		if h.get("wait", false):
			h["wait"] = false
			h["rel"] = true
	if hit_open:
		_check_hit()

## The hitbox test: Kael inside the attack's box, at the Monarch's floor. One hit per swing.
func _check_hit() -> void:
	if hit_done or atk == "":
		return
	var box: Array = ATTACKS[atk]["box"]
	if box.is_empty():
		return
	var e: CharacterBody3D = g.enemy
	var p: Vector3 = g.player.global_position
	var rise := p.y - (e.global_position.y - ENEMY_HALF)
	if rise < -1.0 or rise > 4.0:
		return
	if paths.has(atk) and skel != null:
		# The limb as it is posed this frame, in the committed attack frame.
		var fi := _frame_inv()
		var l := fi * p
		var sg := _limb_segment(LIMBS[atk], fi)
		if not _in_strip(Vector2(l.x, -l.z), sg[0], sg[1], float(paths[atk]["r"])):
			return
	else:
		var rel := Vector3(p.x - e.global_position.x, 0.0, p.z - e.global_position.z)
		var fwd := rel.dot(dir)
		var side := rel.dot(dir.cross(Vector3.UP))
		if fwd < float(box[0]) or fwd > float(box[1]) or absf(side) > float(box[2]):
			return
	var before: float = g.player_health
	var dmg: Array = ATTACKS[atk]["dmg"]
	var res: String = g.boss_blow(float(dmg[1] if phase == 3 else dmg[0]) * hit_scale, dir, {"heavy": atk not in ["bash", "cross"], "unblockable": atk in ["slam", "grab"]})
	if res in ["parried", "blocked", "dodged"]:
		hit_done = true
		_log_event(atk + "_" + res, "hitbox")
	elif float(g.player_health) < before:
		hit_done = true
		_log_event(atk + "_hit", "hitbox")
		if paths.has(atk) and not danger_at(p, 0.05):
			# The live limb reached past the marked area (between two samples): logged for the tests.
			_log_event(atk + "_hit_outside_tele", "hitbox")
			outside_hits += 1
		if g.player_dead:
			return
		if atk == "grab" and seize_cd <= 0.0:
			_seize()
		else:
			_send_flying(atk)
			if atk == "grab":
				_root_trap()

# --- What it does with him ---------------------------------------------------------------------------
var seize_cd := 0.0
var quake_t := 0.0
## [metres, height, how far to the side the limb was travelling]
const FLING := {"cross": [7.5, 4.4, -0.8], "backhand": [10.0, 5.4, 1.5], "sweep": [11.0, 5.6, -1.5], "bash": [7.0, 4.6, 0.6], "slam": [9.0, 6.6, 0.0], "grab": [6.0, 5.0, 0.0]}

func _pos() -> Vector3: return g.enemy.global_position

func _send_flying(id: String) -> void:
	if not FLING.has(id):
		return
	var f: Array = FLING[id]
	var away: Vector3 = (g.player.global_position - _pos()) * Vector3(1, 0, 1)
	away = away.normalized() if away.length() > 0.3 else dir
	var to := (away + dir.cross(Vector3.UP) * float(f[2]) * 0.6).normalized()
	g.combat.clash.hurl(to, float(f[0]), float(f[1]))
	g.combat.hitstop(0.08)
	_flare(g.player.global_position, randf() * 90.0, 2.2, Color(1.0, 0.8, 0.5))
	g.combat.fx.burst("dust", g.player.global_position, to, 1.8)
	g.cam_shake = maxf(g.cam_shake, 0.8)

## In its fist: it lifts him to its face and roars. [LMB] to cut the fingers open, or it drives him into the floor.
func _seize() -> void:
	_cancel_attack()
	seize_cd = 14.0
	state = "hold"
	t = 0.0
	_play("Phase" if has_clip("Phase") else "Grab", 0.3, true, 0.8)
	g.combat.clash.seize(self, func() -> Vector3:
		var hand := body_root.global_position + dir * 2.2 + Vector3.UP * 3.4
		if skel != null:
			var b := skel.find_bone("hand_r")
			if b >= 0:
				var hp := skel.get_bone_global_pose(b)
				hand = skel.global_transform * (hp.origin + hp.basis.y.normalized() * 0.5)
		return Vector3(hand.x, maxf(hand.y, FLOOR + 2.0), hand.z) + dir * 0.4)
	_say("hold", "IT HAS HIM IN ITS FIST. CUT FREE!  [LMB]")
	var side := dir.cross(Vector3.UP) * (1.0 if randf() < 0.5 else -1.0)
	var f := dir
	g.combat.giant.g = g
	g.combat.giant.shot(3.6, func(x: float): return g.player.global_position + side * lerpf(4.6, 3.6, x) + f * 2.6 + Vector3.DOWN * lerpf(1.2, 0.7, x),
		func(_x: float): return g.player.global_position.lerp(body_root.global_position + Vector3.UP * 3.6, 0.3), {"fov": 60.0, "in": 0.35, "out": 0.5})

func let_go(won: bool) -> void:
	if severing:
		_pulled(won)
		return
	g.combat.giant.stop()
	var k: Vector3 = g.player.global_position
	var out := (k - _pos()) * Vector3(1, 0, 1)
	out = out.normalized() if out.length() > 0.5 else dir
	var at := _pos() + out * 3.6
	g.player.global_position = Vector3(at.x, FLOOR + 1.0, at.z)
	g.player_iframes = 0.0
	if won:
		g.player_iframes = 0.8
		g.combat.clash.hurl(out, 3.0, 2.0)
		_flare(k, 30.0, 3.0, Color(1.0, 0.85, 0.5))
		g.combat.fx.burst("amber", k, out, 2.4)
		g.combat.sfx("parry", k, 3.0, 0.7)
		_open(2.2 if phase < 3 else 2.8)      # its hand is cut open and it is off its balance
		g._damage_enemy(30.0, "BROKE FREE")
	else:
		state = "chase"
		cooldown = 1.0
		_quake(Vector3(at.x, FLOOR, at.z), 7.0)
		_play("RootSlam" if has_clip("RootSlam") else "Sweep", 0.1, true)
		ap.seek(1.1, true)
		g.boss_blow(24.0 * hit_scale, out, {"heavy": true, "unblockable": true})
		if not g.player_dead:
			g.combat.clash.hurl(out, 11.0, 6.0)
	g.player.global_position.y = FLOOR + (2.4 if won else 1.3)
	t = 0.0

## The basin floor breaks under its fists, and the roots beneath come up with it.
func _quake(p: Vector3, far := 11.0) -> void:
	quake_t = 1.3
	g.combat.clash.upheave(p + Vector3.UP * 0.1, far * 0.8, 14, Color("#46463c"), 13.0)
	_ring(p, far, Color(1.0, 0.62, 0.3, 0.8), 0.6)
	_crack(p, 5.0, Color(1.0, 0.55, 0.2))
	for i in 8:
		var an := TAU * i / 8.0
		var d := Vector3(sin(an), 0.0, cos(an))
		g.combat.fx.burst("dust", p + d * 2.2, d + Vector3.UP * 0.5, 2.4)
		g.combat.fx.burst("stone", p + d * 1.4, d + Vector3.UP * 1.4, 1.8)
	g.combat.sfx("slam", p, 4.0, 0.45)
	g.combat.hitstop(0.06)
	g.cam_shake = maxf(g.cam_shake, 1.1)

## Closes the hitbox, hides the telegraph and drops eruptions still waiting on an event.
func _cancel_attack() -> void:
	hit_open = false
	if atk != "" and teles.has(atk) and is_instance_valid(teles[atk]):
		(teles[atk] as Node3D).visible = false
	for i in range(hazards.size() - 1, -1, -1):
		if hazards[i].get("wait", false):
			_clear_hazard(hazards[i])
			hazards.remove_at(i)
	atk = ""
	if ap != null:
		ap.speed_scale = 1.0

# --------------------------------------------------------------------------------- tree ----------
## Phase 1 -> 2: it roars (Phase clip), then climbs. Phase 2 starts now, so the hit target is
## shielded through the roar and the threshold is not crossed twice.
func _start_phase_shift() -> void:
	_cancel_attack()
	free_hazards_only()
	_free_walls()
	chain.clear()
	phase = 2
	t = 0.0
	was_hp = g.enemy_health
	state = "phase_shift"
	_play("Phase" if has_clip("Phase") else "Erupt", 0.3, true)
	g.combat.sfx("monarch_roar", _pos(), 6.0, 0.9)
	_say("phase", "\"This ground is mine. All of it.\"")
	var o: Vector3 = body_root.global_position
	var f: Vector3 = -(g.enemy as Node3D).global_transform.basis.z
	g.combat.clash.scene(self, "monarch2")
	_shot(2.1, o + f * 7.0 + Vector3.UP * 0.8, o + f * 5.4 + Vector3.UP * 1.4, o + Vector3.UP * 3.2, 62.0)

func _start_climb() -> void:
	phase = 2
	state = "climbing"
	t = 0.0
	node = null
	free_hazards_only()
	_free_walls()
	_say("climb", "THE MONARCH CLAWS ITS WAY UP THE GREAT TRUNK. CLIMB THE ROOTS TO ITS GROWTH NODE.")
	g.show_toast("One node is left, high on the trunk. The root network climbs there.", Color("#fff0b0"), 5.0)
	_play("Climb", 0.4)
	_set_radius(0.5)
	wave_t = 2.5
	pod_t = 4.0
	if grove != null:
		grove.unseat()

func _tree(delta: float) -> void:
	var e: CharacterBody3D = g.enemy
	if state == "phase_shift":
		body_root.global_position = Vector3(e.global_position.x, e.global_position.y - ENEMY_HALF, e.global_position.z)
		e.velocity = Vector3.ZERO
		if t >= maxf(1.0, _clip_len("Phase") - 0.1):
			_start_plant()
		return
	if state == "plant":      # its own roots drag it home and take hold of it
		e.velocity = Vector3.ZERO
		body_root.global_position = body_root.global_position.lerp(POST, 1.0 - exp(-delta * 2.6))
		body_root.rotation.y = lerp_angle(body_root.rotation.y, PI, 1.0 - exp(-delta * 4.0))
		if t > 0.9 and step == 0:
			step = 1
			_play("Crownfall" if has_clip("Crownfall") else "Erupt", 0.25, true, 1.1)
		if t > 2.0 and step == 1:
			step = 2
			_quake(POST, 13.0)
			grove.set_stage("awake")
			grove.open_nodes((AT[0] - AT[1]) * g.enemy_max_health * 0.28)
			grove.seat(POST)
		if t > 3.6:
			state = "rooted"
			t = 0.0
			cmd_t = 1.6
			_play("Idle", 0.5)
			_set_radius(0.55)
			node = grove.nearest(g.player.global_position, null)
			_say("nodes", "ITS STRENGTH IS IN THE ROOTS NOW. BREAK THE GROWTH THAT FEEDS IT.")
			g.show_toast("Three growths beat in the floor of the basin. While they live, the Monarch cannot be hurt.", Color("#ffd890"), 5.5)
		return
	if state == "rooted":
		_rooted(delta)
		return
	# The body clings to the trunk above the node; the hit target sits on the node.
	var cling := TRUNK + (MODELS[kind]["cling"] as Vector3) + Vector3(0.0, sin(t * 0.7) * (0.12 if has_clip("Cling") else 0.3), 0.0)
	if state == "climbing":
		body_root.global_position = body_root.global_position.lerp(cling, 1.0 - exp(-delta * 1.5))
		body_root.rotation = MODELS[kind]["cling_rot"]
		if t > 2.4:
			state = "clinging"
			e.global_position = NODE + Vector3(0.0, ENEMY_HALF, 0.0)
			# Hanging on: the Cling loop (breathing, weight shifts, talons pulling at the bark).
			if has_clip("Cling"):
				_play("Cling", 0.6)
		e.velocity = Vector3.ZERO
		return
	# A slow sway against the bark on top of the loop: it settles its weight, never drifting over
	# the growth node (the sway is sideways and outward, away from the node, and small).
	var sway := Vector3(sin(t * 0.45) * 0.12, 0.0, maxf(0.0, sin(t * 0.3)) * 0.1)
	body_root.global_position = cling + sway
	body_root.rotation = (MODELS[kind]["cling_rot"] as Vector3) + Vector3(sin(t * 0.37) * 0.025, 0.0, sin(t * 0.45) * 0.03)
	e.global_position = NODE + Vector3(0.0, ENEMY_HALF, 0.0)
	e.velocity = Vector3.ZERO
	node_glow.light_energy = 1.6 + sin(t * 4.0) * 0.6
	# On the floor the basin drives him to the roots. On the roots nothing is dropped on his head: the climb is his.
	# On the deck by the node one half of it is struck, and then the other.
	var k: Vector3 = g.player.global_position
	wave_t -= delta
	pod_t -= delta
	if wave_t <= 0.0:
		wave_t = 4.2
		_erupt_wave()
	if pod_t <= 0.0:
		if k.y > NODE.y - 1.0:
			pod_t = 4.4
			step += 1
			var deck := NODE + Vector3(1.6, 0.05, 0.4)
			_add_hazard(deck + Vector3(-1.15 if step % 2 == 0 else 1.15, 0.0, 0.0), "pod", 1.7)
		elif k.y < FLOOR + 1.6:
			pod_t = 2.8
			_add_hazard(Vector3(k.x, FLOOR, k.z), "fall", 1.35)

# --- Stage 2: the forest does its fighting -----------------------------------------------------------
func _start_plant() -> void:
	state = "plant"
	t = 0.0
	step = 0
	_say("forest", "THE FOREST WAKES.")
	var eye := CENTER + Vector3(10.0, 2.0, 15.0)
	_shot(3.5, eye, eye + Vector3(-3.0, 4.5, 3.0), POST + Vector3.UP * 5.0, 68.0)

func _rooted(delta: float) -> void:
	var e: CharacterBody3D = g.enemy
	var k: Vector3 = g.player.global_position
	body_root.global_position = POST
	e.velocity = Vector3.ZERO
	# What he has cut since the last frame came out of the node he was at.
	var cut: float = was_hp - float(g.enemy_health)
	if cut > 0.0 and node != null:
		node["left"] = float(node["left"]) - cut
		if float(node["left"]) <= 0.0:
			grove.burst_node(node)
			_play("Hurt", 0.1, true, 0.8)
			g.combat.sfx("monarch_roar", POST, 5.0, 1.15)
			node = null
			cmd_t = maxf(cmd_t, 1.5)
			var n: int = grove.alive_nodes().size()
			g._show_message("ONE OF ITS ROOTS IS DEAD. %d LEFT ON THE FLOOR." % n if n > 0 else "THE FLOOR IS SILENT. IT TEARS ITSELF LOOSE.")
	node = grove.nearest(k, node)
	if node == null:
		# Whatever is left of this stage's health above the last node's share goes with the third growth.
		g.enemy_health = minf(g.enemy_health, g.enemy_max_health * (AT[1] + (AT[0] - AT[1]) * 0.16))
		_start_climb()
		was_hp = g.enemy_health
		return
	was_hp = g.enemy_health
	e.global_position = (node["at"] as Vector3) + Vector3.UP * ENEMY_HALF
	var to := (k - POST) * Vector3(1, 0, 1)
	if to.length() > 0.5:
		body_root.rotation.y = lerp_angle(body_root.rotation.y, atan2(-to.x, -to.z), 1.0 - exp(-delta * 1.5))
	if volley > 0:
		volley_t -= delta
		if volley_t <= 0.0:
			volley -= 1
			volley_t = 0.55
			_throw(_stone(1.5), k, 21.0)
			_play("AttackR" if volley % 2 == 1 else "Attack", 0.1, true, 1.7)
	cmd_t -= delta
	if cmd_t <= 0.0:
		_command(k)
	elif String(ap.current_animation) not in ["Erupt", "Crownfall", "Hurt", "Phase", "Attack", "AttackR", "RootSlam"] or not ap.is_playing():
		_play("Idle", 0.4)

## One order at a time, never the same twice, and always time to answer it.
func _command(k: Vector3) -> void:
	var left: int = grove.alive_nodes().size()
	var pool := ["wrath", "lash", "tide", "hunt", "hunt", "volley", "volley"] + (["hedge"] if walls.is_empty() else [])
	pool = pool.filter(func(c): return c != last_cmd)
	last_cmd = pool[randi() % pool.size()]
	cmd_t = 1.7 + 0.4 * left
	var floor_k := Vector3(k.x, FLOOR, k.z)
	match last_cmd:
		"wrath":
			_say("wrath", "LOOK UP.")
			_play("Phase", 0.2, true, 1.3)
			_wrath(floor_k, 3 if left > 1 else 5)
		"lash":
			_play("Erupt", 0.2, true)
			var v: Vector3 = g.player.velocity * Vector3(1, 0, 1)
			var ahead := v.normalized() * 2.8 if v.length() > 1.0 else Vector3(2.8, 0, 0)
			for i in 4:
				_add_hazard(floor_k + ahead * i + Vector3(randf_range(-0.6, 0.6), 0, randf_range(-0.6, 0.6)), "snare" if i == 1 else "erupt", 1.05 + 0.24 * i)
		"hunt":
			_play("RootSlam", 0.12, true, 1.5)
			_say("hunt", "SOMETHING IS RUNNING UNDER THE FLOOR. TURN ACROSS IT.")
			var to := (floor_k - POST).normalized()
			_hunt(Vector3(POST.x, FLOOR, POST.z) + to * 3.0, to.rotated(Vector3.UP, 0.7), 0.75)
			_hunt(Vector3(POST.x, FLOOR, POST.z) + to * 3.0, to.rotated(Vector3.UP, -0.7), 1.15)
		"volley":      # it tears up what it stands on and throws it at him, one after another
			_play("Attack", 0.15, true, 1.0)
			volley = 3 if left < 3 else 2
			volley_t = 0.75
		"tide":
			_say("tide", "THE FLOOR ITSELF COMES AT HIM. OVER IT, THROUGH IT, OR UP OUT OF ITS WAY.")
			_play("Crownfall" if has_clip("Crownfall") else "Erupt", 0.2, true, 1.1)
			tide_t = 1.1
		"hedge":
			_play("Erupt", 0.2, true)
			_raise_wall()

var tide_t := -1.0
var volley := 0
var volley_t := 0.0
var snare_cd := 0.0
func _wrath(at: Vector3, n: int) -> void:
	_add_hazard(at, "fall", 1.3)
	for i in range(1, n):
		var an := TAU * i / float(n - 1) + randf() * 0.8
		_add_hazard(at + Vector3(sin(an), 0.0, cos(an)) * randf_range(3.6, 5.4), "fall", 1.3 + 0.28 * i)

## Four lines of roots come across the floor, one after another, each with a gap in it somewhere else.
func _barrage(to: Vector3) -> void:
	var f := to.normalized() if to.length() > 0.1 else dir
	var side := f.cross(Vector3.UP)
	var o := Vector3(_pos().x, FLOOR, _pos().z)
	var gap := 0
	for row in 4:
		gap = clampi(gap + (randi() % 3 - 1), -2, 2) if row > 0 else randi() % 3 - 1
		for i in range(-3, 4):
			if i == gap or i == gap + 1:
				continue
			var p := o + f * (4.2 + 3.3 * row) + side * 2.5 * i
			if Vector2(p.x - CENTER.x, p.z - CENTER.z).length() < 18.0:
				_add_hazard(p, "erupt", 0.35 + 0.55 * row, true)

# --- Stage 3 -----------------------------------------------------------------------------------------
var decree_open := 0.0
var drop_at := Vector3.ZERO

func _start_decree() -> void:
	last_attack = "decree"
	chain = ["sweep", "bash", "sweep", "slam", "crownfall"]
	decree_open = 3.0
	cooldown = 0.0
	_say("decree", "\"KNEEL.\"")
	g.combat.sfx("monarch_roar", _pos(), 5.0, 1.1)

## The roots under it throw it up; it comes down on where he was.
func _start_descent() -> void:
	last_attack = "descent"
	state = "descent"
	t = 0.0
	step = 0
	_play("Phase", 0.2, true, 1.6)
	g.combat.sfx("monarch_roar", _pos(), 4.0, 1.2)

func _descent(delta: float) -> void:
	var e: CharacterBody3D = g.enemy
	var base := FLOOR + ENEMY_HALF + 0.05
	var k: Vector3 = g.player.global_position
	match step:
		0:
			_face((k - e.global_position) * Vector3(1, 0, 1))
			if t > 0.75:
				step = 1
				_quake(Vector3(e.global_position.x, FLOOR, e.global_position.z), 6.0)
				_play("Climb", 0.2, true)
		1:
			e.global_position.y = base + 8.5 * smoothstep(0.75, 1.35, t)
			if t > 1.2:
				step = 2
				var to := (k - CENTER) * Vector3(1, 0, 1)
				drop_at = CENTER + to.limit_length(13.5)
				drop_at.z = maxf(drop_at.z, -45.0)
				_disc(drop_at, 4.3, 1.15)
				if has_clip("Crownfall"):
					_play("Crownfall", 0.25, true, 1.0)
		2:
			var u := clampf((t - 1.35) / 1.0, 0.0, 1.0)
			var from := e.global_position
			e.global_position = Vector3(lerpf(from.x, drop_at.x, 1.0 - exp(-delta * 5.5)), base + 8.5 * (1.0 - pow(u, 3.0)), lerpf(from.z, drop_at.z, 1.0 - exp(-delta * 5.5)))
			if u >= 1.0:
				e.global_position = Vector3(drop_at.x, base, drop_at.z)
				_quake(drop_at, 13.0)
				grove.tide(drop_at, 9.0, 3, 15.0)
				if Vector2(k.x - drop_at.x, k.z - drop_at.z).length() < 4.3 and k.y < FLOOR + 3.0:
					var away := (k - drop_at) * Vector3(1, 0, 1)
					if g.boss_blow(30.0 * hit_scale, away, {"heavy": true, "unblockable": true}) == "hit" and not g.player_dead:
						g.combat.clash.hurl(away if away.length() > 0.3 else dir, 11.0, 6.5)
				e.global_position = Vector3(drop_at.x, base, drop_at.z)
				_open(2.3)
	body_root.global_position = Vector3(e.global_position.x, e.global_position.y - ENEMY_HALF, e.global_position.z)

# --- Its weight in motion ------------------------------------------------------------------------------
## It steps into its blows. In the first part of a wind-up it closes to where the blow would land.
func _lunge(delta: float) -> void:
	if not paths.has(atk) or _tell_progress() > 0.74:
		return
	var to: Vector3 = (g.player.global_position - _pos()) * Vector3(1, 0, 1)
	var rg := hit_range(atk)
	var over := to.length() - lerpf(rg.x, rg.y, 0.55)
	if over < 0.3 or to.normalized().dot(-(g.enemy as Node3D).global_basis.z) < 0.4:
		return
	g.enemy.velocity = to.normalized() * minf(over * 8.0, 13.0 if phase >= 3 else 11.0)
	g.enemy.move_and_slide()
	_hold_ground()
	if randf() < delta * 14.0:
		g.combat.fx.burst("dust", Vector3(_pos().x, FLOOR, _pos().z), -to, 1.3)

## Head down, and it comes. Straight, and it cannot turn; whatever is at the end of it is what it hits.
func _start_charge(to: Vector3) -> void:
	last_attack = "charge"
	string_n = 0
	state = "charge"
	t = 0.0
	step = 0
	hit_done = false
	dir = to.normalized()
	_face(dir)
	_play("Idle", 0.15, true, 1.6)
	g.combat.sfx("monarch_roar", _pos(), 4.0, 1.35)
	lane = _mark(3.4, 17.0)
	_say("charge", "IT LOWERS ITS HEAD.")

func _charge(delta: float) -> void:
	var e: CharacterBody3D = g.enemy
	var k: Vector3 = g.player.global_position
	var foot := Vector3(e.global_position.x, FLOOR, e.global_position.z)
	if step == 0:
		if t < 0.45:      # it follows him until it goes
			var to := (k - e.global_position) * Vector3(1, 0, 1)
			if to.length() > 0.5:
				dir = dir.slerp(to.normalized(), 1.0 - exp(-delta * 7.0)).normalized()
			_face(dir)
			if to.length() < 7.0:      # too near to run at: it goes back for room, still facing him
				e.velocity = -dir * 8.0
				e.move_and_slide()
				_hold_ground()
		if is_instance_valid(lane):
			lane.global_position = foot + dir * 9.0 + Vector3.UP * 0.04
			lane.rotation.y = atan2(-dir.x, -dir.z)
			_warn(lane, true, clampf(t / 0.7, 0.0, 1.0))
		if t > 0.7 / (1.2 if phase >= 3 else 1.0):
			step = 1
			t = 0.0
			if is_instance_valid(lane):
				lane.queue_free()
			_play("Walk", 0.1, false, 1.0)
		return
	e.velocity = dir * lerpf(8.0, 16.5, minf(1.0, t * 3.0))
	e.move_and_slide()
	if rig == null:
		foot_t -= delta
	if foot_t <= 0.0:
		foot_t = 0.24
		g.combat.sfx("giant_step", foot, 5.0, 1.1)
		g.combat.fx.burst("dust", foot, -dir + Vector3.UP * 0.5, 2.4)
		g.combat.fx.burst("stone", foot, -dir + Vector3.UP, 1.2)
		g.cam_shake = maxf(g.cam_shake, 0.4)
	var rel := (k - e.global_position) * Vector3(1, 0, 1)
	if not hit_done and rel.length() < 2.5 and rel.dot(dir) > -0.4 and k.y < FLOOR + 3.0:
		var res: String = g.boss_blow((27.0 if phase >= 3 else 23.0) * hit_scale, dir, {"heavy": true, "unblockable": true})
		hit_done = true
		if res == "hit" and not g.player_dead:
			g.combat.clash.hurl(dir + rel.normalized() * 0.35, 13.0, 6.0)
			g.combat.hitstop(0.1)
			_flare(k, 0.0, 2.6, Color(1.0, 0.85, 0.6))
	for i in range(walls.size() - 1, -1, -1):      # its own hedge does not stop it
		var w: Dictionary = walls[i]
		var wr: Vector3 = e.global_position - (w["mid"] as Vector3)
		if w["up"] and absf(wr.dot(w["away"])) < 2.6 and absf(wr.dot(w["side"])) < 6.2:
			_wall_break(i)
	var out := Vector2(e.global_position.x - CENTER.x, e.global_position.z - CENTER.z)
	var crash := out.length() > 15.6 and out.dot(Vector2(dir.x, dir.z)) > 0.0 or e.global_position.z < -46.0 and dir.z < -0.3
	if crash or t > 1.5:
		_hold_ground()
		if crash:
			_quake(foot + dir * 1.8, 7.0)
			grove.break_column(e.global_position, dir)
			if rig != null:
				rig.kick(-dir, 3.0)
			_open(2.6)      # stone against stone: it has knocked the sense out of itself
		else:
			g.combat.fx.burst("dust", foot, dir, 2.6)
			state = "chase"
			t = 0.0
			cooldown = 0.25

## A piece of its own floor, torn out and thrown.
func _start_boulder() -> void:
	last_attack = "boulder"
	string_n = 0
	state = "boulder"
	t = 0.0
	step = 0
	_play("Grab", 0.12, true, 1.6)

## A mossy stone out of the clearing, `size` metres across, turning about its own middle.
func _stone(size: float) -> Node3D:
	var root := Node3D.new()
	var body := (load("res://assets/props/moss_rock_%s.glb" % ["a", "b"].pick_random()) as PackedScene).instantiate() as Node3D
	root.add_child(body)
	var box := AABB()
	for n in body.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var x := Transform3D.IDENTITY
		var p: Node = mi
		while p != root and p is Node3D:
			x = (p as Node3D).transform * x
			p = p.get_parent()
		var bb: AABB = x * mi.get_aabb()
		box = bb if box.size == Vector3.ZERO else box.merge(bb)
	var s := size / maxf(0.01, maxf(box.size.x, maxf(box.size.y, box.size.z)))
	body.scale *= s
	body.position = body.position * s - box.get_center() * s
	return root

func _hand() -> Vector3:
	if skel != null:
		var b := skel.find_bone("hand_r")
		if b >= 0:
			var hp := skel.get_bone_global_pose(b)
			return skel.global_transform * (hp.origin + hp.basis.y.normalized() * 0.7)
	return _pos() + dir * 2.0 + Vector3.UP * 2.0

func _boulder(delta: float) -> void:
	var k: Vector3 = g.player.global_position
	var to := (k - _pos()) * Vector3(1, 0, 1)
	if to.length() > 0.5 and step < 2:
		dir = dir.slerp(to.normalized(), 1.0 - exp(-delta * 5.0)).normalized()
		_face(dir)
	if step == 0 and t > 0.5:
		step = 1
		rock = _stone(2.0)
		g.world_root.add_child(rock)
		var h := _hand()
		g.combat.fx.burst("stone", Vector3(h.x, FLOOR + 0.2, h.z), Vector3.UP, 2.4)
		g.combat.fx.burst("dust", Vector3(h.x, FLOOR, h.z), Vector3.UP, 2.6)
		_crack(Vector3(h.x, FLOOR, h.z), 2.4, Color(1.0, 0.55, 0.2))
		g.combat.sfx("stone_shift", h, 4.0, 1.1)
		_play("Attack", 0.25, true, 1.3)
	if step == 1:
		if is_instance_valid(rock):
			rock.global_position = _hand()
			rock.rotation += Vector3(0.6, 0.9, 0.3) * delta
		if t > 1.12:
			step = 2
			var v: Vector3 = g.player.velocity * Vector3(1, 0, 1)
			var land := Vector3(k.x, FLOOR, k.z) + v * 0.35
			var dur := clampf(to.length() / 19.0, 0.55, 0.95)
			_disc(land, 2.5, dur)
			rocks.append({"n": rock, "a": rock.global_position, "b": land, "t": 0.0, "dur": dur})
			rock = null
			g.combat.sfx("swing_heavy", _pos(), 5.0, 0.6)
	if t > 1.5:
		state = "chase"
		t = 0.0
		cooldown = 0.35 if phase < 3 else 0.1

func _throw(n: Node3D, k: Vector3, v: float) -> void:
	if n.get_parent() == null:
		g.world_root.add_child(n)
	n.global_position = _hand() if state != "rooted" else body_root.global_position + Vector3.UP * 3.6 + (k - body_root.global_position).normalized() * 1.6
	var land: Vector3 = Vector3(k.x, FLOOR, k.z) + (g.player.velocity * Vector3(1, 0, 1)) * 0.3
	var dur := clampf((k - n.global_position).length() / v, 0.45, 1.1)
	_disc(land, 2.2, dur)
	rocks.append({"n": n, "a": n.global_position, "b": land, "t": 0.0, "dur": dur})
	g.combat.sfx("swing_heavy", _pos(), 5.0, 0.7)

func _tick_rocks(delta: float) -> void:
	for i in range(rocks.size() - 1, -1, -1):
		var r: Dictionary = rocks[i]
		r["t"] = float(r["t"]) + delta
		var u := minf(1.0, float(r["t"]) / float(r["dur"]))
		var n: Node3D = r["n"]
		n.global_position = (r["a"] as Vector3).lerp(r["b"], u) + Vector3.UP * sin(u * PI) * 1.6
		n.rotation += Vector3(7.0, 4.0, 2.0) * delta
		if u < 1.0:
			continue
		var at: Vector3 = r["b"]
		n.queue_free()
		rocks.remove_at(i)
		for q in 5:
			var d := Vector3(sin(TAU * q / 5.0), 0.9, cos(TAU * q / 5.0))
			g.combat.fx.burst("stone", at + Vector3.UP * 0.4, d, 2.4)
			g.combat.fx.burst("dust", at, d, 2.4)
		_crack(at, 2.8, Color(1.0, 0.55, 0.2))
		g.combat.sfx("slam", at, 4.0, 0.75)
		g.cam_shake = maxf(g.cam_shake, 0.7)
		var k: Vector3 = g.player.global_position
		var away := (k - at) * Vector3(1, 0, 1)
		if away.length() < 2.5 and k.y < FLOOR + 3.0 and g.boss_blow(20.0 * hit_scale, away, {"heavy": true, "unblockable": true, "ranged": true}) == "hit" and not g.player_dead:
			g.combat.clash.hurl(away if away.length() > 0.3 else dir, 7.0, 6.0)

func _tick_rig() -> void:
	if rig == null:
		return
	rig.aim = g.player.global_position + Vector3.UP * 0.3
	rig.look = 0.0 if state in ["stagger", "doomed", "sever", "hold", "falling", "clinging", "climbing"] or defeated else 1.0 if state in ["chase", "rooted", "boulder", "intro"] else 0.55
	var v := Vector2(g.enemy.velocity.x, g.enemy.velocity.z).length()
	var ground: bool = state in ["chase", "charge"] and not (state == "charge" and step == 0) and hurt_t <= 0.0 and phase != 2 and not defeated
	rig.pace = v if ground and v > 5.0 else 0.0
	rig.floor_at = FLOOR
	rig.plant = not (state in ["pounce", "falling", "climbing", "clinging", "phase_shift"] or defeated and kind != DEFAULT_MODEL)
	rig.crouch = 1.0 if state == "charge" and step == 0 or state == "pounce" and step == 0 else 0.45 if state == "pounce" and step == 1 else 0.0
	rig.lean = 0.5 if state == "charge" and step == 1 else 0.2 if state == "charge" else 0.45 if state == "pounce" and step == 1 else 0.12 if state == "chase" and phase >= 3 else 0.0
	if rig.stepped:
		rig.stepped = false
		if state == "charge":
			foot_t = 0.0
		else:
			var p := Vector3(_pos().x, FLOOR + 0.05, _pos().z)
			g.combat.sfx("giant_step", p, 3.0, randf_range(0.95, 1.1))
			g.combat.fx.burst("dust", p, Vector3.UP, 1.6)
			g.cam_shake = maxf(g.cam_shake, 0.16)
	rig.effort = 0.0 if defeated else [0.0, 0.0, 0.35, 0.8, 1.0][phase]

# --- Stage 4: the last root ----------------------------------------------------------------------------
func _start_last() -> void:
	_cancel_attack()
	free_hazards_only()
	_free_walls()
	chain.clear()
	phase = 4
	tries = 0
	_last_round()
	grove.set_stage("last_root")
	_say("last", "IT WILL NOT FALL. IT GIVES THE LAST OF ITSELF TO THE ROOTS.")
	var eye := CENTER + Vector3(-9.0, 3.0, 14.0)
	_shot(3.4, eye, eye + Vector3(-5.0, 9.0, 5.0), body_root.global_position + Vector3.UP * 6.0, 74.0)

func _last_round() -> void:
	state = "last_root"
	t = 0.0
	step = 0
	_play("Crownfall" if has_clip("Crownfall") else "Erupt", 0.25, true)
	g.combat.sfx("monarch_roar", _pos(), 7.0, 0.8)

## [when, what]. The first round is the whole of it; if he cannot finish it in the opening, a short one follows.
const LAST := [[3.9, "tide"], [5.4, "wrath"], [7.2, "barrage"], [9.9, "tide2"], [11.4, "wrath5"], [13.2, "tide"], [14.4, "end"]]
const LAST_AGAIN := [[1.6, "tide"], [2.8, "wrath"], [4.6, "tide2"], [6.2, "end"]]

func _last(delta: float) -> void:
	var e: CharacterBody3D = g.enemy
	var k: Vector3 = g.player.global_position
	e.velocity = Vector3.ZERO
	body_root.global_position = Vector3(e.global_position.x, e.global_position.y - ENEMY_HALF, e.global_position.z)
	body_root.rotation.y = e.rotation.y
	var to := (k - e.global_position) * Vector3(1, 0, 1)
	if state.ends_with("_tell") or state in ATTACKS:      # its last blow
		_attack_update(delta)
		if atk == "" and state in ["chase", "stagger"]:
			_kneel()
		return
	match state:
		"last_root":
			if ap != null and String(ap.current_animation) == "Crownfall" and ap.current_animation_position > 1.36:
				ap.speed_scale = 0.0      # both arms in the floor, and they stay there
			g.cam_shake = maxf(g.cam_shake, 0.12)
			var plan: Array = LAST if tries == 0 else LAST_AGAIN
			var foot := Vector3(e.global_position.x, FLOOR, e.global_position.z)
			while step < plan.size() and t > float(plan[step][0]):
				match String(plan[step][1]):
					"tide":
						grove.tide(foot, 8.5, 3)
						_ring(foot, 5.0, Color(1.0, 0.6, 0.25, 0.8), 0.4)
					"tide2":
						grove.tide(foot, 8.0, 3)
						get_tide_later = 1.1
					"wrath":
						_wrath(Vector3(k.x, FLOOR, k.z), 4)
					"wrath5":
						_wrath(Vector3(k.x, FLOOR, k.z), 6)
					"barrage":
						_barrage(to)
						for h in hazards:
							if h.get("wait", false):
								h["wait"] = false
								h["t"] = float(h["t"]) + 0.8
								h["max"] = h["t"]
					"end":
						tries += 1
						_say("spent", "THE ROOTS LET GO OF EACH OTHER. NOW.")
						g.combat.sfx("root_burst", _pos(), 5.0, 0.6)
						_open(5.5 if tries == 1 else 4.6)
						return
				step += 1
		"stagger":
			if t > open_len:
				_last_round()
		"doomed":
			if t < 0.3:
				return
			_face_slow(to, delta)
			if tries >= 0 and (to.length() < 4.6 and t > 1.2 or t > 7.0):
				tries = -1      # one more, with what is left in one arm
				if can_attack("bash") and to.length() < 8.0:
					_begin_attack("bash", to)
					ap.speed_scale *= 0.85
		"sever":
			_sever_tick(delta)
		"chase":
			_kneel()

var get_tide_later := -1.0

func _face_slow(to: Vector3, delta: float) -> void:
	if to.length() > 0.3:
		g.enemy.rotation.y = lerp_angle(g.enemy.rotation.y, atan2(-to.x, -to.z), 1.0 - exp(-delta * 2.0))
		dir = -g.enemy.global_basis.z

## Spent. It will not get up; it is still a king.
func _kneel() -> void:
	var first: bool = tries >= 0
	state = "doomed"
	t = 0.0
	g.enemy_health = 1.0
	_play("Stagger", 0.3, true, 1.0)
	if ap != null:
		ap.speed_scale = 1.0
	if first:
		g.combat.slow_motion(0.4, 0.5)
		g.combat.sfx("monarch_roar", _pos(), 4.0, 0.6)
		_grow_feed()
		_say("kneel", "IT KNEELS. A BLACK ROOT RUNS FROM ITS HEART INTO THE GROUND, AND IT IS STILL DRINKING.")
	var me := self
	g.get_tree().create_timer(0.95).timeout.connect(func():      # held on its knee, not getting up again
		if me.state == "doomed" and me.ap != null and String(me.ap.current_animation) == "Stagger":
			me.ap.speed_scale = 0.0)

func use_prompt() -> String:
	if state == "doomed" and tries < 0:
		return "[F]  CUT THE ROOT" if _near_enough() else "END IT"
	return ""

func _near_enough() -> bool:
	return ((g.player.global_position - _pos()) * Vector3(1, 0, 1)).length() < 4.6

func use_key() -> bool:
	if state != "doomed" or tries >= 0 or not _near_enough():
		return false
	state = "sever"
	t = 0.0
	step = 0
	var o := _pos()
	var f: Vector3 = (g.player.global_position - o) * Vector3(1, 0, 1)
	f = f.normalized() if f.length() > 0.3 else dir
	g.enemy.rotation.y = atan2(-f.x, -f.z)
	dir = f
	g.combat.lock_target = null
	g._place_player(Vector3(o.x, FLOOR + 1.0, o.z) + f * 2.6, atan2(f.x, f.z))
	var side: Vector3 = f.cross(Vector3.UP)
	g.combat.giant.g = g
	g.combat.giant.shot(9.0, func(x: float): return o + f * lerpf(5.4, 4.2, minf(1.0, x * 2.0)) + side * lerpf(4.6, 3.6, minf(1.0, x * 2.0)) + Vector3.UP * lerpf(0.9, 0.35, minf(1.0, x * 2.0)),
		func(_x: float): return o + f * 1.5 + Vector3.UP * 0.75, {"fov": 56.0, "in": 0.5, "out": 0.9})
	g.combat._start("exec_big")
	return true

func _sever_tick(_delta: float) -> void:
	g.player_iframes = maxf(g.player_iframes, 0.4)
	if step == 0 and t > 0.95:
		step = 1
		var h := heart_point()
		_flare(h, 80.0, 3.0, Color(1.0, 0.8, 0.45))
		g.combat.fx.burst("amber", h, dir, 2.6)
		g.combat.sfx("core_hit", h, 5.0, 0.6)
		g.combat.hitstop(0.14)
		core_hit = 1.0
	elif step == 1 and t > 1.25:
		step = 2
		severing = true
		state = "hold"
		var at: Vector3 = g.player.global_position
		g.combat.clash.seize(self, func() -> Vector3: return at, "[LMB]  SEVER THE ROOT", "lock")

func _pulled(won: bool) -> void:
	if not won and tries > -3:      # it holds on; so does he
		tries -= 1
		var at: Vector3 = g.player.global_position
		g.combat.clash.seize(self, func() -> Vector3: return at, "[LMB]  SEVER THE ROOT", "lock")
		g.combat.clash.push = 0.5
		return
	severing = false
	_cut()

## The root parts. What the forest had lent it goes back, all at once.
func _cut() -> void:
	defeated = true
	state = "yield"
	t = 0.0
	var h := heart_point()
	var fx = g.combat.fx
	g.combat.slow_motion(0.9, 0.3)
	g.combat.hitstop(0.16)
	_flash(h, Color(1.0, 0.75, 0.4), 9.0, 26.0)
	for i in 5:
		fx.burst("amber", h, Vector3(sin(TAU * i / 5.0), 0.6, cos(TAU * i / 5.0)), 2.8)
	_ring(Vector3(h.x, FLOOR + 0.1, h.z), 16.0, Color(1.0, 0.75, 0.4, 0.9), 0.9)
	g.combat.sfx("root_burst", h, 7.0, 0.5)
	g.combat.sfx("monarch_roar", h, 5.0, 0.5)
	_quake(Vector3(_pos().x, FLOOR, _pos().z), 8.0)
	g.play_rumble()
	if is_instance_valid(feed):
		for c in feed.get_children():
			if c is MeshInstance3D:      # cut through: it thrashes, and goes back where it came from
				Grove._grow_to(c, 0.0, 1.5)
	_drop_crown()
	free_hazards_only()
	_play("Stagger", 0.3, true, 0.5)
	g.quiet_level = true      # nothing gold and swirling over this
	var g_ = g
	g.get_tree().create_timer(3.0).timeout.connect(func(): g_.quiet_level = false)
	g.combat.last_blow(h)
	g._show_message("THE MONARCH YIELDS")

# --- Its heart, its cracks, its crown ----------------------------------------------------------------------
func _dress_heart() -> void:
	overlay = ShaderMaterial.new()
	overlay.shader = load("res://assets/shaders/monarch_fracture.gdshader")
	if RenderingServer.get_current_rendering_method() == "gl_compatibility":
		# There an added layer makes the body under it be added too, and it is seen through: laid over it instead.
		var plain := Shader.new()
		var code: String = overlay.shader.code
		plain.code = code.replace("blend_add", "blend_mix").insert(code.rfind("}") , "	float lit = max(ALBEDO.r, max(ALBEDO.g, ALBEDO.b));\n	ALPHA = clamp(lit, 0.0, 1.0);\n	ALBEDO /= max(lit, 0.001);\n")
		overlay.shader = plain

var _frac := 0.0
func _update_heart(delta: float) -> void:
	if get_tide_later > 0.0:
		get_tide_later -= delta
		if get_tide_later <= 0.0 and state == "last_root":
			grove.tide(Vector3(_pos().x, FLOOR, _pos().z), 8.0, 3)
	if tide_t > 0.0:
		tide_t -= delta
		if tide_t <= 0.0 and state == "rooted":
			_quake(POST + Vector3.BACK * 1.5, 5.0)
			grove.tide(POST, 8.5, 2 if grove.alive_nodes().size() < 2 else 3)
	core_hit = maxf(0.0, core_hit - delta * 3.5)
	var want: float = 0.0 if defeated else [0.0, 0.0, 0.12, 0.62, 1.0][phase]
	if state == "stagger" and phase == 1:
		want = 0.18
	var before := _frac
	_frac = move_toward(_frac, want, delta * (0.5 if not defeated else 0.25))
	if _frac > 0.001 and before <= 0.001:
		for m in model.find_children("*", "MeshInstance3D", true, false):
			(m as MeshInstance3D).material_overlay = overlay
	elif _frac <= 0.001 and before > 0.001:
		for m in model.find_children("*", "MeshInstance3D", true, false):
			(m as MeshInstance3D).material_overlay = null
	if _frac > 0.001:
		overlay.set_shader_parameter("heart_at", heart_point())
		overlay.set_shader_parameter("amount", _frac)
		overlay.set_shader_parameter("hit", core_hit)
	if core_light != null:
		var beat := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.001 * (3.0 + 2.0 * phase))
		var e: float = [1.5, 1.5, 2.2, 3.0, 4.2][phase] * (0.8 + 0.3 * beat) + 5.0 * core_hit
		if state == "intro":
			e *= smoothstep(0.0, 2.0, t)
		core_light.light_energy = lerpf(core_light.light_energy, 0.25 if defeated else e, 1.0 - exp(-delta * (1.0 if defeated else 9.0)))
	if phase >= 3 and crown == null and not defeated and state != "falling":
		_grow_crown()

## Broken, the crown runs wild: thorned roots burst up through it. When the root is cut they come off in one piece.
func _grow_crown() -> void:
	if skel == null or skel.find_bone("head") < 0:
		return
	var hold := BoneAttachment3D.new()
	hold.bone_name = "head"
	skel.add_child(hold)
	crown = Node3D.new()
	hold.add_child(crown)
	var hp := skel.get_bone_global_pose(skel.find_bone("head"))
	crown.basis = hp.basis.orthonormalized().inverse()      # upright whatever way the bone points
	crown.position = crown.basis * Vector3(0.0, 0.42, 0.0)
	var defs := []
	for i in 11:
		var an := TAU * i / 11.0
		defs.append([cos(an) * 0.3, sin(an) * 0.3, an, 0.8 + 0.5 * absf(sin(i * 2.3)), 0.085, 0.55, -0.8 - 0.4 * (i % 2), 0.04 * (i % 5)])
	var wild := MeshInstance3D.new()
	wild.mesh = Grove.sprout(defs, 14, 7, 4)
	wild.material_override = Grove.live_mat("sick")
	wild.position.y = -0.08
	crown.add_child(wild)
	Grove._born(wild, 0.0)
	Grove._grow_to(wild, 1.0, 1.5)
	for i in 0:
		var an := TAU * i / 11.0
		var d := Vector3(sin(an), 0.0, cos(an))
		var h := 0.62 + 0.42 * absf(sin(i * 2.3))
		var pts := PackedVector3Array()
		for j in 9:
			var u := j / 8.0
			pts.append(d * (0.30 + 0.34 * sin(u * 2.2)) + Vector3.UP * (h * u - 0.1) + d.cross(Vector3.UP) * sin(u * 4.0 + i) * 0.09)
		var m := MeshInstance3D.new()
		m.mesh = Grove.tube(pts, 0.07, 0.008, 4, 600 + i, 6)
		m.material_override = Grove.root_mat(true)
		crown.add_child(m)
	var ring := PackedVector3Array()
	for j in 25:
		var an := TAU * j / 24.0
		ring.append(Vector3(sin(an) * 0.33, 0.05 * sin(an * 5.0), cos(an) * 0.33))
	var r := MeshInstance3D.new()
	r.mesh = Grove.tube(ring, 0.08, 0.08, 8, 640, 7)
	r.material_override = Grove.root_mat()
	crown.add_child(r)
	r.scale = Vector3.ONE * 0.3
	r.create_tween().tween_property(r, "scale", Vector3.ONE, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _drop_crown() -> void:
	if not is_instance_valid(crown):
		return
	var c := crown
	var at := c.global_transform
	c.get_parent().remove_child(c)
	g.world_root.add_child(c)
	c.global_transform = at
	var to := at.origin + dir * 2.4 + dir.cross(Vector3.UP) * -1.3
	to.y = FLOOR + 0.35
	var rot := c.rotation
	var me := self
	var tw := c.create_tween()
	tw.tween_interval(0.35)
	tw.tween_method(func(x: float):
		c.global_position = at.origin.lerp(to, x) + Vector3.UP * (1.1 * sin(x * PI))
		c.rotation = rot + Vector3(2.4 * x, 0.6 * x, 1.7 * x), 0.0, 1.0, 0.85).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		me.g.combat.sfx("hit_wood", to, 4.0, 0.6)
		me.g.combat.fx.burst("wood", to, Vector3.UP, 1.8)
		me.g.combat.fx.burst("dust", to, Vector3.UP, 1.6))
	tw.tween_method(func(x: float):
		c.global_position.y = FLOOR + 0.35 + 0.3 * sin(x * PI), 0.0, 1.0, 0.35)

func _grow_feed() -> void:
	feed = Node3D.new()
	g.world_root.add_child(feed)
	var o := Vector3(_pos().x, FLOOR, _pos().z)
	feed.global_position = o
	var h := heart_point() - o
	for i in 3:
		# Out of the ground in front of him, over, and into the heart: bent by `bend`, its ends where they must be.
		var foot := dir * (1.9 + 0.35 * i) + dir.cross(Vector3.UP) * (0.75 * (i - 1))
		var to := h - foot
		var flat := Vector2(to.x, to.z)
		var bend := 1.5 - 0.25 * i
		var ln := to.length() * (bend * 0.5) / sin(bend * 0.5)
		var m := MeshInstance3D.new()
		m.mesh = Grove.sprout([[0.0, 0.0, atan2(to.z, to.x), ln, 0.24 - 0.03 * i, atan2(flat.length(), to.y) - bend * 0.5, bend, 0.0]], 22, 9, 5)
		m.material_override = Grove.live_mat("sick")
		m.position = foot + Vector3.DOWN * 0.15
		m.set_instance_shader_parameter("seed", 0.3 * i)
		feed.add_child(m)
		Grove._born(m, 0.0)
		Grove._grow_to(m, 1.0, 0.55 + 0.15 * i)
	var l := OmniLight3D.new()
	l.light_color = Grove.SICK
	l.light_energy = 2.0
	l.omni_range = 5.0
	l.position = h * 0.5 + dir * 0.8
	feed.add_child(l)

# --- It wakes, and it walks --------------------------------------------------------------------------------
## Knees, stone falling off it, then the whole height of it. Kael keeps his feet; only its rising is watched, and only
## the first time. A press of the blade hurries it.
func _awaken(to: Vector3, delta: float) -> void:
	var quick := _met
	if step == 0:
		step = 1
		body_root.rotation.y = PI
		g.enemy.rotation.y = PI
		grove.set_stage("rising")
		g.combat.sfx("root_creak", _pos(), 6.0, 0.6)
		g.combat.sfx("stone_shift", _pos(), 6.0, 0.6)
		if not quick:
			var o: Vector3 = body_root.global_position
			g.combat.giant.g = g
			g.combat.giant.shot(5.2, func(x: float): return o + Vector3(lerpf(4.2, 2.6, x), lerpf(0.7, 1.0, x), lerpf(9.5, 7.6, x)),
				func(x: float): return o + Vector3.UP * lerpf(1.4, 4.3, smoothstep(0.25, 0.8, x)), {"fov": 58.0, "in": 0.9, "out": 1.0})
	if not quick and t > 0.6 and t < 4.0 and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		g.combat.giant.stop()
		t = maxf(t, 2.1)
	if randf() < delta * 9.0 and t < 2.6:
		var p := _pos() + Vector3(randf_range(-1.6, 1.6), randf_range(0.2, 2.4), randf_range(-1.2, 1.2))
		g.combat.fx.burst("stone", p, Vector3.DOWN, 1.2)
		g.combat.fx.burst("dust", p, Vector3.UP, 1.4)
		g.cam_shake = maxf(g.cam_shake, 0.16)
	var up := 0.3 if quick else 1.5
	if step == 1 and t > up:
		step = 2
		ap.speed_scale = 0.62      # the Stagger clip from its knee to its feet
		g.combat.sfx("stone_shift", _pos(), 6.0, 0.8)
	if step >= 2:
		body_root.rotation.y = lerp_angle(body_root.rotation.y, atan2(-to.x, -to.z), 1.0 - exp(-delta * 1.4))
		g.enemy.rotation.y = body_root.rotation.y
	if step == 2 and t > up + (0.9 if quick else 1.6):
		step = 3
		_play("Phase", 0.35, true)
		g.combat.sfx("monarch_roar", _pos(), 7.0, 0.85)
	if step == 3 and t > up + (1.3 if quick else 2.5):
		step = 4
		veiled = false
		_met = true
		grove.set_stage("duel")
		g.hud.title("THE ROOTBOUND MONARCH", 3.6)
		g._show_message("THE LAST KING OF THE OLD GROVE")
	if step == 4 and t > up + (2.4 if quick else 4.0):
		step = 0
		state = "chase"
		t = 0.0
		cooldown = 0.9
	dir = -g.enemy.global_basis.z

## It fights in the clearing, never back among the roots of the trunk where neither of them could be seen.
func _hold_ground() -> void:
	var p := _pos()
	var r := Vector2(p.x - CENTER.x, p.z - CENTER.z).limit_length(14.0)
	g.enemy.global_position = Vector3(CENTER.x + r.x, p.y, maxf(CENTER.z + r.y, -45.0))

func _footfall(delta: float, d: float) -> void:
	foot_t -= delta
	if foot_t > 0.0:
		return
	foot_t = 1.0
	var side := dir.cross(Vector3.UP) * (0.8 if int(t) % 2 == 0 else -0.8)
	var p := Vector3(_pos().x, FLOOR + 0.05, _pos().z) + side
	g.combat.sfx("giant_step", p, 2.0, randf_range(0.85, 1.0))
	g.combat.fx.burst("dust", p, Vector3.UP, 1.3)
	if d < 13.0:
		g.cam_shake = maxf(g.cam_shake, 0.14)

## A clip done by the other side of the body: every bone does what its opposite did, seen in a mirror.
func _mirror(from: String, to_name: String) -> void:
	ap = CharacterModel.player_of(model)
	if ap == null or not ap.has_animation(from) or ap.has_animation(to_name):
		return
	var found := model.find_children("*", "Skeleton3D", true, false)
	if found.is_empty() or (found[0] as Skeleton3D).find_bone("forearm_l") < 0:
		return
	var sk := found[0] as Skeleton3D
	var src := ap.get_animation(from)
	var base := ""
	for i in src.get_track_count():
		var ps := String(src.track_get_path(i))
		if src.track_get_type(i) == Animation.TYPE_ROTATION_3D and ":" in ps:
			base = ps.get_slice(":", 0)
	var an := Animation.new()
	an.length = src.length
	an.loop_mode = src.loop_mode
	var nb := sk.get_bone_count()
	var other := PackedInt32Array()
	var tr := PackedInt32Array()
	var root_b := sk.find_bone("hips")
	for b in nb:
		var bn := sk.get_bone_name(b)
		var o := bn
		if bn.ends_with("_l"): o = bn.trim_suffix("_l") + "_r"
		elif bn.ends_with("_r"): o = bn.trim_suffix("_r") + "_l"
		other.append(sk.find_bone(o))
		var i := an.add_track(Animation.TYPE_ROTATION_3D)
		an.track_set_path(i, NodePath(base + ":" + bn))
		tr.append(i)
	var pt := an.add_track(Animation.TYPE_POSITION_3D)
	an.track_set_path(pt, NodePath(base + ":hips"))
	var flip := Basis(Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1))
	ap.play(from, 0.0)
	var n := int(src.length * 24.0)
	for k in n + 1:
		var u := src.length * k / n
		ap.seek(u, true)
		var world: Array[Basis] = []
		for b in nb:
			var o := other[b]
			var turn := sk.get_bone_global_pose(o).basis.orthonormalized() * sk.get_bone_global_rest(o).basis.orthonormalized().inverse()
			world.append(((flip * turn * flip) * sk.get_bone_global_rest(b).basis.orthonormalized()).orthonormalized())
			var par := sk.get_bone_parent(b)
			var up := world[par] if par >= 0 else Basis.IDENTITY
			an.rotation_track_insert_key(tr[b], u, (up.inverse() * world[b]).orthonormalized().get_rotation_quaternion())
		var hp := sk.get_bone_global_pose(root_b).origin
		hp.x = -hp.x
		var pb := sk.get_bone_parent(root_b)
		var pf := Transform3D(world[pb], sk.get_bone_global_pose(pb).origin) if pb >= 0 else Transform3D.IDENTITY
		an.position_track_insert_key(pt, u, pf.affine_inverse() * hp)
	ap.stop()
	ap.get_animation_library(ap.get_animation_library_list()[0]).add_animation(to_name, an)

## Both arms: what the right one does in RootSlam, done by the left as well, mirrored across its body.
func _make_crownfall() -> void:
	ap = CharacterModel.player_of(model)
	if ap == null or not ap.has_animation("RootSlam") or ap.has_animation("Crownfall"):
		return
	var found := model.find_children("*", "Skeleton3D", true, false)
	if found.is_empty():
		return
	var sk := found[0] as Skeleton3D
	var src := ap.get_animation("RootSlam")
	var an := src.duplicate(true) as Animation
	for i in range(an.get_track_count() - 1, -1, -1):
		if an.track_get_type(i) == Animation.TYPE_METHOD:
			an.remove_track(i)
	var chain_b := ["shoulder", "upperarm", "forearm", "hand"]
	var tracks := {}
	var any := ""
	for i in an.get_track_count():
		var ps := String(an.track_get_path(i))
		if an.track_get_type(i) == Animation.TYPE_ROTATION_3D and ":" in ps:
			any = ps.get_slice(":", 0)
			for b in chain_b:
				if ps.get_slice(":", 1) == b + "_l":
					tracks[b] = i
	for b in chain_b:
		if sk.find_bone(b + "_l") < 0 or sk.find_bone(b + "_r") < 0:
			return
		if not tracks.has(b):
			var i := an.add_track(Animation.TYPE_ROTATION_3D)
			an.track_set_path(i, NodePath(any + ":" + b + "_l"))
			tracks[b] = i
		for k in range(an.track_get_key_count(tracks[b]) - 1, -1, -1):
			an.track_remove_key(tracks[b], k)
	var flip := Basis(Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1))
	ap.play("RootSlam", 0.0)
	var n := int(src.length * 24.0)
	for k in n + 1:
		var u := src.length * k / n
		ap.seek(u, true)
		var up := sk.get_bone_global_pose(sk.get_bone_parent(sk.find_bone("shoulder_l"))).basis.orthonormalized()
		for b in chain_b:
			var r := sk.find_bone(b + "_r")
			var l := sk.find_bone(b + "_l")
			var turn := sk.get_bone_global_pose(r).basis.orthonormalized() * sk.get_bone_global_rest(r).basis.orthonormalized().inverse()
			var world := (flip * turn * flip) * sk.get_bone_global_rest(l).basis.orthonormalized()
			an.rotation_track_insert_key(tracks[b], u, (up.inverse() * world).orthonormalized().get_rotation_quaternion())
			up = world
	ap.stop()
	var lib := ap.get_animation_library(ap.get_animation_library_list()[0])
	lib.add_animation("Crownfall", an)

func _start_fall() -> void:
	_cancel_attack()
	phase = 3
	state = "falling"
	t = 0.0
	free_hazards_only()
	grove.set_stage("broken")
	open_len = 1.5
	first_attack = "sweep"
	recent.clear()
	node_glow.light_energy = 0.0
	_set_radius(1.6)
	var land := CENTER + Vector3(0.0, ENEMY_HALF, -3.5)
	g.enemy.global_position = land
	body_root.global_position = land - Vector3(0, ENEMY_HALF, 0)
	body_root.rotation = Vector3.ZERO
	_quake(body_root.global_position, 13.0)
	_play("Stagger", 0.2)
	g.cam_shake = 1.0
	g.play_rumble()
	_free_walls()
	wall_t = 5.0
	_shot(2.2, land + Vector3(3.6, 0.0, 9.0), land + Vector3(1.6, 0.6, 7.0), land + Vector3.UP * 1.8, 62.0)
	_say("fall", "THE LAST NODE SPLITS. IT FALLS, AND ITS STONE BREAKS OPEN ROUND ITS HEART.")

# --------------------------------------------------------------------------------- hazards -------
func _erupt_wave() -> void:
	# A ring of eruptions across the floor; the root network stays safe.
	var a0 := randf() * TAU
	for i in range(8):
		var a := a0 + TAU * float(i) / 8.0
		_add_hazard(CENTER + Vector3(cos(a) * 9.0, 0.0, sin(a) * 9.0), "erupt", 1.2)
	for i in range(4):
		var a := a0 + TAU * float(i) / 4.0 + 0.4
		_add_hazard(CENTER + Vector3(cos(a) * 16.0, 0.0, sin(a) * 16.0), "erupt", 1.4)

func _root_trap() -> void:
	var p: Vector3 = g.player.global_position
	for i in range(6):
		var a := TAU * float(i) / 6.0
		_add_hazard(Vector3(p.x, FLOOR, p.z) + Vector3(cos(a) * 3.4, 0.0, sin(a) * 3.4), "trap", 1.4)
	_say("trap", "ROOTS RING YOU. STEP OUT BEFORE THEY CLOSE.")

## wait: the hazard holds (its telegraph filling with the attack clip) until the attack's impact
## event releases it; then it bursts `delay` seconds later.
func _add_hazard(pos: Vector3, kind_name: String, delay: float, wait: bool = false) -> void:
	var wide: float = {"pod": 2.2, "fall": 3.2, "snare": 2.8}.get(kind_name, 2.6)
	var tele: Node3D = _mark(wide)
	tele.global_position = pos + Vector3(0, 0.03, 0)
	var h := {"pos": pos, "t": delay, "max": delay, "kind": kind_name, "tele": tele, "fx": null, "life": 0.0, "wait": wait}
	if kind_name == "fall":
		h["spear"] = grove.spear(pos, slim())
	hazards.append(h)

func _update_hazards(delta: float) -> void:
	for i in range(hazards.size() - 1, -1, -1):
		var h: Dictionary = hazards[i]
		if h["fx"] == null:
			if h.get("wait", false):
				if is_instance_valid(h["tele"]):
					_warn(h["tele"], true, _tell_progress() * 0.85)
				continue
			h["t"] = float(h["t"]) - delta
			if is_instance_valid(h["tele"]):
				var ramp := 1.0 - float(h["t"]) / float(h["max"])
				_warn(h["tele"], true, 0.85 + 0.15 * ramp if h.get("rel", false) else ramp)
			if h.has("spear"):
				var fall := clampf(1.0 - float(h["t"]) / 0.42, 0.0, 1.0)
				Grove._born(h["spear"], 0.12 * clampf(1.0 - (float(h["t"]) - 0.42) / 0.6, 0.0, 1.0) + 0.88 * fall * fall, 0.12)
			elif float(h["t"]) < 0.28:      # the tips are through before the blow comes
				if not h.has("root"):
					_sprout_at(h)
				Grove._born(h["root"], Grove.surge(-float(h["t"])).x, 0.2)
			if float(h["t"]) <= 0.0:
				_trigger(h)
		else:
			h["life"] = float(h["life"]) + delta
			var fx: Node3D = h["fx"]
			if is_instance_valid(fx):
				if h.has("root") and is_instance_valid(h["root"]):
					var lf := float(h["life"])
					var s: Vector2 = Grove.surge(lf) if lf >= 0.0 else Vector2(1.0, 0.12 + 0.5 * absf(sin(lf * 9.0)) * (0.5 if g.combat.clash.on else 0.0))
					Grove._born(h["root"], s.x, s.y)
			if float(h["life"]) > 1.2:
				_clear_hazard(h)
				hazards.remove_at(i)

func _sprout_at(h: Dictionary) -> void:
	var what := String(h["kind"])
	var m := MeshInstance3D.new()
	m.mesh = Grove.snare_mesh() if what == "snare" else Grove.burst_mesh(randi() % 4)
	m.material_override = Grove.live_mat("sick" if what in ["snare", "trap", "pod"] else "root")
	g.world_root.add_child(m)
	m.global_position = (h["pos"] as Vector3) + Vector3.DOWN * 0.12
	m.rotation.y = randf() * TAU
	if what == "pod":
		m.scale = Vector3.ONE * 0.7
	m.set_instance_shader_parameter("seed", randf())
	Grove._born(m, 0.0)
	h["root"] = m

func _trigger(h: Dictionary) -> void:
	if is_instance_valid(h["tele"]):
		(h["tele"] as Node3D).queue_free()
	h["tele"] = null
	var pos: Vector3 = h["pos"]
	var what := String(h["kind"])
	var fx := Node3D.new()
	g.world_root.add_child(fx)
	fx.global_position = pos
	var p: Vector3 = g.player.global_position
	var flat := Vector2(p.x - pos.x, p.z - pos.z).length()
	var caught := flat < (1.7 if what == "fall" else 1.2 if what == "pod" else 1.5) and absf(p.y - 0.9 - pos.y) < 1.6
	if what == "fall":
		grove.spear_down(h["spear"], pos, slim())
		h.erase("spear")
	else:
		if not h.has("root"):
			_sprout_at(h)
		(h["root"] as Node3D).reparent(fx)
		g.combat.fx.burst("stone", pos + Vector3.UP * 0.2, Vector3.UP, 1.8)
		g.combat.fx.burst("dust", pos, Vector3.UP, 2.0)
		if randf() < 0.4 or caught:
			_crack(pos, 1.7, Color(1.0, 0.5, 0.2))
		g.combat.sfx("root_burst", pos, -3.0, randf_range(0.85, 1.2))
	h["fx"] = fx
	h["life"] = 0.0
	g.cam_shake = maxf(g.cam_shake, 0.22)
	if not caught or state in ["hold", "sever"] or defeated:
		return
	var out := Vector3(p.x - pos.x, 0.0, p.z - pos.z)
	if what == "snare" and not g.combat.clash.on and g.player_iframes <= 0.0 and g.dodge_time <= 0.0 and snare_cd <= 0.0:
		snare_cd = 6.0
		var s := Snare.new()
		s.boss = self
		s.at = Vector3(p.x, maxf(p.y, FLOOR + 0.95), p.z)
		s.fx = fx
		h["life"] = -3.6
		g.combat.clash.seize(s, func() -> Vector3: return s.at, "[LMB]  TEAR LOOSE", "lock")
		return
	var dmg: float = {"trap": 14.0, "pod": 14.0, "fall": 20.0, "snare": 10.0}.get(what, 18.0)
	var res: String = g.boss_blow(dmg * hit_scale, out, {"unblockable": true, "heavy": false, "ranged": true})
	last_root = what + ("/hunt" if not hunts.is_empty() else "")
	if res == "hit":      # they have what they were after
		hunts.clear()
	if res == "hit" and not g.player_dead and what != "pod" and p.y < FLOOR + 2.0:      # thrown up by them
		g.combat.clash.hurl(out if flat > 0.2 else dir, 4.0, 7.0)

## Roots round his legs. He tears loose, or they close on him; either way it is short, and the king is walking.
class Snare extends RefCounted:
	var state := "hold"
	var boss
	var at := Vector3.ZERO
	var fx: Node3D
	func _pos() -> Vector3: return at + Vector3.DOWN
	func let_go(won: bool) -> void:
		state = "done"
		if is_instance_valid(fx):
			boss.g.combat.fx.burst("wood", at, Vector3.UP, 2.0)
		for h in boss.hazards:
			if h.get("fx") == fx:
				h["life"] = 0.6
		if won:
			boss.g.player_iframes = maxf(boss.g.player_iframes, 0.5)
		else:
			boss.g.player_iframes = 0.0
			boss.g.boss_blow(14.0 * boss.hit_scale, boss.dir, {"unblockable": true, "ranged": true})

func _clear_hazard(h: Dictionary) -> void:
	if is_instance_valid(h.get("spear")):
		(h["spear"] as Node3D).queue_free()
	if is_instance_valid(h.get("root")):
		(h["root"] as Node3D).queue_free()
	if is_instance_valid(h.get("tele")):
		(h["tele"] as Node3D).queue_free()
	if is_instance_valid(h.get("fx")):
		(h["fx"] as Node3D).queue_free()

# --- How it is drawn. monarch_fight.gd says these its own way. ----------------------------------------------
func _mark(w: float, l := 0.0) -> Node3D: return g.fx3d.make_telegraph(w, l if l > 0.0 else w)
func _warn(n: Node3D, on: bool, ramp: float) -> void: g.fx3d.set_telegraph(n, on, ramp)
func _disc(p: Vector3, r: float, secs: float) -> void: g.combat.fx.danger_disc(p, r, secs)
func _ring(p: Vector3, r: float, col: Color, secs := 0.35) -> void: g.combat.fx.ring(p, r, col, secs)
func _flare(p: Vector3, deg: float, k: float, col: Color) -> void: g.combat.fx.slash_flare(p, deg, k, col)
func _flash(p: Vector3, col: Color, e: float, r: float) -> void: g.combat.fx.flash(p, col, e, r)
func _crack(p: Vector3, r: float, col: Color) -> void: g.combat.fx.crack(p, r, col)
func slim() -> bool: return false
