extends Node3D
## Vareth's living layer: area ambience and wildlife.
##  Ambience: one synthesized loop per area kind (ToneSynth; the project has no audio assets),
##  cross-faded by the zone Kael is in and faded out at the Sanctuary seam.
##    forest     - soft wind in the canopy, scattered birdsong
##    water      - falls and river rush under the wind
##    settlement - forest bed, quieter, with a slow far-off knock of work
##    under      - low stone drone and slow drips (Hollow Roots, Sanctum, Archives)
##    basin      - deep drone with root creaks (Heartwood Basin)
##  Wildlife: deer herds graze in clearings and bolt when Kael comes close (return later);
##  bird flocks wheel over the gorge, river and Hearthward.

const CharacterModel := preload("res://scripts/world/sanctuary/character_model.gd")
const ToneSynth := preload("res://scripts/world/sanctuary/tone_synth.gd")

var r
var k
var g
var v

const AREA_KIND := {
	"The Root-Cut Gorge: Lower Falls": "water", "The Verdant Approach": "forest", "The Whispering Canopy": "forest",
	"The River of Returning": "water", "Hearthward": "settlement", "The Hollow Roots": "under",
	"The Overgrown Aqueduct": "water", "The Forgotten Grove": "forest", "The Rootbound Sanctum": "under",
	"The Forgotten Archives": "under", "The Heartwood Descent": "under", "The Heartwood Basin": "basin",
	"The River Road": "water",
}
const LOOP_SECONDS := 8.0

var players := {}            # kind -> AudioStreamPlayer
var current_kind := ""
var _master := 0.0
var deer: Array = []          # {"node", "model", "home", "state", "t", "target", "dir"}
var flocks: Array = []        # {"node", "center", "radius", "height", "speed", "phase"}
var _built_audio := false

func build() -> void:
	# Herds: clearings away from fights and the road.
	for h in [[Vector2(-205.0, 34.0), 3], [Vector2(-262.0, 64.0), 2], [Vector2(-382.0, -58.0), 3], [Vector2(-246.0, -132.0), 2]]:
		var home: Vector2 = h[0]
		for i in range(int(h[1])):
			var node := Node3D.new()
			add_child(node)
			var model := CharacterModel.spawn(node, "deer", Vector3.ZERO, 1.0)
			if model == null:
				node.queue_free()
				continue
			var p := home + Vector2(randf_range(-4, 4), randf_range(-4, 4))
			node.position = Vector3(p.x, v.terrain.height_at(p.x, p.y), p.y)
			node.rotation.y = randf() * TAU
			deer.append({"node": node, "model": model, "home": home, "state": "graze", "t": randf_range(1.0, 5.0), "target": p, "dir": Vector2.ZERO})
	# Flocks.
	for f in [[Vector3(-176.0, 0.0, -14.0), 14.0, 22.0], [Vector3(-290.0, 0.0, 120.0), 22.0, 26.0], [Vector3(-312.0, 0.0, 6.0), 18.0, 30.0]]:
		var c: Vector3 = f[0]
		var node := Node3D.new()
		add_child(node)
		var bird_mat := StandardMaterial3D.new()
		bird_mat.albedo_color = Color("#2a2620")
		bird_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		for i in range(9):
			var b := Node3D.new()
			node.add_child(b)
			for side in [-1.0, 1.0]:
				var w := MeshInstance3D.new()
				var qm := QuadMesh.new()
				qm.size = Vector2(0.42, 0.16)
				w.mesh = qm
				w.material_override = bird_mat
				w.position = Vector3(side * 0.21, 0.0, 0.0)
				w.rotation_degrees.x = -90.0
				w.set_meta("side", side)
				w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				b.add_child(w)
			b.set_meta("off", Vector3(randf_range(-3, 3), randf_range(-1.5, 1.5), randf_range(-3, 3)))
			b.set_meta("ph", randf() * TAU)
		flocks.append({"node": node, "center": Vector3(c.x, v.terrain.height_at(c.x, c.z) + float(f[2]), c.z), "radius": float(f[1]), "speed": randf_range(0.12, 0.2), "phase": randf() * TAU})
	if DisplayServer.get_name() != "headless":
		_make_loops()

# ----------------------------------------------------------------------------------- audio -------
func _make_loops() -> void:
	_built_audio = true
	if preload("res://scripts/audio/ear.gd").on() and g.get("ear") != null or preload("res://scripts/combat/combat_audio.gd").recorded():
		return      # the recorded air (ear.gd); these loops were made by sums
	for kind in ["forest", "water", "settlement", "under", "basin"]:
		var p := AudioStreamPlayer.new()
		p.stream = _loop(kind)
		p.volume_db = -60.0
		p.bus = "Master"
		add_child(p)
		p.play()
		players[kind] = p

const AMB_RATE := 11025

func _loop(kind: String) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(kind)
	var n := int(LOOP_SECONDS * AMB_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var a := 0.0
	var b := 0.0
	var w := TAU / LOOP_SECONDS
	var dt := 1.0 / float(AMB_RATE)
	# Beds: low-passed noise for wind and water, sine drones underground.
	for i in range(n):
		var t := float(i) * dt
		var x := rng.randf_range(-1.0, 1.0)
		a += (x - a) * 0.024
		b += (x - b) * 0.4
		var gust := 0.6 + 0.4 * sin(w * t + 1.3) * sin(w * 2.0 * t)
		var o := 0.0
		if kind == "forest":
			o = a * 2.2 * gust
		elif kind == "settlement":
			o = a * 1.3 * gust
		elif kind == "water":
			o = a * 1.6 * gust + b * 0.5
		elif kind == "under":
			o = a * 0.9 + sin(TAU * 55.0 * t) * 0.05 + sin(TAU * 82.5 * t) * 0.03
		else:
			o = a * 1.0 + sin(TAU * 41.0 * t) * 0.08 * (0.7 + 0.3 * sin(w * t)) + sin(TAU * 61.5 * t) * 0.04
		buf[i] = o
	# Events, each written only over its own samples.
	var chirps := 14 if kind == "forest" else (6 if kind in ["water", "settlement"] else 0)
	for c in range(chirps):
		var start := int(rng.randf_range(0.0, LOOP_SECONDS - 0.5) * AMB_RATE)
		var f0 := rng.randf_range(2400.0, 4200.0)
		var notes := rng.randi_range(2, 4)
		var len := int(0.08 * AMB_RATE)
		for k2 in range(notes * len):
			var tt := float(k2 % len) * dt
			buf[start + k2] += sin(TAU * (f0 + tt * 9000.0) * tt) * 0.12 * sin(PI * tt / 0.08)
	var drips := 7 if kind == "under" else (3 if kind == "basin" else 0)
	for d in range(drips):
		var start2 := int(rng.randf_range(0.0, LOOP_SECONDS - 0.4) * AMB_RATE)
		var f1 := rng.randf_range(700.0, 1300.0)
		for k3 in range(int(0.25 * AMB_RATE)):
			var tt2 := float(k3) * dt
			buf[start2 + k3] += sin(TAU * f1 * (1.0 + tt2 * 2.0) * tt2) * 0.2 * exp(-tt2 * 22.0)
	if kind == "settlement":
		for kt in [1.3, 2.1, 5.4, 6.2]:
			var s3 := int(kt * AMB_RATE)
			for k4 in range(int(0.2 * AMB_RATE)):
				var tt3 := float(k4) * dt
				buf[s3 + k4] += sin(TAU * 180.0 * tt3) * 0.14 * exp(-tt3 * 30.0)
	if kind == "basin":
		for ct in [0.8, 4.6]:
			var s4 := int(ct * AMB_RATE)
			for k5 in range(int(1.2 * AMB_RATE)):
				var tt4 := float(k5) * dt
				buf[s4 + k5] += sin(TAU * (90.0 + 30.0 * sin(tt4 * 9.0)) * tt4) * 0.06 * sin(PI * tt4 / 1.2)
	# Cross-fade the ends so the loop seam is silent, then encode 16-bit.
	var fade := int(0.3 * AMB_RATE)
	for i in range(fade):
		var k6 := float(i) / float(fade)
		buf[i] = buf[i] * k6 + buf[n - fade + i] * (1.0 - k6)
	var data := PackedByteArray()
	data.resize((n - fade) * 2)
	for i in range(n - fade):
		data.encode_s16(i * 2, int(clampf(buf[i], -1.0, 1.0) * 30000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = AMB_RATE
	s.stereo = false
	s.data = data
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = n - fade - 1
	return s

func on_region_visible(on: bool) -> void:
	if not on:
		for p in players.values():
			(p as AudioStreamPlayer).volume_db = -60.0

func _update_audio(delta: float) -> void:
	if not _built_audio:
		_make_loops()
	var p: Vector3 = g.player.global_position
	var z: String = String(r.zone_at(p)).get_slice(" / ", 0)
	var kind: String = AREA_KIND.get(z, "forest")
	if z == "The Root-Cut Gorge: Lower Falls" and p.distance_to(Vector3(-171.0, p.y, -28.0)) > 24.0:
		kind = "forest"
	current_kind = kind
	if g.get("ear") != null:      # the recorded air has taken over (scripts/audio/ear.gd)
		for ap0 in players.values():
			(ap0 as AudioStreamPlayer).stop()
		return
	_master = move_toward(_master, float(g.get("vareth_mix")) if g.get("vareth_mix") != null else 1.0, delta)
	for kk in players:
		var ap: AudioStreamPlayer = players[kk]
		var target := (1.0 if kk == kind else 0.0) * _master
		var lin := db_to_linear(ap.volume_db)
		lin = move_toward(lin, target * 0.5, delta * 0.4)
		ap.volume_db = linear_to_db(maxf(lin, 0.0001))

# ----------------------------------------------------------------------------------- wildlife ----
func _update_deer(delta: float) -> void:
	var pp: Vector3 = g.player.global_position
	for d in deer:
		var node: Node3D = d["node"]
		var pos2 := Vector2(node.position.x, node.position.z)
		var to_player := Vector2(pp.x, pp.z) - pos2
		d["t"] = float(d["t"]) - delta
		match String(d["state"]):
			"graze":
				CharacterModel.play(d["model"], "Idle")
				if to_player.length() < 11.0:
					d["state"] = "flee"
					d["dir"] = (-to_player).normalized()
					d["t"] = 4.0
				elif float(d["t"]) <= 0.0:
					var home: Vector2 = d["home"]
					d["target"] = home + Vector2(randf_range(-6, 6), randf_range(-6, 6))
					d["state"] = "walk"
			"walk":
				CharacterModel.play(d["model"], "Walk")
				var tgt: Vector2 = d["target"]
				var step := (tgt - pos2)
				if step.length() < 0.3:
					d["state"] = "graze"
					d["t"] = randf_range(3.0, 7.0)
				else:
					_move(node, step.normalized(), 1.0 * delta)
				if to_player.length() < 11.0:
					d["state"] = "flee"
					d["dir"] = (-to_player).normalized()
					d["t"] = 4.0
			"flee":
				CharacterModel.play(d["model"], "Walk")
				var ap := CharacterModel.player_of(d["model"])
				if ap != null:
					ap.speed_scale = 2.6
				_move(node, d["dir"], 7.5 * delta)
				if float(d["t"]) <= 0.0:
					d["state"] = "away"
					d["t"] = 20.0
					node.visible = false
					if ap != null:
						ap.speed_scale = 1.0
			"away":
				if float(d["t"]) <= 0.0 and Vector2(pp.x, pp.z).distance_to(d["home"]) > 30.0:
					var home2: Vector2 = d["home"]
					node.position = Vector3(home2.x, v.terrain.height_at(home2.x, home2.y), home2.y)
					node.visible = true
					d["state"] = "graze"
					d["t"] = 3.0

func _move(node: Node3D, dir: Vector2, dist: float) -> void:
	var nx := node.position.x + dir.x * dist
	var nz := node.position.z + dir.y * dist
	node.position = Vector3(nx, v.terrain.height_at(nx, nz), nz)
	node.rotation.y = atan2(-dir.x, -dir.y)

func _update_flocks(delta: float) -> void:
	for f in flocks:
		f["phase"] = float(f["phase"]) + delta * float(f["speed"])
		var a: float = f["phase"]
		var node: Node3D = f["node"]
		var c: Vector3 = f["center"]
		var rad: float = f["radius"]
		node.position = c + Vector3(cos(a) * rad, sin(a * 2.3) * 2.0, sin(a) * rad)
		node.rotation.y = -a
		for b in node.get_children():
			var off: Vector3 = b.get_meta("off")
			var ph: float = b.get_meta("ph") + Time.get_ticks_msec() * 0.001
			(b as Node3D).position = off + Vector3(sin(ph * 0.7) * 0.6, sin(ph * 1.1) * 0.4, cos(ph * 0.5) * 0.6)
			for w in b.get_children():
				(w as Node3D).rotation.z = float(w.get_meta("side")) * sin(ph * 14.0) * 0.8

func tick(delta: float) -> void:
	if g == null or not is_instance_valid(g.player):
		return
	if DisplayServer.get_name() != "headless":
		_update_audio(delta)
	_update_deer(delta)
	_update_flocks(delta)
