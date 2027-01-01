extends "res://scripts/combat/boss_base.gd"
## What the scenes of a boss of the cast are made with (oath_broken.gd, guardian_ilyra.gd): its weapon taken out of its
## body so that it can be let go of, held where a scene wants it, brought to meet a cut; a clip held at a moment; a light
## for two; a name on the screen.

var steps := {}                # what has been done once in this scene
var sword: MeshInstance3D      # the sword in his hand, cut out of his body so that he can lose it
var loose: MeshInstance3D      # and the same sword anywhere else
var blen := 1.1                # hilt to point, metres
var own_blade := false         # a scene holds the sword: a blow does not aim it
var meet_t := 0.0              # his blade is on its way to meet a cut
var meet_p := Vector3.ZERO
var meet_d := Vector3.UP
func _once(k: String) -> bool:
	if steps.has(k):
		return false
	steps[k] = true
	return true
static func _ease(a_: float, b_: float, x: float) -> float: return smoothstep(a_, b_, x)

## The sword is part of the body he was made with. What hangs on his sword hand and reaches well past it is the sword.
func _cut_sword() -> void:
	if _hand < 0 or _tip.length() < 0.2:
		return
	for m in _skins():
		if m.skin == null or not m.mesh is ArrayMesh:
			continue
		var slot := -1
		for i in m.skin.get_bind_count():
			if m.skin.get_bind_bone(i) == _hand or String(m.skin.get_bind_name(i)) == "hand_r":
				slot = i
		if slot < 0:
			continue
		var bind: Transform3D = m.skin.get_bind_pose(slot)
		var body_ := ArrayMesh.new()
		var held_ := ArrayMesh.new()
		var free_ := ArrayMesh.new()
		var mats := [[], []]
		for q in m.mesh.get_surface_count():
			var ar: Array = m.mesh.surface_get_arrays(q)
			for x in [Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_CUSTOM2, Mesh.ARRAY_CUSTOM3]:
				ar[x] = null      # nothing draws with them, and a mesh made anew with them in it is refused: the weapon stayed in the hand
			var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
			var ix: PackedInt32Array = ar[Mesh.ARRAY_INDEX]
			var bs: PackedInt32Array = ar[Mesh.ARRAY_BONES]
			var ws: PackedFloat32Array = ar[Mesh.ARRAY_WEIGHTS]
			var per := bs.size() / maxi(1, v.size())
			var on := PackedByteArray()
			on.resize(v.size())
			for i in v.size():
				for w in per:
					if bs[i * per + w] == slot and ws[i * per + w] > 0.9:
						on[i] = 1
			# Pieces that hang together, by where their corners are.
			var ids := {}
			var up_: Array[int] = []
			var name_ := PackedInt32Array()
			name_.resize(v.size())
			for i in v.size():
				if on[i] == 1:
					var k := (v[i] * 2000.0).round()
					if not ids.has(k):
						ids[k] = up_.size()
						up_.append(up_.size())
					name_[i] = ids[k]
			var top := func(i: int) -> int:
				while up_[i] != i:
					up_[i] = up_[up_[i]]
					i = up_[i]
				return i
			for i in range(0, ix.size(), 3):
				if on[ix[i]] + on[ix[i + 1]] + on[ix[i + 2]] == 3:
					var a0: int = top.call(name_[ix[i]])
					up_[top.call(name_[ix[i + 1]])] = a0
					up_[top.call(name_[ix[i + 2]])] = a0
			var far := {}
			for i in v.size():
				if on[i] == 1:
					var p := bind * v[i]
					var r: int = top.call(name_[i])
					far[r] = maxf(float(far.get(r, 0.0)), p.length())
			var keep := PackedInt32Array()
			var off_ := PackedInt32Array()
			for i in range(0, ix.size(), 3):
				var mine: bool = on[ix[i]] + on[ix[i + 1]] + on[ix[i + 2]] == 3 and float(far[top.call(name_[ix[i]])]) > _tip.length() * 0.1      # blade, guard, grip and pommel; the glove is nearer than any of them
				for w in 3:
					if mine:
						off_.append(ix[i + w])
					else:
						keep.append(ix[i + w])
			for w in 2:
				var part: PackedInt32Array = keep if w == 0 else off_
				if part.is_empty():
					continue
				var a2 := ar.duplicate()
				a2[Mesh.ARRAY_INDEX] = part
				(body_ if w == 0 else held_).add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a2, [], {}, m.mesh.surface_get_format(q) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
				mats[w].append(m.get_active_material(q))
				if w == 1:
					var a3 := ar.duplicate()
					var v3 := v.duplicate()
					var n3: PackedVector3Array = (ar[Mesh.ARRAY_NORMAL] as PackedVector3Array).duplicate()
					for i in v3.size():
						v3[i] = bind * v3[i]
						n3[i] = (bind.basis * n3[i]).normalized()
					a3[Mesh.ARRAY_VERTEX] = v3
					a3[Mesh.ARRAY_NORMAL] = n3
					if ar[Mesh.ARRAY_TANGENT] != null:
						var g3: PackedFloat32Array = (ar[Mesh.ARRAY_TANGENT] as PackedFloat32Array).duplicate()
						for i in v3.size():
							var tn := (bind.basis * Vector3(g3[i * 4], g3[i * 4 + 1], g3[i * 4 + 2])).normalized()
							g3[i * 4] = tn.x
							g3[i * 4 + 1] = tn.y
							g3[i * 4 + 2] = tn.z
						a3[Mesh.ARRAY_TANGENT] = g3
					a3[Mesh.ARRAY_BONES] = null
					a3[Mesh.ARRAY_WEIGHTS] = null
					a3[Mesh.ARRAY_INDEX] = part
					free_.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a3)
		if held_.get_surface_count() == 0:
			continue
		sword = m.duplicate()
		m.get_parent().add_child(sword)
		sword.name = "his_sword"
		m.mesh = body_
		sword.mesh = held_
		loose = MeshInstance3D.new()
		loose.mesh = free_
		loose.visible = false
		loose.add_to_group("fight_piece")      # not to be faded out of the view
		loose.layers = m.layers | preload("res://scripts/visual/boss_mood.gd").LAYER
		g.world_root.add_child(loose)
		for q in mats[0].size():
			m.set_surface_override_material(q, mats[0][q])
		for q in mats[1].size():
			sword.set_surface_override_material(q, mats[1][q])
			loose.set_surface_override_material(q, mats[1][q])
		_find_flat()
		_skin_list = []
		return

## Which way the blade is broad, in his hand's space.
var broad := Vector3.UP
func _find_flat() -> void:
	var ax := _tip.normalized()
	var sum := Vector3.ZERO
	var pts: Array[Vector3] = []
	for q in loose.mesh.get_surface_count():
		for p in (loose.mesh.surface_get_arrays(q)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
			var u := p.dot(ax) / _tip.length()
			if u > 0.35 and u < 0.8:
				pts.append(p - ax * p.dot(ax))
				sum += pts[-1]
	var most := 0.0
	for p in pts:
		var o := p - sum / pts.size()
		if o.length() > most:
			most = o.length()
			broad = o / most

func armed() -> bool: return loose == null or not loose.visible
func _arm(yes: bool) -> void:
	if loose == null:
		return
	sword.visible = yes
	loose.visible = not yes
	if trail != null and not yes:
		trail.active = false
## The loose sword: its hilt there, its blade that way.
func _sword_at(h: Vector3, d: Vector3) -> void:
	if loose == null:
		return
	var sc := (skel.global_transform * _drawn(_hand)).basis.get_scale()
	var n := d.normalized()
	var q := Quaternion(_tip.normalized(), n)
	var from := (q * broad).slide(n).normalized()
	var to := Vector3.UP.slide(n) if absf(n.y) < 0.9 else (g.camera.global_basis.x as Vector3).slide(n)      # its flat to the view
	if to.length() > 0.05 and from.length() > 0.5:
		q = Quaternion(n, from.signed_angle_to(to.normalized(), n)) * q
	loose.global_transform = Transform3D(Basis(q).scaled(sc), h)

func _scrub(c: String, at_: float, blend := 0.12) -> void:
	if ap == null or not has_clip(c):
		return
	if ap.current_animation != c:
		ap.play(c, blend, 0.0)
	ap.seek(clampf(at_, 0.0, _clip_len(c) - 0.01), true)

## Both hands on the hilt, the point in the floor. `h`: the hilt in his own space (right, up, ahead).
func _lean_on(h: Vector3, two := true, w := 1.0) -> void:
	var p := _feet() + face.cross(Vector3.UP) * h.x + Vector3.UP * h.y + face * h.z
	var out := sqrt(maxf(0.0, blen * blen * 0.92 - h.y * h.y))
	var d := (Vector3.DOWN * h.y + face * out).normalized()
	pose.grip("hand.R", p, w)
	pose.blade = d
	pose.blade_w = w
	own_blade = true
	if two:
		pose.grip("hand.L", p - d * 0.10 - face.cross(Vector3.UP) * 0.05, w)

func _free_hands() -> void:
	own_blade = false
	pose.palm.clear()
	pose.let_go()
	pose.hips = Vector3.ZERO
	pose.lean = Vector3.ZERO
	pose.rate = 7.0
	fb.slack()

func _aim_blow(delta: float) -> void:
	if meet_t > 0.0:
		pose.blade = meet_d
		aim_w = move_toward(aim_w, 1.0, delta * 14.0)
		pose.blade_w = aim_w
	elif own_blade:
		aim_w = 0.0
	else:
		super._aim_blow(delta)

## A cut is met: the sword goes to where the other one is, and both of them ring.
func _meet_cut(big: bool) -> Vector3:
	var h: Vector3 = g.combat._hilt()
	var p: Vector3 = h.lerp(g.combat._tip(), 0.5)
	var chest: Vector3 = fb.at("chest")
	var off := p - chest
	off = off.limit_length(0.75)
	if off.dot(face) < 0.35:
		off += face * (0.35 - off.dot(face))
	meet_p = chest + off
	var side := -signf(off.dot(face.cross(Vector3.UP)) + 0.01)
	meet_d = (Vector3.UP * 0.8 + face.cross(Vector3.UP) * side * 0.6 + face * 0.25).normalized()
	meet_t = 0.30 if big else 0.22
	return meet_p

var card: Label
func _card(s: String) -> void:
	card = Label.new()
	card.text = s
	card.add_theme_font_override("font", preload("res://scripts/ui/hud.gd").font())
	card.add_theme_font_size_override("font_size", 40)
	card.add_theme_color_override("font_color", Color("#eadfc8"))
	card.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	card.add_theme_constant_override("shadow_offset_y", 2)
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	card.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.offset_left = -500.0
	card.offset_right = 500.0
	card.offset_top = -150.0
	card.offset_bottom = -90.0
	card.modulate.a = 0.0
	var over := CanvasLayer.new()
	over.layer = 40
	g.add_child(over)
	over.add_child(card)
	card.tree_exited.connect(over.queue_free)
	card.create_tween().tween_property(card, "modulate:a", 1.0, 0.6)

## A light that reaches only the two of them (boss_mood.gd LAYER), from beside the lens.
var key: SpotLight3D
var key_e := 0.0
func _key_wants() -> float: return 2.4 if state == "paired" else 1.5
func _light_them(delta: float) -> void:
	const Mood := preload("res://scripts/visual/boss_mood.gd")
	if Mood.off():
		return
	if key == null:
		key = SpotLight3D.new()
		key.spot_range = 16.0
		key.spot_angle = 34.0
		key.spot_attenuation = 0.35
		key.light_cull_mask = Mood.LAYER
		key.light_color = Color("#ffe6cc")
		key.light_specular = 1.3
		key.light_volumetric_fog_energy = 0.0
		g.world_root.add_child(key)
	key_e = move_toward(key_e, _key_wants(), delta * 2.0)
	key.light_energy = key_e
	var cam: Transform3D = g.camera.global_transform
	var mid: Vector3 = (_pos() + g.player.global_position) * 0.5 if state != "greet" else _pos()
	key.global_position = cam.origin + cam.basis.x * 1.4 + Vector3.UP * 1.2
	if key.global_position.distance_to(mid) > 0.5:
		key.look_at(mid, Vector3.UP)
