extends RefCounted
## The Rootbound Monarch (BOSS_BIBLE, user decision "canon plus the brief's phases").
## An old civic warden fused with the forest: stone armour, roots, a broken bronze Crown, a sap core.
##  Phase 1 (100-60%): ground fight. Sweep (wide arc, tell 1.1 s) after which it overextends and is
##                     staggered (double damage); root eruptions under Kael (telegraphed squares);
##                     a stone-arm bash up close; the root-arm slam that sends a line of roots
##                     outward; the root grab that rings Kael in closing roots.
##  Phase 2 (60-25%):  it roars, climbs the great trunk and is out of reach. The floor erupts in
##                     waves and seed pods fall; Kael climbs the exposed root network to the growth
##                     node on the trunk and strikes it (the enemy hit-point moves to the node).
##  Phase 3 (25-0%):   it falls, rises roaring, enraged: faster attacks. Brought to its knees it
##                     yields, and the choice opens: offer the sap core back, or sever the bindings.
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
		"Grab": [[0.833, "grab_on"], [1.083, "grab_off"]],
		"Erupt": [[0.917, "erupt"]],
		"Phase": [[0.833, "roar"]],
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
	"sweep": {"clip": "Sweep", "tell": 1.1, "on": "sweep_on", "off": "sweep_off", "box": [-0.5, 7.5, 5.3], "dmg": [26.0, 32.0], "cool": 1.4},
	"bash": {"clip": "Attack", "tell": 0.8, "on": "hit_on", "off": "hit_off", "box": [0.0, 4.6, 1.9], "dmg": [20.0, 24.0], "cool": 1.2},
	"slam": {"clip": "RootSlam", "tell": 1.2, "on": "slam", "off": "hit_off", "box": [1.5, 5.5, 1.6], "dmg": [24.0, 28.0], "cool": 1.8},
	"grab": {"clip": "Grab", "tell": 0.9, "on": "grab_on", "off": "grab_off", "box": [1.0, 7.4, 1.4], "dmg": [12.0, 14.0], "cool": 1.6},
	"erupt": {"clip": "Erupt", "tell": 0.0, "on": "erupt", "off": "", "box": [], "dmg": [0.0, 0.0], "cool": 3.0},
}

## v3 limb hitboxes. The damage area of each arm attack follows the animated limb, from the elbow
## to the talon (or fist) tip, through the hit window; it is a strip `half width` wide round that
## segment. The telegraph is drawn from the same limb sampled across the window (SAMPLES strips), so
## the red area is where the arm actually passes. Models without these bones (v1) keep the boxes.
## [arm side, reach past the hand bone (model metres), half width (world metres)]
const LIMBS := {"sweep": ["r", 1.0, 1.0], "slam": ["r", 1.0, 1.2], "grab": ["r", 1.0, 0.95], "bash": ["l", 0.3, 1.05]}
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
	_install_events()
	_sample_paths()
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
	# The intro: it rises roaring (the v1 model heaves up with its eruption clip).
	_play("Phase" if has_clip("Phase") else "Erupt", 0.2, true)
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
		var aim := atan2(tip.x, tip.y) if an != "sweep" else 0.0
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
	for h in hazards:
		_clear_hazard(h)
	hazards.clear()
	for k in teles:
		if is_instance_valid(teles[k]):
			(teles[k] as Node3D).queue_free()
	teles.clear()
	if is_instance_valid(node_glow):
		node_glow.queue_free()
	if not defeated and is_instance_valid(body_root):
		body_root.queue_free()

func _set_radius(r: float) -> void:
	if shape != null:
		shape.radius = r
		shape.height = maxf(2.3, r * 2.0 + 0.1)

## Difficulty scales with Kael (as the Sentinel's does): health with his damage multiplier and
## its blows with his health, so the final boss of Vareth is a fight at any level.
const BASE_HEALTH := 1700.0
var hit_scale := 1.0

var _scaled := false

## Applied on the first update (the game sets the encounter's base health after setup()).
func _apply_scaling() -> void:
	_scaled = true
	var mult: float = maxf(1.0, float(g.damage_mult))
	g.enemy_max_health = BASE_HEALTH * mult
	g.enemy_health = g.enemy_max_health
	hit_scale = maxf(1.0, float(g.player_max_health) / 100.0) * 0.95

func begin() -> void:
	state = "intro"
	t = 0.0
	_play("Phase" if has_clip("Phase") else "Erupt", 0.2, true)
	_say("intro", "THE MONARCH STIRS. THE ROOTS OF THE BASIN STIR WITH IT.")

func _say(key: String, text: String) -> void:
	if said.has(key):
		return
	said[key] = true
	g._show_message(text)

func _hp() -> float:
	return g.enemy_health / maxf(g.enemy_max_health, 1.0)

## Damage multiplier for a hit on the current target (0 blocks it).
func damage_scale() -> float:
	if defeated or state in ["intro", "climbing", "falling", "phase_shift"]:
		return 0.0
	if phase == 2:
		return 1.0          # the target is the growth node now
	if state == "stagger":
		return 1.5
	return 1.0

## A hit landed. Out of an attack it flinches; mid-attack it does not (it has the weight to swing
## through a sword), and a stagger or a phase change is not interrupted either.
func on_hurt() -> void:
	if defeated or state != "chase" or hurt_cd > 0.0 or not has_clip("Hurt"):
		return
	hurt_t = 0.38
	hurt_cd = 1.2
	_play("Hurt", 0.08, true)

## Its stance gives way (scripts/combat/duel.gd): down on one knee, the core open, for `secs`.
func break_stance(secs: float) -> bool:
	if defeated or phase == 2 or state in ["intro", "falling", "phase_shift", "climbing"]:
		return false
	_cancel_attack()
	state = "stagger"
	t = (1.7 if phase == 1 else 1.1) - secs
	_play("Stagger", 0.2, true)
	return true

## Called instead of a killing blow: the Monarch yields and the choice opens.
func on_defeated() -> void:
	if defeated:
		return
	_cancel_attack()
	defeated = true
	state = "yield"
	t = 0.0
	free_hazards_only()
	_play("Stagger", 0.3)
	g.show_title_card("THE ROOTBOUND MONARCH YIELDS")
	g.play_rumble()

## After the choice: offered, it stays down and still; severed, it comes apart.
func resolve_pose(offered: bool) -> void:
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

func free_hazards_only() -> void:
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
	_update_hazards(delta)
	if defeated:
		g.enemy.velocity = Vector3.ZERO
		if t > 1.8 and state == "yield":
			state = "done"
			g.monarch_yielded()
		return true
	var hp := _hp()
	if phase == 1 and hp <= 0.6:
		_start_phase_shift()
	elif phase == 2 and hp <= 0.25 and state not in ["falling", "phase_shift", "climbing"]:
		_start_fall()
	match phase:
		1, 3:
			_ground(delta)
		2:
			_tree(delta)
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
			_face(to)
			if t > maxf(2.2, _clip_len("Phase") if has_clip("Phase") else 0.0):
				state = "chase"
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
				var v := to.normalized() * 2.4 * fast
				e.velocity = Vector3(v.x, -0.5, v.z)
				e.move_and_slide()
				_play("Walk", 0.3)
			else:
				e.velocity = Vector3.ZERO
				_play("Idle", 0.35)
			_face(to)
			# It opens each ground phase with the sweep, so it closes in first; if Kael keeps
			# away for a while it attacks at range anyway.
			if cooldown <= 0.0 and (first_attack == "" or _in_reach(first_attack, d) or cooldown < -2.5):
				_begin_attack(_choose_attack(d), to)
		"stagger":
			e.velocity = Vector3.ZERO
			if t > (1.7 if phase == 1 else 1.1):
				state = "chase"
				cooldown = 1.4
				_play("Idle", 0.45)

func _face(d: Vector3) -> void:
	if d.length() > 0.05:
		g.enemy.look_at(g.enemy.global_position + Vector3(d.x, 0.0, d.z), Vector3.UP)

## Kael is at a distance this attack can land at (eruptions and the slam's root line reach far).
func _in_reach(an: String, d: float) -> bool:
	if an == "erupt":
		return true
	var rg := hit_range(an)
	if an == "slam":
		return d >= rg.x + 0.2 and d <= 14.0
	return d >= rg.x + 0.2 and d <= rg.y - 0.25

## How close it walks in before it stands and fights.
func _approach() -> float:
	if paths.has("sweep"):
		return clampf(float(paths["sweep"]["range"].y) - 0.6, 2.6, 4.2)
	return 4.2

func _choose_attack(d: float) -> String:
	if first_attack != "":
		var f := first_attack
		first_attack = ""
		if can_attack(f) and _in_reach(f, d):
			return f
	# Each attack is weighted; one Kael is out of reach of is not chosen.
	var opts: Array = [["sweep", 4.0], ["bash", 3.0], ["slam", 3.0], ["grab", 2.5], ["erupt", 1.0 if d < 7.0 else 3.0]]
	var total := 0.0
	var pool: Array = []
	for o in opts:
		var w: float = float(o[1])
		if not can_attack(String(o[0])) or w <= 0.0 or not _in_reach(String(o[0]), d):
			continue
		if o[0] == last_attack:
			w *= 0.35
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
	sweep_no_opening = phase == 3 or randf() < 0.5   # half its sweeps leave no opening; none in phase 3
	last_attack = name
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
		var v := [Vector3(a2.x, gy, -a2.y), Vector3(b2.x, gy, -b2.y), Vector3(b2.x, gy + 1.0, -b2.y), Vector3(a2.x, gy + 1.0, -a2.y)]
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
		# Bash, slam and grab track Kael through the first half of the wind-up, then commit.
		if atk in ["bash", "slam", "grab"] and _tell_progress() < 0.5:
			var p: Vector3 = g.player.global_position
			var to := Vector3(p.x - e.global_position.x, 0.0, p.z - e.global_position.z)
			if to.length() > 0.3:
				# Turns at most 100 degrees a second: Kael can still get round it. It aims the
				# striking limb at Kael, not its own centre.
				var want := to.normalized().rotated(Vector3.UP, _aim_of(atk))
				var ang := dir.signed_angle_to(want, Vector3.UP)
				dir = dir.rotated(Vector3.UP, clampf(ang, -1.75 * delta, 1.75 * delta)).normalized()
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
	if atk == "sweep" and t > 0.4 and not sweep_no_opening:
		# It overextends after the sweep: the growth node on its chest is exposed.
		_cancel_attack()
		state = "stagger"
		t = 0.0
		_play("Stagger", 0.3)
		_say("overextend", "IT OVEREXTENDS - THE SAP CORE IS EXPOSED.")
		return
	if done:
		# Less breathing room than before; in its last phase it barely pauses.
		cooldown = float(a["cool"]) * (0.7 if phase < 3 else 0.5)
		_cancel_attack()
		state = "chase"
		t = 0.0

func _on_anim_event(event: String) -> void:
	_log_event(event, "anim")
	if defeated:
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
	g.cam_shake = maxf(g.cam_shake, 0.5 if atk in ["sweep", "slam", "erupt"] else 0.3)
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
	var res: String = g.boss_blow(float(dmg[1] if phase == 3 else dmg[0]) * hit_scale, dir, {"heavy": atk != "bash", "unblockable": atk in ["slam", "grab"]})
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
		if atk == "grab":
			_root_trap()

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
	phase = 2
	t = 0.0
	if has_clip("Phase"):
		state = "phase_shift"
		_play("Phase", 0.3, true)
		_say("phase", "THE MONARCH ROARS. THE GREAT TRUNK SHUDDERS.")
	else:
		_start_climb()

func _start_climb() -> void:
	phase = 2
	state = "climbing"
	t = 0.0
	free_hazards_only()
	_say("climb", "THE MONARCH CLAWS ITS WAY UP THE GREAT TRUNK. CLIMB THE ROOTS TO ITS GROWTH NODE.")
	g.show_toast("Its growth node shows on the trunk, where the roots meet it. The root network climbs there.", Color("#fff0b0"), 5.0)
	_play("Climb", 0.4)
	_set_radius(0.5)

func _tree(delta: float) -> void:
	var e: CharacterBody3D = g.enemy
	if state == "phase_shift":
		body_root.global_position = Vector3(e.global_position.x, e.global_position.y - ENEMY_HALF, e.global_position.z)
		e.velocity = Vector3.ZERO
		if t >= _clip_len("Phase") - 0.1:
			_start_climb()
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
	# Waves of eruptions across the floor, seed pods dropped on the root network. The body is
	# clinging out of reach here, so these are timed by the arena, not by an attack clip.
	wave_t -= delta
	pod_t -= delta
	if wave_t <= 0.0:
		wave_t = 3.4
		_erupt_wave()
	if pod_t <= 0.0:
		pod_t = 2.6
		var p: Vector3 = g.player.global_position
		_add_hazard(Vector3(p.x, p.y - 0.9, p.z), "pod", 1.2)

func _start_fall() -> void:
	_cancel_attack()
	phase = 3
	state = "falling"
	t = 0.0
	free_hazards_only()
	node_glow.light_energy = 0.0
	_set_radius(1.6)
	var land := CENTER + Vector3(0.0, ENEMY_HALF, -8.0)
	g.enemy.global_position = land
	body_root.global_position = land - Vector3(0, ENEMY_HALF, 0)
	body_root.rotation = Vector3.ZERO
	_play("Stagger", 0.2)
	g.cam_shake = 1.0
	g.play_rumble()
	_say("fall", "THE NODE SPLITS. THE MONARCH FALLS, AND RISES ANGRY.")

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
	var tele: Node3D = g.fx3d.make_telegraph(2.6 if kind_name != "pod" else 2.2, 2.6 if kind_name != "pod" else 2.2)
	tele.global_position = pos + Vector3(0, 0.03, 0)
	hazards.append({"pos": pos, "t": delay, "max": delay, "kind": kind_name, "tele": tele, "fx": null, "life": 0.0, "wait": wait})

func _update_hazards(delta: float) -> void:
	for i in range(hazards.size() - 1, -1, -1):
		var h: Dictionary = hazards[i]
		if h["fx"] == null:
			if h.get("wait", false):
				if is_instance_valid(h["tele"]):
					g.fx3d.set_telegraph(h["tele"], true, _tell_progress() * 0.85)
				continue
			h["t"] = float(h["t"]) - delta
			if is_instance_valid(h["tele"]):
				var ramp := 1.0 - float(h["t"]) / float(h["max"])
				g.fx3d.set_telegraph(h["tele"], true, 0.85 + 0.15 * ramp if h.get("rel", false) else ramp)
			if float(h["t"]) <= 0.0:
				_trigger(h)
		else:
			h["life"] = float(h["life"]) + delta
			var fx: Node3D = h["fx"]
			if is_instance_valid(fx):
				fx.position.y = float(h["pos"].y) + minf(1.0, float(h["life"]) * 8.0) * 1.2 - maxf(0.0, float(h["life"]) - 0.6) * 4.0
			if float(h["life"]) > 0.9:
				_clear_hazard(h)
				hazards.remove_at(i)

func _trigger(h: Dictionary) -> void:
	if is_instance_valid(h["tele"]):
		(h["tele"] as Node3D).queue_free()
	h["tele"] = null
	var pos: Vector3 = h["pos"]
	var fx := Node3D.new()
	g.world_root.add_child(fx)
	fx.global_position = pos
	if String(h["kind"]) == "pod":
		var s := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.5
		sm.height = 1.0
		s.mesh = sm
		var pm := StandardMaterial3D.new()
		pm.albedo_color = Color("#b8a070")
		pm.emission_enabled = true
		pm.emission = Color("#e8d090")
		s.material_override = pm
		fx.add_child(s)
	else:
		for k in range(5):
			var c := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.0
			cm.bottom_radius = 0.28
			cm.height = 2.2
			c.mesh = cm
			c.material_override = bark_mat
			c.position = Vector3(cos(k * 1.3) * 0.6, 0.0, sin(k * 1.3) * 0.6)
			c.rotation = Vector3(cos(k * 1.3) * 0.3, 0.0, sin(k * 1.3) * 0.3)
			fx.add_child(c)
	h["fx"] = fx
	h["life"] = 0.0
	var p: Vector3 = g.player.global_position
	var flat := Vector2(p.x - pos.x, p.z - pos.z).length()
	if flat < 1.5 and absf(p.y - 0.9 - pos.y) < 1.6:
		var dmg := 14.0 if String(h["kind"]) == "trap" else (16.0 if String(h["kind"]) == "pod" else 18.0)
		g.boss_blow(dmg * hit_scale, Vector3(p.x - pos.x, 0.0, p.z - pos.z), {"unblockable": true, "heavy": false, "ranged": true})
	g.cam_shake = maxf(g.cam_shake, 0.25)

func _clear_hazard(h: Dictionary) -> void:
	if is_instance_valid(h.get("tele")):
		(h["tele"] as Node3D).queue_free()
	if is_instance_valid(h.get("fx")):
		(h["fx"] as Node3D).queue_free()
