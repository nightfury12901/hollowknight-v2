extends "res://scripts/combat/astral_warden.gd"
## The Warden low on six limbs, and what it does there. astral_warden.gd is the fight it is built on and is left whole;
## `--old-warden` plays that one. What is new here:
##   the way in     its claws take the rim behind the cradle, its head comes low out of the dark to his face, its forelimbs fall
##   the first part it keeps its haunches up on the gallery: the head and either claw come at him over the edge
##   crush, hook    a forefoot brought down on where he stands (red); the hand of a wing driven in from the side (gold)
##   the wound      down, its neck lies open and lit: that is the place. Then it tears itself up off the floor
##   the breath     a second of drawing in and glowing, then a sweep that leaves the floor burning. Columns stop it, for a while
##   the bite       caught, he stands in its mouth and holds it open with the sword (clash.gd), and puts the point in the palate
##   the ride       hauled down for the first time, he goes up its own chain and along its back while it bucks
##   the ring       spent, it is pinned by a ring of the Crown that he pulls down on its neck; only then can it be ended

const PAW_H := 0.46
var cover = null               # crown_pillars.gd
var hand := "r"                # which claw is raised
var aim_p := Vector3.ZERO      # where it is going to fall
var paw0 := Vector3.ZERO
var bite_at := Vector3.ZERO
var wound: ShaderMaterial
var wound_side := 1.0
var wound_k := 0.0
var wound_hot := 0.0
var wound_hits := 0
var rip_t := 0.0
var hit_floor := false
var burns: Array = []          # {"n", "m", "p", "t"}
var burn_cd := 0.0
var burn_gap := 0.0
var blocked = null             # the column the breath is on
var breaths := 0
var draw: CPUParticles3D       # what is drawn in before it
var ring: Node3D               # the ring that ends it
var ring_up: Node3D            # what it hangs by
var pull = null                # and what hangs from it (dragon_chain.gd)
var pinned := false
var ring_v := 0.0
var verdict := 0
var verdict_t := 99.0
var deeds := {"crush": 0, "hook": 0, "wound": 0, "ripped": 0, "burned": 0, "cover": 0, "saved": 0.0, "braced": 0, "rode": 0, "pinned": 0}

static func crawling() -> bool: return not OS.get_cmdline_user_args().has("--old-warden")

# --- What it is made with ---------------------------------------------------------------------------
func _install_events() -> void:
	if ap != null and crawling() and Feel.on(g) and has_clip("Idle"):
		for q in [["Crush", 1.75], ["Hook", 1.6]]:      # the body of these is set limb by limb below; the clip under them only breathes
			if not ap.has_animation(q[0]):
				var an := ap.get_animation("Idle").duplicate(true) as Animation
				an.length = q[1]
				an.loop_mode = Animation.LOOP_NONE
				ap.get_animation_library(ap.get_animation_library_list()[0]).add_animation(q[0], an)
	super._install_events()

func events() -> Dictionary:
	var e := super.events()
	if ap != null and ap.has_animation("Crush"):
		e["Crush"] = [[1.0, "crush_on"], [1.12, "crush_off"]]
		e["Hook"] = [[0.9, "hook_on"], [1.05, "hook_off"]]
	return e

func attacks() -> Array:
	var l := super.attacks()
	if gait == null:
		return l
	l.append({"id": "crush", "clip": "Crush", "min": 2.4, "max": 10.5, "weight": [5.0, 2.2, 2.2][phase - 1], "cool": 0.6, "turn": 1.6,
		"strikes": [{"on": "crush_on", "off": "crush_off", "zone": [-1.0, 9.6, 6.0], "dmg": 38.0, "heavy": true, "red": true, "laid": true}]})
	l.append({"id": "hook", "clip": "Hook", "min": 2.4, "max": 10.5, "weight": [4.5, 2.0, 2.2][phase - 1], "cool": 0.6, "turn": 1.0,
		"strikes": [{"on": "hook_on", "off": "hook_off", "zone": [-1.5, 10.0, 8.0], "dmg": 28.0, "heavy": true}]})
	return l

func _feel_in() -> void:
	super._feel_in()
	if gait == null:
		return
	strikers["Crush"] = [{"part": "paw_r", "near": 3.0, "far": 6.6}]
	strikers["Hook"] = [{"part": "wing_r", "near": 3.0, "far": 7.2}]
	leap_h = 4.3
	if is_instance_valid(arena) and arena.pillars != null:
		cover = arena.pillars
		for c in cover.cols:
			c["n"].g = g
		cover.restore()
	wound = ShaderMaterial.new()
	wound.shader = preload("res://assets/shaders/fx_wound.gdshader")
	draw = _spray(70, 0.55, 0.16, Vector3.UP, 0.1, 180.0, 0.3)
	draw.local_coords = false
	draw.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	draw.emission_sphere_radius = 4.2
	draw.radial_accel_min = -34.0
	draw.radial_accel_max = -26.0
	draw.top_level = true
	g.world_root.add_child(draw)

## Its hide seen close: a scale a hand across (tools/dragon/hide_scales.py)
var scaled := false
func _scale_hide() -> void:
	scaled = true
	var path := "res://assets/characters/cast/sky_dragon_v3_warden_scales.jpg"
	if not ResourceLoader.exists(path) or OS.get_cmdline_user_args().has("--soft-hide"):
		return
	for s in skins:
		var m := s as StandardMaterial3D
		if m != null and m.normal_enabled and m.resource_name.contains("hide"):
			m.normal_texture = load(path)

func _far(p: Vector3) -> float: return Vector2(p.x - C.x, p.z - C.z).length()
func _flat(v: Vector3) -> Vector3: return Vector3(v.x, 0.0, v.z)
func _sg(sd: String) -> float: return 1.0 if sd == "r" else -1.0

## Heavy things are heard in layers: what gives, what falls, and the floor under it.
func _thud(p: Vector3, k := 1.0) -> void:
	var c = g.combat
	c.sfx("dragon_land", p, 4.0 * k, 0.9)
	c.sfx("slam", p, 3.0 * k, 0.5)
	c.sfx("hit_stone", p, 2.0 * k, 0.55)
	get_tree_timer(0.10, func(): c.sfx("body_fall", p, 1.0 * k, 0.6))
	get_tree_timer(0.32, func(): c.sfx("plate_fall", p, -6.0 * k, 0.55))

func _kx(name: String, secs: float, key_: String, fade: String, other: Array) -> Array:
	var m = g.get("kael_model")
	return [key_, fade, name, secs, 1.0] if m != null and m.has_move(name) else other

# --- Choosing ---------------------------------------------------------------------------------------
func _string() -> void:
	if gait == null:
		super._string()
		return
	chain.clear()
	if randf() > [0.55, 0.7, 0.88][phase - 1] or last in ["breath", "gust", "storm"]:
		return
	chain = ([["hook"], ["crush"], ["bite"], ["hook", "bite"], ["crush", "hook"], ["claw"]] if phase == 1
		else [["crush", "bite"], ["claw", "wing"], ["hook", "claw"], ["bite", "hook", "crush"], ["claw", "bite", "tail"], ["bite", "slam"]] if phase == 2
		else [["claw", "bite", "crush"], ["hook", "hook", "bite"], ["wing", "claw", "wing"], ["crush", "crush"], ["bite", "hook", "slam"], ["claw", "pounce"]]).pick_random().duplicate()
	for id in ["hook", "crush"]:
		if int(deeds[id]) == 0 and bouts >= 2:
			chain = [id]

func _begin(at_: Dictionary) -> void:
	super._begin(at_)
	if gait == null:
		return
	var id := String(at_["id"])
	var rt := face.cross(Vector3.UP)
	match id:
		"crush":
			hand = "r" if _to_kael().dot(rt) > 0.0 else "l"
			strikers["Crush"][0]["part"] = "paw_" + hand
			paw0 = rig.at["paw_" + hand]
			aim_p = _floor(g.player.global_position)
			deeds["crush"] += 1
			g.combat.sfx("warden_effort", head_point(), 2.0, 0.8)
		"hook":
			hand = "l" if hand == "r" else "r"      # never the same side twice
			strikers["Hook"][0]["part"] = "wing_" + hand
			paw0 = rig.at["wing_" + hand + "w"]
			aim_p = _floor(g.player.global_position)
			deeds["hook"] += 1
			g.combat.sfx("wing_beat", rig.at["wing_" + hand], 0.0, 1.25)
		"breath":
			breaths += 1
			if shards.is_empty() and held_shard == null and breaths % 2 == 1:      # its grip on the floor breaks a splinter of star-glass loose, within his reach
				var k: Vector3 = g.player.global_position
				var p := _in_ring(k + _to_kael().normalized().cross(Vector3.UP) * (2.6 if randf() < 0.5 else -2.6), 27.0)
				_leave_shard(p)
				g.combat.fx.burst("stone", _floor(p), Vector3.UP, 1.4)
				g.combat.sfx("parry", p, -5.0, 1.7)

func _rate(p: float) -> float:
	if gait != null:
		var id := String(a.get("id", ""))
		if id == "breath":      # a full second in which it can be seen coming, and stopped
			return (1.4 if p < 0.2 else 0.84 if p < 1.12 else 0.86 if p < 2.85 else 1.3) / speed_mul
		if id == "pounce":
			return 1.4 if p < 0.3 else 0.40 if p < 0.5 else 0.80 if p < 1.18 else 0.55 if p < 1.4 else 1.3
	return super._rate(p)

func view_bias() -> float:
	if gait != null and state == "attack":
		var id := String(a.get("id", ""))
		if id == "pounce":
			return 2.4
		if id in ["crush", "hook"]:
			return -0.4
	return super.view_bias()

# --- The first part: over the edge -------------------------------------------------------------------
func _prowl(delta: float) -> void:
	if phase > 1:
		super._prowl(delta)
		return
	cooldown -= delta
	var k: Vector3 = g.player.global_position
	var rel := _to_kael()
	var d := rel.length()
	var fe := _feet()
	_turn(3.6, delta)
	if g.player_dead:
		_go(Vector3.ZERO, delta)
		return
	if climb_cd <= 0.0 and forced == "" and cooldown > -0.4 and _may_climb(d):
		_to_rim()
		return
	if _strike_now(delta, d, face.dot(rel.normalized())):
		return
	round_t -= delta
	if round_t <= 0.0:
		round_t = randf_range(0.8, 1.7)
		round_ = -round_
	var kf := _flat(k - C)
	var ef := _flat(fe - C)
	var dir := kf.normalized() if kf.length() > 4.0 else ef.normalized()
	var way := wrapf(atan2(dir.x, dir.z) - atan2(ef.x, ef.z), -PI, PI)
	var along := Vector3(cos(atan2(ef.x, ef.z)), 0.0, -sin(atan2(ef.x, ef.z)))      # round the rim, not across the floor
	var r := clampf(kf.length() + HOLD, 20.8, 25.6)
	var want := along * (clampf(way * ef.length() * 1.6, -9.0, 9.0) + round_ * 2.6) + ef.normalized() * clampf((r - ef.length()) * 1.6, -5.0, 6.5)
	_go(want, delta)

func _go(want: Vector3, delta: float) -> void:
	if cover != null:      # it would rather go round a column than through it
		for c in cover.cols:
			if c["n"].whole:
				var off: Vector3 = _flat(_feet() - c["p"])
				if off.length() < 5.0 and off.length() > 0.1:
					want += off.normalized() * (5.0 - off.length()) * 2.2
	super._go(want, delta)

## It shows him both hands before it does anything else.
func _choose() -> Dictionary:
	if gait != null and bouts >= 1:
		for id in ["crush", "hook"]:
			if int(deeds[id]) == 0 and last != id:
				for x in attacks():
					if x["id"] == id and _to_kael().length() < float(x["max"]):
						return x
	if gait != null:
		var d := _to_kael().length()
		var owes := "breath" if breaths == 0 and bouts >= 4 and d > 7.0 else "bite" if phase > 1 and int(alive_log["near"].get(phase, 0)) < 3 and last != "bite" else ""      # what this fight is made of, it does
		if owes != "":
			for x in attacks():
				if x["id"] == owes and d >= float(x["min"]) and d <= float(x["max"]) and float(cds.get(owes, 0.0)) <= 0.0:
					return x
	return super._choose()

# --- Limbs ------------------------------------------------------------------------------------------
func _stance(id: String, want: Dictionary, legs: Dictionary, arms: Dictionary) -> float:
	want.merge(legs)
	want.merge(arms)
	match id:
		"arrive":
			return 1.0
		"crush":
			want.erase("paw_" + hand)
			return 0.9
		"hook":
			want.erase("wing_" + hand)
			return 0.9
	return 0.0

func _crouch(delta: float, id: String) -> void:
	super._crouch(delta, id)
	if gait == null or low < 0.02 or state != "attack" and state != "arrive":
		return
	if id == "bite" and ap.current_animation == "Bite":      # the neck draws back into an S, and is let go
		var p := ap.current_animation_position
		var k: Vector3 = g.player.global_position
		var way := _to_kael().normalized()
		if _coming() >= 0:
			var coil := smoothstep(0.05, 0.42, p)
			rig.head_to = _feet() + way * lerpf(4.0, 2.5, coil) + way.cross(Vector3.UP) * 0.5 * round_ + Vector3.UP * lerpf(2.7, 3.7, coil)
			rig.head_w = 0.92
			rig.snout = (k + Vector3.UP * 0.2 - rig.head_to).normalized()
			rig.snout_w = 0.9
			rig.gape = 0.5 * coil
			rig.head_soft = 9.0
			rig.dip += -way * 0.7 * coil * low
			bite_at = k
		elif open < 0:      # it lies out where it struck for a moment, and is drawn in along the floor
			var out := clampf((p - 0.95) / 0.45, 0.0, 1.0)
			var to := _flat(bite_at - _feet())
			rig.head_to = _feet() + to.normalized() * lerpf(minf(to.length() - 1.4, 5.8), 3.8, smoothstep(0.45, 1.0, out)) + Vector3.UP * lerpf(1.25, 2.6, smoothstep(0.35, 1.0, out))
			rig.head_w = 0.9
			rig.snout = (to.normalized() + Vector3.DOWN * 0.18).normalized()
			rig.snout_w = 0.9
			rig.head_soft = 8.0
			rig.dip += way * 0.5 * (1.0 - out) * low

func _stand(delta: float, id: String) -> void:
	super._stand(delta, id)
	if gait == null:
		return
	_tick_wound(delta)
	_tick_ring(delta)
	if state == "arrive":
		_arrive_pose()
	if state == "paired" or entering:
		return
	var k: Vector3 = g.player.global_position
	var rt := face.cross(Vector3.UP)
	match id:
		"crush", "hook":
			_raise(id, k, rt)
		"breath":
			var full := smoothstep(0.1, 1.05, ap.current_animation_position) if ap.current_animation == "Breath" else 0.0
			if flame_on:
				rig.head_to = _feet() + (face * 0.6 + beam * 0.4).normalized() * 5.3 + Vector3.UP * (2.75 + 0.06 * sin(life * 37.0))
				rig.snout = (beam + Vector3.DOWN * 0.20).normalized()
				rig.gape = 0.62
				rig.dip += face * 0.55
			else:      # drawn back over its own shoulders, chest filling, throat lit
				var done := smoothstep(2.85, 3.2, ap.current_animation_position)
				rig.head_to = _feet() + face * lerpf(4.6, 3.1, full * (1.0 - done)) + Vector3.UP * lerpf(2.9, 4.2, full * (1.0 - done))
				rig.snout = (_to_kael().normalized() + Vector3.DOWN * 0.10).normalized()
				rig.gape = 0.38 * full * (1.0 - done)
				rig.dip += (Vector3.UP * 0.5 - face * 0.7) * full * (1.0 - done)
				rig.tip.x -= 0.07 * full * (1.0 - done)
			rig.head_w = 0.9
			rig.snout_w = 0.9
			rig.head_soft = 8.0
		"pounce":
			var p := ap.current_animation_position
			if p > 0.5 and p < 1.16:      # off the floor: wings thrown open, head down at where it is going
				rig.fold = 0.05
				rig.head_to = _feet() + face * 5.4 + Vector3.UP * (model.position.y + HALF + 2.6)
				rig.head_w = 0.7
				rig.snout = (k - (rig.at["skull"] as Vector3)).normalized()
				rig.snout_w = 0.7
				rig.gape = 0.4
	if state == "stagger" and not hit_floor and t > 0.3:
		hit_floor = true
		var at_ := _floor(rig.at["teeth"])
		_thud(at_, 0.8)
		g.combat.fx.burst("stone", at_, Vector3.UP, 1.6)
		for i in 4:
			g.combat.fx.burst("dust", at_ + rt * (i - 1.5), rt * (i - 1.5) + Vector3.UP * 0.3, 2.0)
		g.cam_shake = maxf(g.cam_shake, 0.45)
	elif state != "stagger":
		hit_floor = false
	if rip_t > 0.0:      # up off the floor, all at once
		rip_t -= delta
		var u := 1.0 - rip_t / 0.95
		var up_ := smoothstep(0.12, 0.5, u) * (1.0 - smoothstep(0.75, 1.0, u))
		rig.head_to = _feet() + face * lerpf(5.6, 3.4, up_) + rt * 1.6 * sin(u * 15.0) * (1.0 - u) + Vector3.UP * lerpf(1.2, 6.0, up_)
		rig.head_w = 1.0
		rig.snout = (face + Vector3.UP * 0.9 * up_ + rt * 0.5 * sin(u * 15.0) * (1.0 - u)).normalized()
		rig.snout_w = 0.9
		rig.gape = 0.6 * up_
		rig.head_soft = 13.0
		rig.dip = Vector3.UP * 0.7 * up_ - face * 0.5 * up_
		rig.fold = 0.1
		if u > 0.4 and _once("rip%d" % int(deeds["ripped"])):
			g.combat.sfx("warden_roar", head_point(), 5.0, 1.12)
			g.combat.sfx("wing_beat", _pos(), 4.0, 0.9)
			g.cam_shake = maxf(g.cam_shake, 0.5)
			if _to_kael().length() < 11.0:
				g.push_vel += _to_kael().normalized() * 8.5
				g.combat.kick_cape(_to_kael().normalized() * 15.0)
			for i in 6:
				g.combat.fx.burst("dust", _floor(_feet() + face * 3.0 + rt * (i - 2.5) * 1.3), face + Vector3.UP * 0.3, 2.0)

## A forefoot, or the hand of a wing: up over him, held where he can read it, and down.
func _raise(id: String, k: Vector3, rt: Vector3) -> void:
	var clip := String(a["clip"])
	if ap.current_animation != clip:
		return
	var p := ap.current_animation_position
	var on_ := _event_time(clip, id + "_on")
	var u := p / on_
	var sg := _sg(hand)
	var limb := ("paw_" if id == "crush" else "wing_") + hand
	var h := PAW_H if id == "crush" else 0.35
	if _coming() >= 0:
		if u < (0.66 if id == "crush" else 0.80):
			var to := _flat(k + _flat(g.player.velocity) * 0.18 - _feet())
			aim_p = _floor(_feet() + to.limit_length(8.2 if id == "crush" else 9.0))
		elif id == "crush" and _once("laid%d" % bouts):
			lay(aim_p, 4.4, 4.4, true, lead())
		var lift_ := smoothstep(0.0, 0.5, u)
		var fall := pow(clampf((u - 0.80) / 0.20, 0.0, 1.0), 1.7)
		var high := _feet() + (face * 3.6 + rt * sg * 2.2 + Vector3.UP * 6.3 if id == "crush" else face * 2.2 + rt * sg * 7.0 + Vector3.UP * 7.2)
		high += Vector3(sin(life * 23.0), sin(life * 29.0), 0.0) * 0.05
		var at_ := paw0.lerp(high, lift_) + Vector3.UP * sin(lift_ * PI) * 0.8
		rig.plant[limb] = [at_.lerp(aim_p + Vector3.UP * h, fall), 1.0]
		var way := _flat(aim_p - _feet()).normalized()
		rig.dip += (-way * 0.8 - rt * sg * 0.6 + Vector3.UP * 0.55) * lift_ * (1.0 - fall) + (way * 1.5 + rt * sg * 0.4 + Vector3.DOWN * 0.2) * fall
		rig.tip += Vector2(-0.10, -0.14 * sg) * lift_ * (1.0 - fall) + Vector2(0.12, 0.12 * sg) * fall
		rig.soft = 9.0 if fall <= 0.0 else 20.0
	elif p < _clip_len(clip) - 0.22:      # its whole weight is still on it
		rig.plant[limb] = [aim_p + Vector3.UP * h, 1.0]
		var way := _flat(aim_p - _feet()).normalized()
		var off := smoothstep(on_ + 0.2, _clip_len(clip) - 0.2, p)
		rig.dip += (way * 1.5 + rt * sg * 0.4 + Vector3.DOWN * 0.45) * (1.0 - off)
		rig.tip += Vector2(0.12, 0.12 * sg) * (1.0 - off)
		rig.soft = 12.0

func on_event(ev: String) -> void:
	super.on_event(ev)
	if gait == null:
		return
	match ev:
		"crush_on":
			_boom(aim_p, 2.5)
			_thud(aim_p)
			g.combat.weigh("heavy")
		"hook_on":
			g.combat.sfx("swing_heavy", aim_p, 3.0, 0.7)
		"hook_off":
			_thud(aim_p, 0.6)
			g.combat.fx.burst("stone", aim_p, Vector3.UP, 1.8)
			g.combat.fx.burst("dust", aim_p, Vector3.UP, 1.9)
			g.combat.fx.crack(aim_p, 1.5, Color(0.1, 0.13, 0.2))
			g.cam_shake = maxf(g.cam_shake, 0.4)
		"slam_on":
			_thud(_feet() + face * 3.4)
			if cover != null:
				_fell(cover.struck(_feet() + face * 3.4, 3.0, face, 1.3))

func _reaches(i: int, last_chance: bool) -> bool:
	var id := String(a["id"])
	if id == "crush":      # under it, or not
		var d := _flat(g.player.global_position - aim_p).length()
		blow_gap["crush0"] = minf(float(blow_gap.get("crush0", 9.0)), maxf(0.0, d - 1.9))
		return d < 1.9
	if id == "hook":
		var w: Vector3 = rig.at["wing_" + hand + "w"]
		var was_: Vector3 = was_seg[0][0] if was_seg.size() == 1 else w
		was_seg = [[w, w]]
		var k: Vector3 = g.player.global_position
		var gap := float(DragonBody.seg(was_, w + Vector3.UP * 0.01, k + Vector3.DOWN * 0.7, k + Vector3.UP * 0.7)[2]) - 0.9 - Feel.KAEL_THICK
		blow_gap["hook0"] = minf(float(blow_gap.get("hook0", 9.0)), maxf(0.0, gap))
		return gap < 0.35 or last_chance and gap < 0.9
	return super._reaches(i, last_chance)

func _segment(part: String) -> Array:
	if part.begins_with("wing") and state == "attack" and String(a.get("id", "")) == "hook":
		return [rig.at[part + "1"], rig.at[part + "w"]]
	return super._segment(part)

# --- The wound --------------------------------------------------------------------------------------
func break_stance(secs: float) -> bool:
	var ok := super.break_stance(secs)
	if ok and gait != null:
		_bare()
	return ok
func _open(secs: float) -> void:
	super._open(secs)
	if gait != null:
		_bare()
func _bare() -> void:
	wound_side = 1.0 if _to_kael().dot(face.cross(Vector3.UP)) >= 0.0 else -1.0
	wound_hits = 0

func wound_at() -> Array:      # [where on its skin, which way it runs, which way it faces]
	var n: Array = rig.on_neck(2.85)
	var o: Vector3 = ((n[2] as Vector3) * 0.72 + (n[3] as Vector3) * wound_side * 0.70).normalized()
	return [(n[0] as Vector3) + o * 0.70, n[1], o]

func _tick_wound(delta: float) -> void:
	var live := state == "stagger" and t > 0.15
	wound_k = lerpf(wound_k, 1.0 if live else 0.32 if wound_hits > 0 or wound_k > 0.4 else 0.0 if wound_k < 0.05 else 0.32, 1.0 - exp(-delta * 5.0))
	wound_hot = lerpf(wound_hot, 1.0 if live else 0.12, 1.0 - exp(-delta * (6.0 if live else 1.6)))
	var on_ := wound_k > 0.02
	for s in skins:
		var want: Material = wound if on_ else null
		if (s as StandardMaterial3D).next_pass != want:
			(s as StandardMaterial3D).next_pass = want
	if not on_:
		return
	var w := wound_at()
	wound.set_shader_parameter("p", w[0])
	wound.set_shader_parameter("along", w[1])
	wound.set_shader_parameter("out_", w[2])
	wound.set_shader_parameter("open", wound_k)
	wound.set_shader_parameter("heat", wound_hot)
	if live and randf() < delta * 9.0:      # it leaks
		g.combat.fx.burst("ichor_light", w[0], (w[2] as Vector3) + Vector3.UP * 0.3, 0.7)

func damage_scale() -> float:
	if gait != null and state == "stagger" and fb != null:      # the same over the whole of an opening for one who mixes his blows; more for one who finds the place
		return 1.6 if fb.last in ["head", "neck"] else 1.2
	return super.damage_scale()

func struck_at(n: Dictionary, strength: String, side: float) -> void:
	super.struck_at(n, strength, side)
	if gait == null or state != "stagger":
		return
	var w := wound_at()
	if fb.last in ["head", "neck"] and (n["at"] as Vector3).distance_to(w[0]) < 2.1:
		wound_hits += 1
		deeds["wound"] += 1
		var k := 1.0 if strength == "heavy" else 0.6
		_bleed_at(w[0], (w[2] as Vector3) + Vector3.UP * 0.4, 2.8 * k)
		g.combat.sfx("flesh_tear", w[0], 2.0 * k, 1.1)
		rig.jolt("nod", 6.0 * k)
		rig.jolt("yaw", -side * 6.0 * k)
		wound_hot = 1.9
		if strength == "heavy" or wound_hits % 3 == 0:
			g.combat.sfx("warden_pain", head_point(), 4.0, 1.05)
			for i in 2:
				storm.bolt(w[0], _floor(w[0]) + Vector3(randf_range(-2.5, 2.5), 0.1, randf_range(-2.5, 2.5)), 0.12, 0.16, false, 1, 0.12)

func _rip() -> void:
	deeds["ripped"] += 1
	rip_t = 0.95
	state = "recover"
	t = -0.75
	g.combat.duel.broken_t = 0.0
	_play("Hurt", true, 0.8, 0.12)
	var p := _floor(rig.at["teeth"])
	_bleed_at(wound_at()[0], Vector3.UP, 2.0)
	g.combat.sfx("flesh_tear", p, 4.0, 0.8)
	g.combat.sfx("warden_pain", head_point(), 5.0, 0.9)
	g.combat.fx.burst("stone", p, Vector3.UP, 2.4)
	g.combat.fx.burst("dust", p, Vector3.UP, 2.6)
	g.combat.clash.upheave(p, 2.6, 7, Color("#7d8696"), 15.0, 0.6)
	g.cam_shake = maxf(g.cam_shake, 0.45)

# --- The breath, the floor, the columns ----------------------------------------------------------------
func _beam_end(m: Vector3, aim: Vector3) -> Vector3:
	blocked = cover.stops(m, aim, 0.35) if cover != null else null
	if blocked == null:
		return aim
	var d := _flat(aim - m).normalized()
	return (blocked["p"] as Vector3) - d * 3.4 + Vector3.UP * 1.3

func _covered(m: Vector3) -> bool:
	if cover == null:
		return false
	return cover.stops(m, g.player.global_position) != null

func _tick_flame(delta: float) -> void:
	super._tick_flame(delta)
	if gait == null:
		return
	var id := String(a.get("id", "")) if state == "attack" else ""
	var filling := id == "breath" and not flame_on and t < 1.4 and ap.current_animation == "Breath" and ap.current_animation_position < 1.12
	if is_instance_valid(draw):
		draw.emitting = filling
		draw.global_position = rig.mouth
	if filling:
		g.combat.kick_cape(-_to_kael().normalized() * 5.0)      # the air goes toward it
		g.cam_shake = maxf(g.cam_shake, 0.05 + 0.10 * smoothstep(0.3, 1.1, t))
		if _once("fill%d" % bouts):
			g.combat.sfx("kindle", rig.mouth, 4.0, 0.55)
			g.combat.sfx("warden_effort", rig.mouth, 3.0, 0.62)
	if flame_on and is_instance_valid(flame):
		var end_ := 15.0
		if blocked != null:
			end_ = maxf(2.0, _flat((blocked["p"] as Vector3) - rig.mouth).length() - 0.6)
			g.combat.fx.burst("metal", (blocked["p"] as Vector3) - beam * 1.0 + Vector3.UP * randf_range(0.8, 2.6), -beam + Vector3.UP * 0.5, 0.8)
			if _covered(rig.mouth):
				deeds["saved"] += delta
			if cover.heat(blocked, delta, beam):
				_fell([blocked])
		(flame.get_child(0) as CPUParticles3D).lifetime = clampf(end_ / 30.0, 0.08, 0.5)
		(flame.get_child(1) as CPUParticles3D).lifetime = clampf(end_ / 24.0, 0.1, 0.8)
		burn_gap -= delta
		if blocked == null and burn_gap <= 0.0:
			burn_gap = 0.055
			_burn(_floor(rig.mouth) + beam * randf_range(6.0, 15.0) + beam.cross(Vector3.UP) * randf_range(-0.8, 0.8))
	_tick_burns(delta)

func _burn(p: Vector3) -> void:
	if _far(p) > 28.8:
		return
	for b in burns:
		if _flat((b["p"] as Vector3) - p).length() < 1.35:
			b["t"] = minf(float(b["t"]), 0.6)
			return
	if burns.size() >= 18:
		burns[0]["n"].queue_free()
		burns.pop_front()
	var n := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2.ONE * randf_range(2.9, 3.6)
	n.mesh = q
	var m := ShaderMaterial.new()
	m.shader = preload("res://assets/shaders/fx_burning_floor.gdshader")
	m.set_shader_parameter("seed", randf() * 40.0)
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.world_root.add_child(n)
	n.global_position = Vector3(p.x, C.y + 0.05 + 0.004 * burns.size(), p.z)
	n.rotation.y = randf() * TAU
	var f := _spray(9, 0.62, 0.62, Vector3.UP, 2.1, 12.0, 0.25)
	f.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	f.emission_box_extents = Vector3(0.8, 0.02, 0.8)
	f.preprocess = 0.2
	n.add_child(f)
	f.emitting = true
	burns.append({"n": n, "m": m, "p": _floor(p), "t": 0.0, "f": f})
	deeds["burned"] += 1

const BURN := 4.6
func _tick_burns(delta: float) -> void:
	burn_cd -= delta
	var k: Vector3 = g.player.global_position
	for i in range(burns.size() - 1, -1, -1):
		var b: Dictionary = burns[i]
		b["t"] = float(b["t"]) + delta
		var u := float(b["t"])
		b["m"].set_shader_parameter("heat", smoothstep(0.0, 0.15, u) * (1.0 - smoothstep(BURN - 1.6, BURN, u)))
		if u > BURN - 1.3:
			b["f"].emitting = false
		if u > BURN:
			b["n"].queue_free()
			burns.remove_at(i)
			continue
		if burn_cd <= 0.0 and u > 0.35 and u < BURN - 1.0 and not g.player_dead and state not in ["paired", "hold"] and k.y - 0.9 - C.y < 0.45 and _flat(k - b["p"]).length() < 1.1:
			burn_cd = 0.9
			var res: String = g.boss_blow(6.0 * hit_scale, _flat(k - b["p"]), {"ranged": true, "unblockable": true})
			event_log.append(["burning floor:" + res, "strike", state, t])

func _fell(cols: Array) -> void:
	for c in cols:
		if c["n"].whole:
			continue
		deeds["cover"] += 1
		var p: Vector3 = c["p"]
		get_tree_timer(0.7, func(): _leave_shard(p + Vector3(randf_range(-1.6, 1.6), 0.0, randf_range(-1.6, 1.6))))      # there was star-glass at the heart of it

func _break_cover() -> void:
	if cover == null or cover.standing() == 0:
		return
	var fe := _feet()
	var way := _flat(vel if vel.length() > 1.0 else face).normalized()
	match state:
		"attack":
			if open >= 0:
				match String(a["id"]):
					"crush": _fell(cover.struck(aim_p, 1.3, way, 1.2))
					"claw": _fell(cover.struck(rig.at["paw_r" if open == 0 else "paw_l"], 0.7, way))
					"hook": _fell(cover.struck(rig.at["wing_" + hand + "w"], 0.7, way))
					"bite": _fell(cover.struck(rig.at["teeth"], 0.7, way))
					"wing": _fell(cover.struck(rig.at["wing_rw"], 1.4, way, 1.2))
					"tail":
						for q in ["tail3", "tail4", "tail5"]:
							_fell(cover.struck(rig.at[q], 0.5, face.cross(Vector3.UP), 1.1))
			if String(a["id"]) != "pounce":
				_fell(cover.struck(fe, 1.9, way))
		"chase", "climb", "recover":
			_fell(cover.struck(fe, 1.9, way, 0.9))
		"air", "land", "stagger":
			if fe.y < C.y + 3.0:
				_fell(cover.struck(fe, 3.0, way, 1.5))
				if state == "stagger":      # its head comes down through whatever stands there
					_fell(cover.struck(fe + face * 6.2, 3.4, face, 1.2))
		"paired":
			if fe.y < C.y + 3.0:      # the two of them need the floor
				_fell(cover.struck(fe, 3.4, -way, 1.0))
				_fell(cover.struck(rig.at["skull"], 2.0, way, 0.9))

func update(delta: float) -> void:
	if gait != null and not scaled:
		_scale_hide()
	super.update(delta)
	if gait != null and not dead:
		_break_cover()
		if state in ["chase", "attack", "recover", "stagger", "flinch", "roar"]:      # it does not stand on what it has knocked over
			var over_ := _feet().y - C.y
			if _far(_feet()) > 26.5:      # nor on the very rim
				g.enemy.global_position -= _flat(_feet() - C).normalized() * minf(_far(_feet()) - 26.5, 5.0 * delta)
			if over_ > 0.25 and _far(_feet()) < 28.0:
				g.enemy.global_position.y -= minf(over_ - 0.25, 9.0 * delta)
				if _far(_feet()) > 23.0:      # off the steps of the gallery
					g.enemy.global_position -= _flat(_feet() - C).normalized() * 6.0 * delta

func tick_state(delta: float) -> bool:
	if gait != null:
		if state == "arrive":
			_arriving(delta)
			return true
		if state == "stagger" and t < 1.3 and not g.combat.paired.on:      # it reels in from the edge before it goes down: there is room round its head
			var h := _feet() + face * 7.5
			var most := 17.0 if ending else 22.0
			if _far(h) > most:
				var in_ := -_flat(h - C).normalized() * minf(_far(h) - most, 11.0 * delta)
				g.enemy.global_position += in_
				if is_instance_valid(pull):
					pull.lead += in_
		if state == "stagger" and not ending and t > stagger_len and g.combat.duel.exec_t < 0.0:
			_move(Vector3.ZERO, delta)
			_rip()
			return true
	var was := ending
	var out := super.tick_state(delta)
	if was and not ending:      # nobody came. It shrugs the ring off and goes on
		_ring_away()
	return out

func free_fx() -> void:
	super.free_fx()
	if gait == null:
		return
	for b in burns:
		if is_instance_valid(b["n"]):
			b["n"].queue_free()
	burns.clear()
	for s in skins:
		if not dead:
			(s as StandardMaterial3D).next_pass = null
	if is_instance_valid(draw):
		draw.queue_free()
	if is_instance_valid(pull):
		pull.queue_free()
	if is_instance_valid(ring_up):
		ring_up.queue_free()
	if is_instance_valid(ring) and not dead:
		ring.queue_free()
	if cover != null and is_instance_valid(cover) and not dead:
		cover.restore()

# --- The way in -------------------------------------------------------------------------------------
var lip := 23.0                # how far the edge is, the way he is looking
const STANDS := 8.7            # how far off him it stops
func _come(k: Vector3, to: Vector3, over: Vector3) -> void:
	if gait == null:
		super._come(k, to, over)
		return
	entering = true
	enter_t = 0.0
	words = []
	if g.get("story") != null and not GameState.has_flag("cine.meet_warden.seen"):      # it speaks once, before anything
		GameState.set_flag("cine.meet_warden.seen")
		words = g.story.chapters[2].MEET.duplicate()
		words_t = 0.0
	roared = false
	from_k = k + Vector3.DOWN * 0.9
	ahead_ = _flat(C + Vector3(27.0, 0.0, 0.0) - k)      # from behind its own cradle
	ahead_ = ahead_.normalized() if ahead_.length() > 9.0 else Vector3.RIGHT
	var o := _flat(k - C)
	var b_ := o.dot(ahead_)
	lip = -b_ + sqrt(maxf(1.0, b_ * b_ - o.length_squared() + 31.0 * 31.0))
	came = _floor(from_k) + ahead_ * minf(STANDS, lip - 4.0)
	state = "arrive"
	t = 0.0
	face = -ahead_
	for q in ["near", "over", "down"]:
		_once(q)
	g.player.rotation.y = atan2(-ahead_.x, -ahead_.z)
	g.camera_yaw = g.player.rotation.y
	g.combat.finisher._quiet()
	g.motion_lock = true
	_set_feet(_arrive_at(0.0))
	var r := ahead_.cross(Vector3.UP)
	g.combat.giant.shot(40.0, func(_x: float) -> Vector3:
			var u := smoothstep(0.0, 3.0, enter_t)
			var v := smoothstep(0.35, 1.3, t) if state == "roar" else 0.0
			var w := smoothstep(0.0, 8.5, words_t) * (1.0 - v) if words_t > 0.0 else 0.0
			return from_k - ahead_ * (lerpf(2.7, 1.9, u) + 1.6 * v - 0.9 * w) + r * (0.95 + 0.4 * v + 0.35 * w) + Vector3.UP * (1.45 - 0.35 * u),
		func(_x: float) -> Vector3:
			var rim_ := _floor(from_k) + ahead_ * lip + Vector3.UP * 2.6
			var on_ := rim_.lerp(rig.at["skull"], smoothstep(1.0, 2.2, enter_t))
			return on_.lerp((_feet() + Vector3.UP * 3.4).lerp(head_point(), 0.6), smoothstep(3.5, 4.3, enter_t)),
		{"fov": 60.0, "in": 0.01, "out": 1.0, "hold": false})
	g.combat.sfx("chain_drag", from_k + ahead_ * 12.0, 1.0, 0.7)

func _arrive_at(x: float) -> Vector3:
	var s := lerpf(lip + 7.5, lip + 3.2, smoothstep(0.2, 1.5, x))
	s = lerpf(s, _flat(came - _floor(from_k)).length(), smoothstep(1.7, 3.3, x))
	var up_ := lerpf(-9.0, 1.7, smoothstep(0.8, 2.0, x)) if s > lip + 2.0 else 1.9 * smoothstep(lip - 3.5, lip - 0.5, s)
	return _floor(from_k) + ahead_ * s + Vector3.UP * up_

var arr_y := -9.0
var words: Array = []
var words_t := 0.0
func _arriving(delta: float) -> void:
	if words_t >= 0.0 and t > 3.4 and (not words.is_empty() or words_t > 0.0):
		t = 3.4      # its eye is level with his
		words_t += delta
		if not words.is_empty() and words_t > float(words[0][0]):
			var w: Array = words.pop_front()
			g.subs.say(w[1], w[2], float(w[3]))
		if words.is_empty() and words_t > 9.2:
			words_t = -1.0
	var p := _arrive_at(t)
	arr_y = lerpf(arr_y, p.y - C.y, 1.0 - exp(-delta * 9.0))
	var was_ := _feet()
	_set_feet(Vector3(p.x, C.y + arr_y, p.z))
	vel = _flat(_feet() - was_) / maxf(delta, 0.004)
	face = -ahead_
	_play("Walk" if vel.length() > 1.0 else "Idle", false, 1.5, 0.3)
	var c = g.combat
	var r := ahead_.cross(Vector3.UP)
	for q in [[0.55, 1.0], [0.95, -1.0]]:      # a hand over the edge, and the other
		if t > float(q[0]) and _once("hand%s" % q[1]):
			var at_: Vector3 = _floor(from_k) + ahead_ * (lip + 0.4) + r * 4.6 * float(q[1]) + Vector3.UP * 2.3
			_thud(at_, 0.6)
			for i in 4:
				c.fx.burst("stone", at_ + r * (i - 1.5), -ahead_ + Vector3.UP * 0.4, 1.8)
				c.fx.burst("dust", at_ + r * (i - 1.5) * 1.4, -ahead_ + Vector3.UP * 0.3, 2.2)
			g.cam_shake = maxf(g.cam_shake, 0.35)
	if t > 1.35 and _once("breathes"):
		c.sfx("warden_effort", head_point(), 3.0, 0.62)
	if t > 3.0 and t < 3.6:      # and its breath is on him
		c.kick_cape(-ahead_ * 6.0)
		if _once("breath_on"):
			c.sfx("warden_effort", head_point(), 5.0, 0.8)
			for i in 5:
				c.fx.burst("dust", _floor(from_k) + ahead_ * (1.0 + i * 0.6) + r * (i - 2) * 0.5, -ahead_, 1.0)
	if t > 4.12 and _once("falls"):
		_solid(true)
		var at_: Vector3 = _floor(from_k) + ahead_ * (_flat(came - _floor(from_k)).length() - 4.6)
		_boom(at_ + r * 2.1, 2.8)
		_boom(at_ - r * 2.1, 2.8)
		_quake(at_, 8.0)
		_thud(at_)
		c.weigh("stagger")
		c.kick_cape(-ahead_ * 20.0 + Vector3.UP * 3.0)
		g.cam_shake = maxf(g.cam_shake, 1.0)
	if t > 4.45:
		_enter_roar()

func _arrive_pose() -> void:
	var s := _flat(_feet() - _floor(from_k)).length()
	var r := ahead_.cross(Vector3.UP)
	var f := _floor(from_k)
	rig.look = 0.0
	rig.fold = 0.3
	rig.reach.clear()
	rig.soft = 9.0
	var up_ := smoothstep(3.62, 3.95, t) * (1.0 - smoothstep(4.0, 4.12, t))
	var dn := smoothstep(4.0, 4.12, t)
	rig.dip = Vector3.DOWN * (1.2 - 1.2 * up_) + ahead_ * 0.7 * up_ - ahead_ * 0.5 * dn
	rig.tip = Vector2(0.06 - 0.16 * up_ + 0.10 * dn, 0.03 * sin(t * 4.0))
	var low_ := smoothstep(2.0, 3.15, t)
	rig.head_to = f + ahead_ * maxf(s - 5.5, 3.15) + r * (0.7 * sin(t * 1.7) * (1.0 - low_) + 0.15) + Vector3.UP * (lerpf(lerpf(-3.0, 5.4, smoothstep(1.0, 1.9, t)), 1.75, low_) + 0.05 * sin(t * 9.0) + 1.5 * up_)
	if words_t > 0.0:      # it breathes, and looks at him first out of one eye and then the other
		rig.head_to += r * 0.55 * sin(words_t * 0.62) + Vector3.UP * 0.14 * sin(words_t * 1.7) - ahead_ * 0.35 * smoothstep(5.4, 6.6, words_t)
		rig.dip += Vector3.UP * 0.10 * sin(words_t * 1.7)
	rig.head_w = 1.0
	rig.head_soft = 9.0 if words_t <= 0.0 else 3.0
	rig.snout = (from_k + Vector3.UP * 1.2 + r * 1.1 * sin(words_t * 0.62) * (1.0 if words_t > 0.0 else 0.0) - (rig.at["skull"] as Vector3)).normalized()
	rig.snout_w = 1.0
	rig.gape = 0.08 + 0.34 * smoothstep(2.9, 3.2, t) * (1.0 - smoothstep(3.5, 3.7, t)) + 0.4 * up_
	if g.get("subs") != null and g.subs.speaking("VAELTHAR"):
		rig.gape = 0.13 + 0.07 * sin(words_t * 7.0) + 0.05 * sin(words_t * 11.3)
	if t > 3.62:
		for sg in [1.0, -1.0]:      # its own right is on the other side of him
			var n := "paw_r" if sg < 0.0 else "paw_l"
			var land_: Vector3 = f + ahead_ * (s - 4.4) + r * sg * 2.1 + Vector3.UP * PAW_H
			var high: Vector3 = f + ahead_ * (s - 3.0) + r * sg * 2.8 + Vector3.UP * 5.6
			rig.plant[n] = [(rig.at[n] as Vector3).lerp(high, 0.4) if t < 3.95 else high.lerp(land_, pow(clampf((t - 3.95) / 0.17, 0.0, 1.0), 1.6)), 1.0]
	elif t < 1.9:
		for sg in [1.0, -1.0]:
			var h0 := 0.55 if sg > 0.0 else 0.95
			var n := "wing_r" if sg < 0.0 else "wing_l"
			var at_: Vector3 = f + ahead_ * (lip + 0.4) + r * sg * 4.6
			rig.plant[n] = [at_ + Vector3.UP * lerpf(8.0, 2.5, smoothstep(h0 - 0.3, h0, t)) + ahead_ * 3.0 * (1.0 - smoothstep(h0 - 0.3, h0, t)), 1.0]

# --- The bite, held -----------------------------------------------------------------------------------
var _lock_x := 0.0
var _mid := Vector3.ZERO
func _seize(by: String) -> void:
	if gait == null or by != "jaws":
		super._seize(by)
		return
	seize_cd = 13.0
	hold_by = "jaws"
	deeds["braced"] += 1
	var K = g.combat.clash
	K.stats["seized"] = int(K.stats.get("seized", 0)) + 1
	K.lock(self)
	K.push = 0.42
	K.label = "[LMB]  HOLD ITS JAWS OPEN"

func settle(won: bool) -> void:
	verdict = 1 if won else -1
	verdict_t = g.combat.paired.t
	g.combat.clash.stats["freed" if won else "crushed"] = int(g.combat.clash.stats.get("freed" if won else "crushed", 0)) + 1
	var more := 1.5 if won else 0.62
	g.combat.paired.d["secs"] = verdict_t + more
	g.combat.giant._s["secs"] = g.combat.giant._st + more + 0.6

## He is in its mouth to the waist, on its lower jaw, with the sword stood upright between tongue and palate. While he can
## hold, it cannot close. If he wins that, the point goes up through the roof of it.
func lock_move() -> Dictionary:
	_enter_pair()
	var c = g.combat
	var kf := _floor(g.player.global_position)
	var fw := _flat(kf - _feet())
	fw = fw.normalized() if fw.length() > 0.5 else face
	var rt := fw.cross(Vector3.UP)
	var o := _feet()
	verdict = 0
	verdict_t = 99.0
	_lock_x = 0.0
	_mid = _floor(_in_ring(kf, 22.0))
	var ft_ := _mid - fw * 8.1      # and its own feet off the steps of the gallery
	if _far(ft_) > 24.5:
		_mid -= _flat(ft_ - C).normalized() * (_far(ft_) - 24.5)
	if cover != null:
		_fell(cover.struck(_mid, 4.2, fw, 1.2))
	var s: float = c.paired.open_side(_mid + Vector3.UP * 1.3, rt, 4.5, 1.0 if (g.camera.global_position - _mid).dot(rt) >= 0.0 else -1.0)
	var K = c.clash
	var stood_ := [_mid]
	var won := func(x: float) -> float: return maxf(0.0, x - verdict_t) if verdict > 0 else 0.0
	var lost := func(x: float) -> float: return maxf(0.0, x - verdict_t) if verdict < 0 else 0.0
	var palate := func() -> Vector3:      # the roof of its mouth, over him
		return (rig.at["skull"] as Vector3).lerp(rig.at["upper_teeth"], 0.74) + Vector3.DOWN * 0.10
	var hilt := func(x: float) -> Vector3:
		var w: float = won.call(x)
		var up: Vector3 = palate.call()
		var at_: Vector3 = g.player.global_position + Vector3.UP * 0.12 - fw * 0.40 + rt * 0.10
		if w > 0.0:      # down, and up through it
			at_ += Vector3.DOWN * 0.30 * _ease(0.12, 0.38, w) + Vector3.UP * 0.75 * _ease(0.42, 0.52, w)
		return at_ + (up - at_) * 0.0
	return {"secs": 30.0, "hud": true, "in": 0.22, "out": 0.6,
		"feet": func(x: float) -> Transform3D:
			var dt := clampf(x - _lock_x, 0.0, 0.05)
			_lock_x = x
			if verdict == 0:      # it drives him back over the floor
				_mid = _floor(_in_ring(_mid - fw * float(K.drive) * 0.7 * dt, 26.5))
			_gnaw(x, fw, rt, o, won.call(x), lost.call(x))
			var at_ := _mid + fw * (0.9 * _ease(0.75, 1.15, won.call(x)))
			var on_ := _ease(0.0, 0.16, x) * (1.0 - _ease(0.55, 0.85, won.call(x))) * (1.0 - _ease(0.0, 0.15, lost.call(x)))
			if verdict == 0:      # decided, his feet stay where they were: its mouth goes, he does not go with it
				stood_[0] = (rig.at["jaw"] as Vector3).lerp(rig.at["teeth"], 0.72)
			var tongue: Vector3 = stood_[0]
			tongue.y = clampf(tongue.y, at_.y, at_.y + 0.55)
			at_ = Vector3(lerpf(at_.x, tongue.x, on_), at_.y + maxf(0.0, tongue.y + 0.04 - at_.y) * on_, lerpf(at_.z, tongue.z, on_))
			return DragonBody.stand(kf.lerp(at_, _ease(0.0, 0.16, x)), -fw, -fw),
		"body": func(x: float) -> Array:
			var w: float = won.call(x)
			if w > 0.12:
				return _kx("KxPlunge" if w < 0.0 else "KxStab", 0.9 + w * 1.2, "pair_stab", "guard", ["pair_lift", "guard", "Sword_Attack", lerpf(4.0, 11.4, _ease(0.2, 0.55, w)) / 30.0, 1.0])
			if verdict < 0 and x > verdict_t + 0.1:
				return ["pair_hurt", "react", "Hit_Knockback", (x - verdict_t) * 0.8, 1.0]
			return _kx("KxBrace", 0.30 + 0.45 * (1.0 - float(K.push)) + 0.03 * sin(x * 31.0), "pair_brace", "guard", ["pair_lock", "guard", "Sword_Idle", 0.3 + 0.02 * sin(x * 31.0), 1.0]),
		"limbs": func(x: float) -> Dictionary:
			var w: float = won.call(x)
			var k := _ease(0.02, 0.16, x) * (1.0 - _ease(0.95, 1.2, w)) * (1.0 - _ease(0.08, 0.2, lost.call(x)))
			if k <= 0.0:
				return {}
			var h: Vector3 = hilt.call(x)
			var up: Vector3 = palate.call()
			var out := {"w": k, "hand_r": h, "blade": (up - h).normalized() if w < 0.1 else (Vector3.UP * 1.0 - fw * 0.25).normalized()}
			if w < 0.12:
				out["hand_l"] = up + rt * -0.34 + fw * 0.12 + Vector3.DOWN * 0.10
			else:
				out["both"] = true
			return out,
		"tilt": func(x: float) -> Quaternion:
			var w: float = won.call(x)
			return Quaternion(Vector3.RIGHT, 0.10 * (0.5 - float(K.push)) * 2.0 + 0.16 * _ease(0.15, 0.38, w) - 0.30 * _ease(0.42, 0.52, w) + 0.14 * _ease(0.8, 1.2, w)),
		"beats": [
			[0.02, func():
				c.sfx("hit_metal_heavy", _mid, 3.0, 0.7)
				c.sfx("warden_effort", head_point(), 6.0, 0.8)
				c.sfx("kael_effort", _mid, 3.0, 0.8)
				g.cam_shake = maxf(g.cam_shake, 0.5)
				_thud(_floor(rig.at["skull"]), 0.7)]],
		"eye": func(x: float) -> Vector3:
			view_p = view_p.lerp(_mid, 1.0 - exp(-get_physics_step() * 8.0)) if view_p.distance_to(_mid) < 4.0 else _mid
			var back_ := _ease(0.45, 1.0, won.call(x)) + _ease(0.0, 0.5, lost.call(x))
			return _floor(view_p) + rt * s * (3.35 + 1.5 * back_) + fw * (1.35 + 1.0 * back_) + Vector3.UP * (1.05 + 0.3 * back_) + Vector3(sin(x * 27.0), sin(x * 31.0), 0) * 0.012,
		"look": func(x: float) -> Vector3:
			return _floor(view_p) + Vector3.UP * (1.25 + 0.7 * _ease(0.7, 1.2, won.call(x))) - fw * (0.62 + 0.8 * _ease(0.7, 1.2, won.call(x))),
		"fov": func(_x: float) -> float: return 54.0,
		"done": func():
			var good := verdict > 0
			var out := fw
			_leave_pair("recover" if good else "chase", 0.55 if good else 0.0)
			if g.enemy_dead:
				return
			g.player_iframes = 0.8 if good else 0.0
			if good:
				_play("Hurt", true, 0.9, 0.15)
			else:
				var res: String = g.boss_blow(26.0 * hit_scale, out, {"heavy": true, "unblockable": true})
				event_log.append(["hold:" + res, "strike", state, t])
				if not g.player_dead:
					c.clash.hurl(out, 13.0, 6.5)
				cooldown = 0.9}

func _gnaw(x: float, fw: Vector3, rt: Vector3, o: Vector3, won: float, lost: float) -> void:
	face = fw
	var K = g.combat.clash
	var push := clampf(float(K.push), 0.0, 1.0) if verdict == 0 else 1.0 if verdict > 0 else 0.0
	var away := _ease(0.55, 0.95, won)
	_set_feet(_floor(o.lerp(_mid - fw * 6.7, _ease(0.0, 0.25, x))) - fw * 1.4 * away)
	var worry := 0.05 + 0.06 * (1.0 - push)
	rig.fold = 0.5
	rig.dip = Vector3.DOWN * 1.15 + fw * 0.4 + rt * 0.12 * sin(x * 8.0) - fw * 0.8 * away
	rig.tip = Vector2(0.08, 0.03 * sin(x * 8.0))
	rig.soft = 11.0
	rig.head_w = 1.0
	rig.snout_w = 1.0
	rig.head_soft = 20.0 if won < 0.45 else 12.0
	rig.head_to = _floor(_mid) - fw * (1.72 + 2.4 * away) + rt * (worry * sin(x * 13.0) + 0.9 * sin(lost * 14.0) * _ease(0.0, 0.1, lost)) + Vector3.UP * (1.02 + worry * 0.4 * sin(x * 17.0) + 3.2 * away + 0.35 * _ease(0.42, 0.5, won) + 1.0 * _ease(0.05, 0.4, lost))
	rig.snout = (fw + Vector3.UP * (0.02 + 0.10 * push + 0.30 * _ease(0.0, 0.25, won) + 0.6 * away) + rt * 0.06 * sin(x * 13.0)).normalized()
	rig.gape = lerpf(0.62, 0.98, push) + 0.30 * _ease(0.0, 0.25, won) * (1.0 - away) + 0.03 * sin(x * 29.0) - 0.9 * _ease(0.0, 0.08, lost) - 0.45 * away
	if verdict == 0 and _once("drool%d" % int(x * 5.0) + str(bouts)):
		g.combat.fx.burst("metal", (rig.at["upper_teeth"] as Vector3), Vector3.DOWN, 0.5)
	if won > 0.44 and _once("palate" + str(bouts)):
		var p: Vector3 = (rig.at["skull"] as Vector3).lerp(rig.at["upper_teeth"], 0.7)
		g.combat.weigh("finisher", Vector3.UP)
		for q in 3:
			_bleed_at(p, Vector3.DOWN + fw * (0.5 + 0.3 * q) + rt * (q - 1) * 0.6, 2.8)
		_bleed_at(p + Vector3.UP * 0.7, Vector3.UP, 2.2)
		g.combat.sfx("flesh_tear", p, 6.0, 0.75)
		g.combat.sfx("warden_pain", head_point(), 7.0, 0.95)
		g.combat.sfx("kael_effort", g.player.global_position, 5.0, 0.8)
		rig.jolt("nod", -12.0)
		g._damage_enemy(60.0, "BROKE FREE")
		g.combat.duel.add(70.0)
	if won > 0.8 and _once("lets" + str(bouts)):
		g.combat.sfx("warden_roar", head_point(), 4.0, 1.2)
	if lost > 0.0 and _once("shut" + str(bouts)):
		g.combat.sfx("hit_metal_heavy", _mid, 5.0, 0.6)
		g.combat.sfx("kael_pain", _mid, 3.0)
		g.combat.sfx("warden_roar", head_point(), 4.0, 1.1)
		g.cam_shake = maxf(g.cam_shake, 0.7)

func weapon_at(hilt: Vector3, tip_: Vector3) -> Vector3:
	if state == "paired" and g.combat.clash.two:
		return tip_
	return super.weapon_at(hilt, tip_)

# --- Up the chain, onto its back ------------------------------------------------------------------------
func haul_move() -> Dictionary:
	var d := super.haul_move()
	if gait == null or log_air.has("ridden") or not is_instance_valid(links):
		return d
	var done0: Callable = d["done"]
	d["done"] = func():
		if g.enemy_dead or doomed or state != "paired" or _hp() < 0.06:
			done0.call()
			return
		log_air.append("ridden")
		log_air.append("crash")
		air_cd = 24.0
		fell = fell or phase == 3
		g.combat.paired.begin(ride_move(), "grabs")
	return d

func _spine(u: float) -> Array:      # along its back, 0 the hips .. 3 the root of the neck: [where the bone is, the way it runs]
	var p := [rig.at["hips"], rig.at["mid"], rig.at["chest"], rig.at["neck0"], rig.at["neck1"]]
	u = clampf(u, 0.0, 3.95)
	var i := int(u)
	return [(p[i] as Vector3).lerp(p[i + 1], u - i), ((p[i + 1] as Vector3) - p[i]).normalized()]

## Struck and let go of, it does not wait to be struck again: it tears loose.
func grab_move() -> Dictionary:
	var d := super.grab_move()
	if gait != null:
		var done0: Callable = d["done"]
		d["done"] = func():
			var was_ := state
			done0.call()
			if was_ == "paired" and not g.enemy_dead and not doomed and _hp() > 0.02:
				_rip()
	return d

func ride_move() -> Dictionary:
	_enter_pair()
	deeds["rode"] += 1
	var c = g.combat
	var kf := _floor(g.player.global_position)
	var o := _feet()
	var fw := face
	var rt := fw.cross(Vector3.UP)
	var s := 1.0      # the chain is on its right hind leg
	var hip: Vector3 = _floor(rig.at["hips"]) + rt * s * 1.5 - fw * 3.0
	var mid_ := _floor(o - fw * 1.5 + rt * s * 9.5)
	var len_ := kf.distance_to(mid_) + mid_.distance_to(hip)
	var A := clampf(len_ / 13.0, 0.8, 1.9)
	var T := {"run": A, "up": A + 0.75, "back": A + 0.75, "high": A + 2.35}
	T["lift"] = T["high"] + 0.3
	T["in"] = T["lift"] + 0.28
	T["off"] = T["in"] + 0.75
	T["land"] = T["off"] + 0.72
	T["end"] = T["land"] + 0.45
	var eye0: Vector3 = g.camera.global_position
	var look0: Vector3 = eye0 - g.camera.global_basis.z * 9.0
	var top := func(u: float) -> Vector3:
		return (_spine(u)[0] as Vector3) + Vector3.UP * 1.22
	var along := func(x: float) -> float: return 2.75 * _ease(T["back"], T["high"], x)
	var let_ := [Vector3.ZERO]
	var goal := _floor(_in_ring(o + fw * 9.0 + rt * s * 6.0, 27.0))
	var way_ := [(mid_ - kf).normalized()]
	var path := func(x: float) -> Vector3:
		var k := clampf(x / A, 0.0, 1.0)
		return DragonBody.round_(kf, mid_, hip, k)
	return {"secs": T["end"], "in": 0.01, "out": 0.8, "T": T,
		"feet": func(x: float) -> Transform3D:
			_buck(x, T, o, fw, rt)
			var fist: Vector3 = g.player.global_position + Vector3.UP * 0.35 + fw * 0.2
			links.held = fist if x < T["in"] else Vector3.INF
			if x < A:
				return DragonBody.stand(path.call(x), (path.call(x + 0.06) as Vector3) - (path.call(x) as Vector3) if x < A - 0.1 else fw, fw)
			if x < T["up"]:      # hand over hand up its flank
				var k: float = (x - A) / (T["up"] - A)
				var to: Vector3 = top.call(0.0)
				return DragonBody.stand(hip.lerp(to + rt * s * 0.9 * (1.0 - smoothstep(0.6, 1.0, k)), smoothstep(0.0, 1.0, k)), fw, fw)
			if x < T["off"]:
				let_[0] = (top.call(along.call(x)) as Vector3) + rt * 0.22 * sin(x * 9.0) * (1.0 - _ease(T["lift"], T["in"], x)) - Vector3.UP * 0.25 * _ease(T["in"] - 0.08, T["in"], x)
				return DragonBody.stand(let_[0], fw, fw)
			var v := clampf((x - T["off"]) / (T["land"] - T["off"]), 0.0, 1.0)
			return DragonBody.stand((let_[0] as Vector3).lerp(goal, v) + Vector3.UP * sin(v * PI) * 2.0, fw.lerp(-fw, smoothstep(0.3, 0.9, v)) + rt * 0.01, fw),
		"body": func(x: float) -> Array:
			if x < A:
				return ["pair_run", "guard", "Sprint_Loop", fposmod(x * 1.2, 0.66), 1.0]
			if x < T["up"]:
				return _kx("KxRope", fposmod((x - A) * 2.2, 2.3), "ladder_rope", "guard", ["ladder", "guard", "Idle_Loop", 0.0, 1.0])
			if x < T["high"]:
				return _kx("KxClimb", fposmod((x - T["up"]) * 1.7, 2.0), "ladder_climb", "guard", ["ladder", "guard", "Idle_Loop", 0.0, 1.0])
			if x < T["off"]:
				return _kx("KxPlunge", lerpf(0.85, 1.45, clampf((x - T["high"]) / (T["in"] - T["high"]), 0.0, 1.0)), "pair_plunge", "guard",
					["pair_lift", "guard", "Sword_Attack", lerpf(4.0, 11.4, clampf((x - T["high"]) / (T["in"] - T["high"]), 0.0, 1.0)) / 30.0, 1.0])
			if x < T["land"]:
				return ["pair_air", "air", "Jump_Loop", fposmod(x, 0.8), 1.0]
			return ["pair_land", "step", "Jump_Land", (5.0 + (x - T["land"]) * 30.0) / 30.0, 1.0],
		"limbs": func(x: float) -> Dictionary:
			if x < A or x > T["off"]:
				return {}
			var k: Vector3 = g.player.global_position + Vector3.DOWN * 0.9
			if x < T["up"]:
				var up_: Vector3 = k + Vector3.UP * 1.55 + fw * 0.42
				var q := sin(x * 14.0) * 0.17
				return {"w": _ease(A, A + 0.12, x), "hand_l": up_ + Vector3.UP * q, "hand_r": up_ - Vector3.UP * (q + 0.12)}
			var u: float = along.call(x)
			var f: Array = _spine(u)
			var way: Vector3 = f[1]
			var skin: Vector3 = (f[0] as Vector3) + Vector3.UP * 1.24
			var out := {"w": _ease(T["up"], T["up"] + 0.15, x) * (1.0 - _ease(T["off"] - 0.08, T["off"], x)),
				"foot_l": skin - rt * 0.34 + way * (0.05 + 0.18 * sin(x * 9.0)), "foot_r": skin + rt * 0.34 + way * (0.05 - 0.18 * sin(x * 9.0))}
			if x < T["high"]:      # on all fours: it is trying to be rid of him
				out["hand_l"] = skin + way * (0.85 - 0.2 * sin(x * 9.0)) - rt * 0.25 + Vector3.UP * 0.1
				out["hand_r"] = skin + way * (0.85 + 0.2 * sin(x * 9.0)) + rt * 0.25 + Vector3.UP * 0.1
			else:
				var gone := clampf((x - T["in"] + 0.08) / 0.08, 0.0, 1.0)
				out["hand_r"] = skin + way * 0.55 + Vector3.UP * (lerpf(1.95, 0.72, gone) if x > T["lift"] else lerpf(1.0, 1.95, _ease(T["high"], T["lift"], x)))
				out["blade"] = (Vector3.DOWN + way * 0.12).normalized()
				out["both"] = true
			return out,
		"tilt": func(x: float) -> Quaternion:
			return Quaternion(Vector3.RIGHT, -0.62 * _ease(T["up"], T["up"] + 0.2, x) * (1.0 - _ease(T["high"], T["lift"], x)) - 0.40 * _ease(T["in"] - 0.1, T["in"], x) * (1.0 - _ease(T["off"], T["off"] + 0.15, x))),
		"beats": [
			[0.05, func(): c.sfx("kael_effort", g.player.global_position, 1.0)],
			[A, func():
				c.sfx("chain_haul", g.player.global_position, 4.0)
				c.sfx("kael_effort", g.player.global_position, 2.0, 0.9)],
			[T["up"], func():
				c.sfx("warden_roar", head_point(), 6.0, 1.05)
				c.sfx("chain_drag", g.player.global_position, 2.0)
				g.cam_shake = maxf(g.cam_shake, 0.4)
				_thud(o, 0.6)],
			[T["up"] + 0.55, func():
				c.sfx("warden_effort", head_point(), 4.0, 1.1)
				_thud(o - fw * 3.0, 0.7)
				c.fx.burst("dust", _floor(o - fw * 3.5), Vector3.UP, 2.6)],
			[T["up"] + 1.1, func():
				_thud(o + fw * 2.0, 0.7)
				c.fx.burst("dust", _floor(o + fw * 2.5), Vector3.UP, 2.6)
				g.cam_shake = maxf(g.cam_shake, 0.4)],
			[T["in"] - 0.14, func():
				c.sfx("kael_effort", g.player.global_position, 5.0, 0.75)
				c.sfx("swing_heavy", g.player.global_position, 2.0)],
			[T["in"], func():
				var p: Vector3 = (_spine(2.95)[0] as Vector3) + Vector3.UP * 0.9
				c.weigh("finisher", Vector3.DOWN)
				for q in 3:
					_bleed_at(p, Vector3.UP + rt * (q - 1) * 0.7, 2.8)
				c.sfx("flesh_tear", p, 6.0, 0.7)
				c.sfx("warden_pain", head_point(), 7.0, 0.85)
				for q in 4:
					storm.bolt(p, _floor(p + Vector3(randf_range(-5, 5), 0, randf_range(-5, 5))) + Vector3.UP * 0.1, 0.14, 0.25, false, 1, 0.1)
				g._damage_enemy(60.0, "RIDDEN")],
			[T["off"], func():
				c.sfx("sword_draw", g.player.global_position, 2.0)
				_bleed_at((_spine(2.95)[0] as Vector3) + Vector3.UP * 0.9, Vector3.UP, 1.8)],
			[T["land"], func():
				c.fx.burst("dust", goal, fw, 1.8)
				c.sfx("iron_step", goal, 2.0, 0.8)
				g.cam_shake = maxf(g.cam_shake, 0.25)]],
		"eye": func(x: float) -> Vector3:
			var k: Vector3 = g.player.global_position
			view_p = view_p.lerp(k, 1.0 - exp(-get_physics_step() * 6.0))
			var want: Vector3 = fw if x > A - 0.15 else (path.call(x + 0.08) as Vector3) - (path.call(x) as Vector3)      # behind him, wherever he is going
			if x > T["off"] + 0.25:
				want = _flat(o + fw * 5.0 - k)
			way_[0] = (way_[0] as Vector3).lerp(want.normalized(), 1.0 - exp(-get_physics_step() * 5.0)).normalized()
			var on_ := _ease(A - 0.3, T["up"], x)
			var e: Vector3 = view_p - (way_[0] as Vector3) * lerpf(4.6, 3.7, on_) + (way_[0] as Vector3).cross(Vector3.UP) * lerpf(0.9, 0.5, on_) + Vector3.UP * (lerpf(0.7, 1.75, on_) + 1.6 * _ease(T["off"], T["off"] + 0.3, x) * (1.0 - _ease(T["land"] - 0.1, T["end"], x)))
			e.y = maxf(e.y, C.y + 1.3)
			return eye0.lerp(e, _ease(0.0, 0.6, x)),
		"look": func(x: float) -> Vector3:
			return look0.lerp(view_p + fw * 1.0 * _ease(A, T["up"], x) + Vector3.UP * 0.2, _ease(0.0, 0.45, x)),
		"fov": func(_x: float) -> float: return 60.0,
		"done": func():
			links.held = Vector3.INF
			_leave_pair("stagger", 0.0)
			if not g.enemy_dead and not doomed:
				_play("Stagger", true, 1.0, 0.25)
				_open(5.0)}

func _buck(x: float, T: Dictionary, o: Vector3, fw: Vector3, rt: Vector3) -> void:
	face = fw
	_set_feet(o)
	var w := _ease(T["up"] - 0.1, T["up"] + 0.15, x) * (1.0 - _ease(T["land"], T["end"], x))
	var u: float = x - float(T["up"])
	if w > 0.0 and ap.current_animation == "Stagger":
		_play("Idle", true, 1.4, 0.3)
	var hurt := _ease(T["in"], T["in"] + 0.08, x) * (1.0 - _ease(T["off"], T["off"] + 0.3, x))
	rig.soft = 11.0
	rig.dip = Vector3.DOWN * lerpf(0.9, 0.35, w) + (Vector3.UP * 0.95 * sin(u * 8.4) + rt * 0.7 * sin(u * 5.1)) * w * (1.0 - 0.6 * hurt)
	rig.tip = Vector2(0.20 * sin(u * 8.4 + 1.2), 0.26 * sin(u * 5.1 + 0.5)) * w
	rig.head_w = 1.0
	rig.snout_w = 0.9
	rig.head_soft = 9.0
	var side_ := sin(u * 4.2)
	rig.head_to = o + fw * lerpf(5.7, 4.6, w) + rt * 3.0 * side_ * w + Vector3.UP * (lerpf(1.45, 3.6, w) + 1.3 * sin(u * 8.4 + 2.0) * w + 1.6 * hurt)
	rig.snout = (fw + rt * 0.9 * side_ * w + Vector3.UP * (0.25 * w + 0.6 * hurt)).normalized()
	rig.gape = 0.08 + 0.34 * w * (0.5 + 0.5 * sin(u * 6.0)) + 0.35 * hurt
	rig.fold = lerpf(0.55, 0.75, w)
	rig.limp = 0.0
	rig.lift = 0.3 * w
	for sg in [1.0, -1.0]:      # it holds on to the floor with both hands while it does it
		rig.plant["wing_r" if sg > 0.0 else "wing_l"] = [_floor(o + fw * 3.4 + rt * sg * 7.6) + Vector3.UP * (0.35 + 0.5 * maxf(0.0, sin(u * 8.4 + sg)) * w), _ease(T["up"] - 0.95, T["up"] - 0.55, x)]

# --- The ring ----------------------------------------------------------------------------------------
const RIN := 2.0               # inside it, metres
const HANGS := 13.5
func on_phase(n: int) -> void:
	super.on_phase(n)
	if gait != null and n == 3 and not is_instance_valid(ring):
		_hang_ring()

func _hang_ring() -> void:
	ring = Node3D.new()
	g.world_root.add_child(ring)
	var brass := StandardMaterial3D.new()      # the metal of its own collar
	brass.albedo_color = Color("#a8703a")
	brass.metallic = 0.86
	brass.roughness = 0.36
	ring.set_meta("in_the_fight", true)
	for e in [[RIN, RIN + 0.46], [RIN - 0.16, RIN - 0.02], [RIN + 0.56, RIN + 0.66]]:
		var tm := TorusMesh.new()
		tm.inner_radius = e[0]
		tm.outer_radius = e[1]
		tm.rings = 64
		tm.ring_segments = 10
		var mi := MeshInstance3D.new()
		mi.mesh = tm
		mi.material_override = brass
		mi.rotation.x = PI * 0.5
		ring.add_child(mi)
	for i in 24:
		var bm := BoxMesh.new()
		bm.size = Vector3(0.09, 0.40 if i % 3 == 0 else 0.22, 0.62)
		var mi := MeshInstance3D.new()
		mi.mesh = bm
		mi.material_override = brass
		var an := TAU * i / 24.0
		mi.position = Vector3(sin(an), cos(an), 0.0) * (RIN + 0.25)
		mi.rotation.z = -an
		ring.add_child(mi)
	ring_up = Node3D.new()
	g.world_root.add_child(ring_up)
	var link: Mesh = links.multimesh.mesh if is_instance_valid(links) else null
	if link != null:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = link
		mm.instance_count = 80
		for i in 80:
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, PI * 0.5 * (i % 2)) * Basis.from_scale(Vector3.ONE * 0.62 / 1.25), Vector3.UP * (RIN + 0.7 + i * 0.62)))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = links.material_override
		ring_up.add_child(mi)
	ring.global_position = C + Vector3.UP * 42.0
	pinned = false

func _ring_away() -> void:
	pinned = false
	if is_instance_valid(pull):
		pull.queue_free()
		pull = null
	if is_instance_valid(ring):
		ring.queue_free()
		ring = null
	if is_instance_valid(ring_up):
		ring_up.queue_free()
		ring_up = null
	_hang_ring()

func _collar() -> Transform3D:      # where it lies when it lies on its neck
	var n: Array = rig.on_neck(1.75)
	var z: Vector3 = -(n[1] as Vector3)
	var up_ := (Vector3.UP - z * z.dot(Vector3.UP)).normalized()
	return Transform3D(Basis(up_.cross(z).normalized(), up_, z), (n[0] as Vector3) + up_ * (0.92 - RIN))

func _over_neck() -> Vector3:
	var n: Array = rig.on_neck(1.75)
	return Vector3((n[0] as Vector3).x, C.y + HANGS, (n[0] as Vector3).z)

func _tick_ring(delta: float) -> void:
	if not is_instance_valid(ring):
		return
	if not pinned and state != "paired":      # it hangs over the fight, turning, from the last of the three on
		var to: Vector3 = _over_neck() if ending else C + Vector3.UP * 15.5
		ring.global_position = ring.global_position.lerp(to, 1.0 - exp(-delta * (4.5 if ending else 0.9)))
		var a0 := atan2(-face.x, -face.z)
		ring.rotation = Vector3(0.05 * sin(life * 1.1), lerp_angle(ring.rotation.y, a0, 1.0 - exp(-delta * 4.0)) if ending else ring.rotation.y + delta * 0.35, 0.06 * sin(life * 0.9))
	if is_instance_valid(ring_up) and not pinned:
		ring_up.global_position = ring.global_position
	if is_instance_valid(pull):
		pull.from = ring.global_position + Vector3.DOWN * (RIN + 0.5)
		pull.lens = g.camera.global_position
		pull.step(delta)

func _kneel() -> void:
	super._kneel()
	if gait == null:
		return
	if not is_instance_valid(ring):
		_hang_ring()
	ring.global_position = C + Vector3.UP * 17.0 if ring.global_position.y > C.y + 20.0 else ring.global_position
	_bare()
	_handle_down()

func _handle_down() -> void:
	var rt := face.cross(Vector3.UP)
	var sd := 1.0 if _to_kael().dot(rt) >= 0.0 else -1.0
	pull = DragonChain.new()
	g.world_root.add_child(pull)
	pull.make(ring.global_position + Vector3.DOWN * (RIN + 0.5), links.material_override, links.multimesh.mesh, C.y)
	pull.lead = _floor(_in_ring(_feet() + face * 5.0 + rt * sd * 4.6, 25.0)) + Vector3.UP * 1.0
	g.combat.sfx("chain_drag", _pos(), 3.0, 0.8)

func prompt_at() -> Vector3:
	if gait != null and ending and not pinned and is_instance_valid(pull):
		return pull.end_() + Vector3.UP * 0.5
	return super.prompt_at()

func within(k: Vector3) -> bool:
	if gait != null and ending and not pinned and is_instance_valid(pull) and _flat(pull.end_() - k).length() < 3.2:
		return true
	return super.within(k)

## The chain comes down in his hands, and the ring with it.
func pin_move() -> Dictionary:
	_enter_pair()
	ending = true
	deeds["pinned"] += 1
	var c = g.combat
	c.paired.stats["kills"] -= 1      # it is not over yet (kael_combat.gd counts it as begun)
	var kf := _floor(g.player.global_position)
	var fw := face
	var rt := fw.cross(Vector3.UP)
	var o := _feet()
	var h0 := _floor(pull.end_()) if is_instance_valid(pull) else _floor(o + fw * 5.0 + rt * 4.6)
	var s := signf((h0 - o).dot(rt))
	if s == 0.0:
		s = 1.0
	var in_ := _flat(o + fw * 3.4 - h0).normalized()      # from the chain to its neck
	var A := clampf(kf.distance_to(h0) / 7.5, 0.15, 0.7)
	var T := {"take": A, "set": A + 0.35, "heave": A + 1.05, "hit": A + 1.55, "end": A + 2.75}
	var y0 := ring.global_position
	var ro := ring.global_rotation
	return {"secs": T["end"], "in": 0.4, "out": 0.7, "hud": false, "T": T,
		"feet": func(x: float) -> Transform3D:
			_struggle(x, T, o, fw, rt)
			var goal := _collar()
			if x < T["heave"]:
				ring.global_position = y0 + Vector3.DOWN * 0.6 * _ease(T["set"], T["heave"], x) * absf(sin(x * 6.0))
			else:
				var k := pow(clampf((x - T["heave"]) / (T["hit"] - T["heave"]), 0.0, 1.0), 2.0)
				ring.global_transform = Transform3D(Basis(Basis.from_euler(ro).get_rotation_quaternion().slerp(goal.basis.get_rotation_quaternion(), smoothstep(0.2, 0.9, k))), y0.lerp(goal.origin, k))
			if x >= T["hit"]:
				ring.global_transform = goal
				pinned = true
			var back_ := 0.9 * _ease(T["set"], T["heave"], x) + 1.0 * _ease(T["heave"], T["heave"] + 0.3, x)
			if is_instance_valid(pull):
				pull.held = g.player.global_position + Vector3.UP * 0.45 + in_ * 0.32 if x > T["take"] else Vector3.INF
			if x < T["take"]:
				return DragonBody.stand(kf.lerp(h0 - in_ * 0.4, _ease(0.0, A, x)), h0 - kf if kf.distance_to(h0) > 0.6 else in_, in_)
			return DragonBody.stand(h0 - in_ * (0.4 + back_), in_, in_),
		"body": func(x: float) -> Array:
			if x < T["take"]:
				return ["pair_run", "guard", "Sprint_Loop", fposmod(x, 0.66), 1.0]
			if x < T["heave"] + 0.45:
				return _kx("KxRope", fposmod((x - A) * 1.5, 2.3), "ladder_rope", "guard", ["ladder", "guard", "Push_Loop", 0.2 + 0.25 * sin(x * 3.0), 1.0])
			return ["pair_rest", "gesture", "Sword_Idle", fposmod(x, 1.6), 1.0],
		"limbs": func(x: float) -> Dictionary:
			var k := _ease(T["take"] - 0.05, T["take"] + 0.12, x) * (1.0 - _ease(T["heave"] + 0.3, T["heave"] + 0.5, x))
			if k <= 0.0 or not is_instance_valid(pull):
				return {}
			var base: Vector3 = g.player.global_position + Vector3.DOWN * 0.9
			var grip_: Vector3 = base + in_ * 0.34 + Vector3.UP * lerpf(1.72, 1.0, _ease(T["heave"] - 0.1, T["heave"] + 0.25, x))
			var up_: Vector3 = ((pull.p[pull.N - 3] as Vector3) - grip_).normalized()
			var q := 0.12 * sin(x * 9.0) * (1.0 - _ease(T["heave"] - 0.2, T["heave"], x))
			return {"w": k, "hand_r": grip_ + up_ * q, "hand_l": grip_ + up_ * (0.36 - q), "foot_l": base + in_ * 0.38 - in_.cross(Vector3.UP) * 0.2 + Vector3.UP * 0.1, "foot_r": base - in_ * 0.30 + in_.cross(Vector3.UP) * 0.2 + Vector3.UP * 0.11},
		"tilt": func(x: float) -> Quaternion:
			return Quaternion(Vector3.RIGHT, 0.20 * _ease(T["take"], T["set"], x) + 0.34 * _ease(T["heave"] - 0.1, T["heave"] + 0.25, x) - 0.54 * _ease(T["hit"] - 0.1, T["hit"] + 0.4, x)),
		"beats": [
			[T["take"], func(): c.sfx("chain_haul", g.player.global_position, 3.0)],
			[T["set"], func():
				c.sfx("warden_roar", head_point(), 5.0, 1.1)
				c.sfx("kael_effort", g.player.global_position, 2.0, 0.85)
				g.cam_shake = maxf(g.cam_shake, 0.3)],
			[T["heave"], func():
				c.sfx("kael_effort", g.player.global_position, 5.0, 0.75)
				c.sfx("chain_haul", g.player.global_position, 6.0, 0.75)
				c.sfx("chain_snap", ring.global_position, 5.0, 0.8)
				c.fx.burst("dust", g.player.global_position + Vector3.DOWN * 0.8, in_, 1.6)
				if is_instance_valid(ring_up):      # what it hung by goes back up out of sight
					var ru := ring_up
					ring_up = null
					var tw := ru.create_tween()
					tw.tween_property(ru, "position:y", ru.position.y + 26.0, 0.7).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
					tw.tween_callback(ru.queue_free)],
			[T["hit"], func():
				var at_ := _floor(rig.on_neck(1.75)[0])
				_boom(at_, 4.4)
				_thud(at_)
				c.sfx("gate_bang", at_, 6.0, 0.7)
				c.sfx("hit_metal_heavy", at_, 5.0, 0.45)
				c.sfx("warden_pain", head_point(), 7.0, 0.8)
				for q in 8:
					var d_ := Vector3(sin(q * TAU / 8.0), 0.0, cos(q * TAU / 8.0))
					c.fx.burst("dust", at_ + d_ * 2.4, d_ + Vector3.UP * 0.5, 2.4)
					c.fx.burst("stone", at_ + d_ * 2.0, d_ + Vector3.UP, 1.6)
				c.fx.burst("metal", rig.on_neck(1.75)[0], Vector3.UP, 2.0)
				c.clash.upheave(at_, 5.0, 12, Color("#7d8696"))
				c.weigh("finisher")
				c.kick_cape(-in_ * 17.0)
				g.cam_shake = maxf(g.cam_shake, 1.1)
				if is_instance_valid(pull):
					pull.held = Vector3.INF
					pull.lead = Vector3.INF]],
		"eye": func(x: float) -> Vector3:
			var k := h0 - in_ * 1.0
			return k - in_ * lerpf(3.3, 4.3, _ease(T["set"], T["hit"], x)) - in_.cross(Vector3.UP) * 1.7 * s + Vector3.UP * lerpf(1.0, 1.5, _ease(T["heave"], T["hit"], x)),
		"look": func(x: float) -> Vector3:
			var n_: Vector3 = o + fw * 3.9 + Vector3.UP * 2.2
			return (h0 + in_ * 1.5 + Vector3.UP * 2.6).lerp(n_ + Vector3.UP * 1.6, 0.45 + 0.35 * _ease(T["heave"], T["hit"], x)),
		"fov": func(_x: float) -> float: return 66.0,
		"done": func():
			pinned = true
			_leave_pair("stagger", 0.0)
			stagger_len = 12.0
			var duel = c.duel
			duel.rest_t = 0.0
			duel.worn = duel.most()
			duel.broken_t = 12.0}

## It sees what is coming and tries to get up. It does not get up.
func _struggle(x: float, T: Dictionary, o: Vector3, fw: Vector3, rt: Vector3) -> void:
	face = fw
	_set_feet(o)
	var up_ := _ease(T["set"], T["heave"] + 0.2, x) * (1.0 - _ease(T["hit"] - 0.05, T["hit"] + 0.06, x))
	var after := _ease(T["hit"] + 0.1, T["hit"] + 0.3, x) * (1.0 - _ease(T["hit"] + 0.6, T["end"], x))
	rig.head_w = 1.0
	rig.snout_w = 1.0
	rig.head_soft = 9.0 if x < T["hit"] - 0.05 else 26.0
	rig.soft = 6.0 if x < T["hit"] - 0.05 else 18.0
	rig.dip = Vector3.DOWN * lerpf(1.35, 0.5, up_) + rt * 0.25 * sin(x * 11.0) * after
	rig.head_to = o + fw * 5.6 + rt * (0.9 * sin(x * 3.0) * up_ + 0.8 * sin(x * 13.0) * after) + Vector3.UP * (1.2 + 2.6 * up_ + 0.35 * absf(sin(x * 13.0)) * after)
	rig.snout = (fw + Vector3.UP * 0.5 * up_ + rt * 0.35 * sin(x * 13.0) * after).normalized()
	rig.gape = 0.06 + 0.42 * up_ + 0.3 * after
	rig.fold = 0.5 - 0.4 * up_
	rig.limp = 1.0 - up_

# --- The end, in three ----------------------------------------------------------------------------------
## Up its pinned neck; it tears itself up, ring and all, and he puts the blade in while it throws him about; and down with it.
func kill_move() -> Dictionary:
	if gait != null and not pinned and is_instance_valid(ring):
		return pin_move()
	var d := super.kill_move()
	if gait == null:
		return d
	var T: Dictionary = d["T"]
	var feet0: Callable = d["feet"]
	var body0: Callable = d["body"]
	var rt := face.cross(Vector3.UP)
	d["feet"] = func(x: float) -> Transform3D:
		var out: Transform3D = feet0.call(x)
		var w := _ease(T["top"], T["lift"], x) * (1.0 - _ease(T["go"], T["go"] + 0.3, x))      # it does not hold still for it
		rig.head_to += rt * 1.0 * sin((x - T["top"]) * 6.8) * w + Vector3.UP * 0.35 * sin((x - T["top"]) * 9.4) * w
		rig.snout = (rig.snout + rt * 0.26 * cos((x - T["top"]) * 6.8) * w).normalized()
		if is_instance_valid(ring):      # the ring goes where the neck goes
			ring.global_transform = _collar()
		return out
	d["body"] = func(x: float) -> Array:
		if x > T["on"] - 0.05 and x < T["slip"] - 0.05:
			return _kx("KxClimb", fposmod((x - T["on"]) * 1.35, 2.0), "ladder_climb", "guard", body0.call(x))
		if x > T["slip"] and x < T["back"] - 0.2:
			return _kx("KxCling", fposmod((x - T["slip"]) * 1.4, 2.3), "ladder_cling", "guard", body0.call(x))
		if x > T["back"] - 0.2 and x < T["top"]:
			return _kx("KxClimb", fposmod((x - T["on"]) * 1.35, 2.0), "ladder_climb2", "guard", body0.call(x))
		if x > T["top"] and x < T["step"]:
			return _kx("KxPlunge", lerpf(0.85, 1.5, clampf((x - T["top"]) / (T["in"] - T["top"]), 0.0, 1.0)), "pair_plunge", "guard", body0.call(x))
		return body0.call(x)
	var beats: Array = (d["beats"] as Array).duplicate()
	beats.append([T["rise"] + 0.02, func():
		var p := _floor(rig.on_neck(1.75)[0])
		g.combat.sfx("chain_snap", p, 4.0, 0.7)
		_thud(p, 0.9)
		g.combat.fx.burst("stone", p, Vector3.UP, 2.8)
		g.combat.fx.burst("dust", p, Vector3.UP, 2.8)
		g.combat.clash.upheave(p, 3.4, 9, Color("#7d8696"), 15.0, 0.7)])
	beats.append([T["down"] + 0.01, func():
		_thud(_floor(rig.at["skull"]))
		g.combat.sfx("gate_bang", rig.at["neck1"], 4.0, 0.6)
		g.combat.fx.burst("metal", _floor(rig.on_neck(1.75)[0]), Vector3.UP, 1.6)])
	beats.sort_custom(func(p, q): return float(p[0]) < float(q[0]))
	d["beats"] = beats
	return d

func _begun() -> void:      # however the way in ended, it stands on the floor from here
	super._begun()
	if gait != null:
		_solid(true)
