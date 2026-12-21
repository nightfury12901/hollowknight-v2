extends RefCounted
## The story cinematics: in-engine scenes over the real places, with memory-ghosts of the Seven.
## Every line of narration is taken from the game's own records and dialogue (no new lore).
##   opening        game start on the Broken Approach (approach_waystone)
##   monument       first reading of the Seven-Blade Monument (courtyard_inscription): the oath
##   threshold      the Threshold Record (threshold_record): the Seventh goes below, the six seal it
##   ilyra          first audience with Guardian Ilyra: the Seven at their pillars
##   ancient_way    first walk of the Ancient Way: Liss's gorge road and the Waygate
## Each plays once (flag cine.<id>.seen).

const FOUNDERS := ["Arden", "Tamsin", "Hesk", "Orrel", "Corvane", "Liss", "The Seventh"]

static func shots(id: String, g, c) -> Array:
	match id:
		"opening":
			return _opening(g, c)
		"monument":
			return _monument(g, c)
		"threshold":
			return _threshold(g, c)
		"ilyra":
			return _ilyra(g, c)
		"ancient_way":
			return _ancient_way(g, c)
	return []

static func _gy(g, x: float, z: float) -> float:
	return g.kit.gy(x, z) if g.kit != null else 0.0

# --------------------------------------------------------------------------------- opening
static func _opening(g, c) -> Array:
	var p: Vector3 = g.player.global_position
	var cit := Vector3(0.0, _gy(g, 0.0, 116.0) + 40.0, 190.0)
	var procession: Array = []
	return [
		{"dur": 5.5, "from": [Vector3(30.0, 60.0, -150.0), cit], "to": [Vector3(10.0, 46.0, -128.0), cit],
			"text": "WHO CLIMBS THIS ROAD COMES HOME."},
		{"dur": 6.0, "from": [p + Vector3(-6.0, 4.0, -8.0), p + Vector3(0.0, 1.5, 12.0)], "to": [p + Vector3(-3.0, 2.6, 2.0), p + Vector3(0.0, 1.8, 18.0)],
			"text": "Six figures walk the road ahead. A seventh walks apart.",
			"start": func():
				for i in range(7):
					var z0: float = p.z + 8.0 + float(i) * 1.6
					var x0 := -1.6 + float(i % 2) * 3.2 if i < 6 else 3.6
					var gh: Node3D = c.ghost(Vector3(x0, _gy(g, x0, z0), z0) if i < 6 else Vector3(x0, _gy(g, x0, z0 + 3.0), z0 + 3.0), 180.0, 2.3, i, "planted")
					procession.append(gh)
					c.fade_ghost(gh, 1.0, 1.4)
					var z1 := z0 + 9.0
					c.move_ghost(gh, Vector3(gh.position.x, _gy(g, gh.position.x, z1), z1), 6.0)},
		{"dur": 4.5, "from": [p + Vector3(-3.0, 2.6, 2.0), p + Vector3(0.0, 1.8, 18.0)], "to": [p + Vector3(-2.0, 3.0, 5.0), p + Vector3(0.0, 2.0, 30.0)],
			"text": "Beneath the Order's words, scratched much later: \"Not all of us.\"",
			"start": func():
				for gh in procession:
					c.fade_ghost(gh, 0.0, 3.0)},
		{"dur": 5.0, "from": [p + Vector3(2.2, 1.9, 3.0), p + Vector3(0.0, 1.4, 0.0)], "to": [p + Vector3(1.4, 1.7, 2.2), p + Vector3(0.0, 1.3, 0.0)],
			"text": "You do not remember the climb. Varynth hums at your hip, as if it recognises the stone."},
	]

# --------------------------------------------------------------------------------- monument
static func _monument(g, c) -> Array:
	var m := Vector3(0.0, _gy(g, 0.0, 14.0), 14.0)
	var ring: Array = []
	var spawn := func():
		for i in range(7):
			var a := deg_to_rad(-90.0 + 360.0 * float(i) / 7.0)
			var pos := m + Vector3(cos(a) * 8.6, 0.0, sin(a) * 8.6)
			pos.y = _gy(g, pos.x, pos.z)
			var to_c := (m - pos).normalized()
			var gh: Node3D = c.ghost(pos, rad_to_deg(atan2(-to_c.x, -to_c.z)), 2.5, i, "planted")
			ring.append(gh)
			c.fade_ghost(gh, 1.0, 1.8)
	return [
		{"dur": 5.0, "from": [m + Vector3(-15.0, 7.0, -14.0), m + Vector3(0.0, 2.5, 0.0)], "to": [m + Vector3(-6.0, 6.0, -17.0), m + Vector3(0.0, 2.5, 0.0)],
			"text": "HERE THE SEVEN STOOD.", "start": spawn},
		{"dur": 5.0, "from": [m + Vector3(-6.0, 6.0, -17.0), m + Vector3(0.0, 3.0, 0.0)], "to": [m + Vector3(6.0, 4.0, -15.0), m + Vector3(0.0, 4.0, 0.0)],
			"text": "HERE THE SEVEN SWORE.",
			"start": func():
				for gh in ring:
					c.raise_sword(gh, 1.6)},
		{"dur": 5.0, "from": [m + Vector3(2.0, 22.0, -4.0), m], "to": [m + Vector3(0.5, 26.0, -1.0), m],
			"text": "WHAT THEY HOLD, THEY HOLD TOGETHER."},
		{"dur": 6.0, "from": [m + Vector3(10.0, 3.5, -12.0), m + Vector3(0.0, 2.0, 6.0)], "to": [m + Vector3(12.0, 3.0, -6.0), m + Vector3(0.0, 2.0, 14.0)],
			"text": "WHAT ONE ABANDONS, ALL WILL ANSWER FOR.",
			"start": func():
				var seventh: Node3D = ring[6]
				c.turn_ghost(seventh, seventh.rotation_degrees.y + 180.0, 1.2)
				var out: Vector3 = seventh.position + (seventh.position - m).normalized() * 7.0
				out.y = _gy(g, out.x, out.z)
				c.move_ghost(seventh, out, 4.5)
				c.fade_ghost(seventh, 0.0, 4.5)},
	]

# --------------------------------------------------------------------------------- threshold
static func _threshold(_g, c) -> Array:
	var fs := -24.0
	var seal := Vector3(0.0, fs, 0.0)
	var six: Array = []
	var seventh: Array = []
	return [
		{"dur": 5.5, "from": [seal + Vector3(-12.0, 9.0, 12.0), seal], "to": [seal + Vector3(-6.0, 7.0, 10.0), seal],
			"text": "The Hollow Crown was not destroyed. It cannot be. It was broken into fragments, and the Order took one into itself.",
			"start": func():
				var s: Node3D = c.ghost(seal + Vector3(0.0, 0.0, 4.0), 180.0, 2.4, 6, "out")
				seventh.append(s)
				c.fade_ghost(s, 1.0, 1.5)},
		{"dur": 6.0, "from": [seal + Vector3(5.0, 3.0, 7.0), seal + Vector3(0.0, 1.0, 0.0)], "to": [seal + Vector3(3.0, 2.2, 5.0), seal + Vector3(0.0, -1.0, 0.0)],
			"text": "The Seventh carried it first. When it began to speak in her voice, she went below and held the stair shut from the inside.",
			"start": func():
				var s: Node3D = seventh[0]
				c.move_ghost(s, seal + Vector3(0.0, -3.2, 0.0), 5.5)
				c.fade_ghost(s, 0.0, 5.5)},
		{"dur": 6.0, "from": [seal + Vector3(0.0, 12.0, 10.0), seal], "to": [seal + Vector3(0.0, 15.0, 4.0), seal],
			"text": "The other six sealed the door behind her.",
			"start": func():
				for i in range(6):
					var a := TAU * float(i) / 6.0
					var pos := seal + Vector3(cos(a) * 3.6, 0.0, sin(a) * 3.6)
					var to_c := (seal - pos).normalized()
					var gh: Node3D = c.ghost(pos, rad_to_deg(atan2(-to_c.x, -to_c.z)), 2.4, i, "out")
					six.append(gh)
					c.fade_ghost(gh, 1.0, 1.2)
					c.raise_sword(gh, 2.5)},
		{"dur": 5.0, "from": [seal + Vector3(8.0, 2.0, 8.0), seal + Vector3(0.0, 1.0, 0.0)], "to": [seal + Vector3(10.0, 3.0, 4.0), seal + Vector3(0.0, 1.5, 0.0)],
			"text": "One day a bearer will come up the north road with a sword called Varynth, and the fragment will be in them.",
			"start": func():
				for gh in six:
					c.fade_ghost(gh, 0.0, 4.0)},
	]

# --------------------------------------------------------------------------------- ilyra
static func _ilyra(_g, c) -> Array:
	var fs := -24.0
	var p0 := Vector3(0.0, fs, 0.0)
	var dais := Vector3(0.0, fs + 0.5, -9.5)
	var angles := [-50.0, -5.0, 40.0, 220.0, 175.0, 130.0, 75.0]
	return [
		{"dur": 5.0, "from": [p0 + Vector3(0.0, 4.0, 16.0), dais + Vector3(0.0, 2.0, 0.0)], "to": [p0 + Vector3(0.0, 3.0, 4.0), dais + Vector3(0.0, 2.2, 0.0)],
			"who": "Guardian Ilyra", "text": "So. The bearer comes up the north road with no memory of the climb, exactly as she wrote."},
		{"dur": 6.5, "from": [p0 + Vector3(-14.0, 10.0, 8.0), p0], "to": [p0 + Vector3(14.0, 10.0, 8.0), p0],
			"who": "Guardian Ilyra", "text": "Each pillar holds one of the Seven.",
			"start": func():
				for i in range(7):
					var a := deg_to_rad(float(angles[i]))
					var pos := p0 + Vector3(cos(a) * 8.2, 0.0, sin(a) * 8.2)
					var to_c := (p0 - pos).normalized()
					var gh: Node3D = c.ghost(pos, rad_to_deg(atan2(-to_c.x, -to_c.z)), 2.4, i, "planted")
					c.fade_ghost(gh, 1.0, 0.8 + 0.35 * float(i))},
		{"dur": 4.5, "from": [dais + Vector3(2.5, 1.6, 5.0), dais + Vector3(0.0, 1.6, 0.0)], "to": [dais + Vector3(1.6, 1.7, 3.6), dais + Vector3(0.0, 1.7, 0.0)],
			"who": "Guardian Ilyra", "text": "I kept the last one who carried it, until she went below and shut the stair behind her."},
	]

# --------------------------------------------------------------------------------- ancient way
static func _ancient_way(g, c) -> Array:
	var gate := Vector3(-121.2, _gy(g, -121.2, -12.0) + 4.0, -12.0)
	var liss: Array = []
	var x0 := -106.0
	var x1 := -118.0
	return [
		{"dur": 5.5, "from": [Vector3(-98.0, _gy(g, -98.0, -10.0) + 9.0, -4.0), gate], "to": [Vector3(-104.0, _gy(g, -104.0, -10.0) + 6.0, -8.0), gate],
			"text": "Liss kept the gorge road, where the sun drowns.",
			"start": func():
				var gh: Node3D = c.ghost(Vector3(x0, _gy(g, x0, -11.0), -11.0), -90.0, 2.4, 5, "planted")
				liss.append(gh)
				c.fade_ghost(gh, 1.0, 1.2)
				c.move_ghost(gh, Vector3(x1, _gy(g, x1, -11.5), -11.5), 9.0)},
		{"dur": 5.5, "from": [Vector3(-110.0, _gy(g, -110.0, -6.0) + 3.0, -5.0), gate], "to": [Vector3(-114.0, _gy(g, -114.0, -7.0) + 3.5, -7.0), gate + Vector3(0.0, 2.0, 0.0)],
			"text": "Far off in the gorge, the Waygate wakes.",
			"start": func():
				if not liss.is_empty():
					c.fade_ghost(liss[0], 0.0, 4.5)},
	]
