extends RefCounted
## The Warden goes on six limbs: four feet, and the wrists of its wings reached out and set down like hands.
## Each holds the place it was put, and is lifted and set down again when the body has left it behind. Nothing slides.
## dragon_rig.gd bends the limbs to these places (plant); astral_warden.gd says where the body is going.

## where each stands under it (metres: to its right, ahead), how high the joint is over the ground, how far it may lag, how high it steps
const LIMBS := {
	"paw_l": {"x": -2.1, "f": 2.5, "h": 0.46, "lag": 1.0, "up": 0.9, "k": 1.0},
	"paw_r": {"x": 2.1, "f": 2.1, "h": 0.46, "lag": 1.0, "up": 0.9, "k": 1.0},
	"hock_l": {"x": -1.75, "f": -3.3, "h": 1.55, "lag": 1.1, "up": 0.7, "k": 0.7},
	"hock_r": {"x": 1.75, "f": -3.8, "h": 1.55, "lag": 1.1, "up": 0.7, "k": 0.7},
	"wing_l": {"x": -6.4, "f": 2.4, "h": 0.35, "lag": 1.7, "up": 2.0, "k": 0.85},
	"wing_r": {"x": 6.4, "f": 1.4, "h": 0.35, "lag": 1.7, "up": 2.0, "k": 0.85}}
const ORDER := ["wing_r", "hock_l", "paw_r", "wing_l", "hock_r", "paw_l"]
const PAIR := {"paw_l": "paw_r", "paw_r": "paw_l", "hock_l": "hock_r", "hock_r": "hock_l", "wing_l": "wing_r", "wing_r": "wing_l"}

var g
var rig
var foot: Callable             # (name, where, how hard) when one comes down
var side_hold: Callable        # (name, home) -> a place on a wall or a horn to grip, or Vector3.INF
var s := {}                    # name -> {"p", "from", "to", "u", "dur", "w", "jit"}
var lean := Vector2.ZERO       # which way the body gives over the limbs that carry it (right, ahead), metres
var bob := 0.0
var steps := 0
var _rest := 0.8
var _next := 0

func setup(game, r) -> void:
	g = game
	rig = r
	for n in LIMBS:
		s[n] = {"p": Vector3.ZERO, "from": Vector3.ZERO, "to": Vector3.ZERO, "u": 1.0, "dur": 0.3, "w": 0.0, "jit": Vector2.ZERO, "grip": false}

func ground(p: Vector3) -> float:
	var sp: PhysicsDirectSpaceState3D = g._get_direct_space_state()
	if sp == null:
		return rig.floor_y
	var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, rig.floor_y + 7.0, p.z), Vector3(p.x, rig.floor_y - 4.0, p.z))
	q.exclude = [g.player.get_rid(), g.enemy.get_rid()]
	var hit := sp.intersect_ray(q)
	return rig.floor_y if hit.is_empty() else clampf((hit["position"] as Vector3).y, rig.floor_y - 0.2, rig.floor_y + 3.4)

func _home(n: String, o: Vector3, f: Vector3) -> Vector3:
	var l: Dictionary = LIMBS[n]
	var j: Vector2 = s[n]["jit"]
	return o + f.cross(Vector3.UP) * (float(l["x"]) + j.x) + f * (float(l["f"]) + j.y)

func airborne() -> int:
	var c := 0
	for n in s:
		if float(s[n]["u"]) < 1.0 and float(s[n]["w"]) > 0.3:
			c += 1
	return c

## `o` its feet, `f` the way it faces, `v` how fast it goes, `want` name -> how much this limb stands on its own account.
func step(delta: float, o: Vector3, f: Vector3, v: Vector3, want: Dictionary, restless: float) -> Dictionary:
	var out := {}
	var spd := Vector2(v.x, v.z).length()
	var up_now := 0
	_rest -= delta * restless
	var fidget := ""
	if _rest <= 0.0 and spd < 1.5 and airborne() == 0:
		_rest = randf_range(0.45, 0.95)
		fidget = ORDER[_next % 6]
		_next += 1
	lean = lean.lerp(Vector2.ZERO, 1.0 - exp(-delta * 5.0))
	bob = lerpf(bob, 0.0, 1.0 - exp(-delta * 7.0))
	for n in ORDER:
		if float(s[n]["u"]) < 1.0:
			up_now += 1
	for n in ORDER:
		var l: Dictionary = LIMBS[n]
		var m: Dictionary = s[n]
		var w := float(want.get(n, 0.0))
		if float(m["w"]) < 0.02:      # it takes over from wherever the clip has left this limb
			m["p"] = rig.at[n]
			m["u"] = 1.0
		m["w"] = move_toward(float(m["w"]), w, delta * (4.5 if w > float(m["w"]) else 7.0))
		if float(m["w"]) < 0.02 and w < 0.02:
			continue
		var home := _home(n, o, f)
		if float(m["u"]) < 1.0:
			m["u"] = minf(1.0, float(m["u"]) + delta / float(m["dur"]))
			if float(m["u"]) < 0.7 and not m["grip"]:
				var to := home + v * float(m["dur"]) * 0.75
				m["to"] = Vector3(to.x, (m["to"] as Vector3).y, to.z)
			var u := float(m["u"])
			var e := u * u * (3.0 - 2.0 * u)
			m["p"] = (m["from"] as Vector3).lerp(m["to"], e) + Vector3.UP * sin(PI * pow(u, 0.8)) * float(l["up"]) * clampf(0.35 + (m["from"] as Vector3).distance_to(m["to"]) * 0.35, 0.4, 1.3)
			var sd := signf(float(l["x"]))
			lean += Vector2(-sd * 0.9, signf(float(l["f"])) * -0.3) * delta * sin(PI * u) * 2.2 * float(l["k"])
			if u >= 1.0:
				steps += 1
				bob -= 0.12 * float(l["k"])
				if foot.is_valid():
					foot.call(n, m["to"], float(l["k"]) * clampf(0.5 + spd * 0.09, 0.5, 1.3))
		else:
			var off := ((m["p"] as Vector3) - home) * Vector3(1, 0, 1)
			var lag := float(l["lag"])
			if m["grip"]:
				lag *= 1.8
			var other: Dictionary = s[PAIR[n]]
			var may := float(other["u"]) >= 0.72 and up_now < 3
			if off.length() > lag * 2.3 or may and off.length() > lag or fidget == n and may:
				if fidget == n:
					m["jit"] = Vector2(randf_range(-0.5, 0.5), randf_range(-0.65, 0.65)) * (1.5 if n.begins_with("wing") else 0.8)
					home = _home(n, o, f)
				m["from"] = m["p"]
				m["u"] = 0.0
				m["dur"] = lerpf(0.40, 0.22, clampf(spd / 9.0, 0.0, 1.0)) * (1.2 if n.begins_with("wing") else 1.0)
				var to2 := home + v * float(m["dur"]) * 0.75
				m["grip"] = false
				var grip: Vector3 = side_hold.call(n, to2) if side_hold.is_valid() and n.begins_with("wing") else Vector3.INF
				if grip != Vector3.INF:
					m["to"] = grip
					m["grip"] = true
				else:
					m["to"] = Vector3(to2.x, ground(to2) + float(l["h"]), to2.z)
				up_now += 1
		out[n] = [m["p"], float(m["w"])]
	return out
