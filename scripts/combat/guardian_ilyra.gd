extends "res://scripts/combat/boss_scene.gd"
## Guardian Ilyra's trial. She does not want him dead; she wants to know whether he can stop.
## Nobody dies in it: she yields at three tenths of her strength, and if he goes down she lets him up and says "Again."
##  I   Form (to 77%): the staff alone. Long, clean strings; cut at her too often and she is simply not there.
##  II  Light (to 53%): seven blades of light open behind her, one for each of the Seven, and go for him one by one.
##      A blade that is parried goes back to her and wears her down. With all seven spent she has only the staff.
##  III Stillness (to 30%): she sounds the bell of the Vigil. The ring harms only what moves. Stand, and it passes.
## Her own body and clothes are not touched: the moves are lent (lent_moves.gd).

const Light := preload("res://scripts/combat/light_magic.gd")
const Lent := preload("res://scripts/combat/lent_moves.gd")
const GOLD := Color(1.0, 0.80, 0.42)
const MID := Vector3(0.0, -24.0, 3.5)
const FAR := 9.5

var blades: Array = []        # {"n", "s": fan|aim|fly|back|spent, "t", "v", "aim"}
var volley_t := 0.0
var regrow := 0.0
var bells: Array = []         # {"r", "hit"} rings on their way out
var ring_at := Vector3.ZERO
var tolls := 0
var toll_t := 0.0
var still := 0.0              # how long he has stood without moving
var cuts := 0
var yielding := false
var returned := 0
var unmoved := 0
var moved_hits := 0
var falls := 0
var belled := false
var hover := 0.0
var wheel_cd := 2.0           # until she may wheel round him again
var wheel_way := 1.0
var wheels := 0
var shade_t := 0.0

static var _met := false

func model_path() -> String: return preload("res://scripts/character/cast_look.gd").fourth("res://assets/characters/cast/ilyra.glb")      # `--cast3`: the one before
func radius() -> float: return 0.55
func breaks_ground() -> bool: return false      # she keeps this place
## With the borrowed moves she is a caster who can fight, and not a fencer with lights behind her. Every spell has three
## parts that look different: she CASTS (her body, light running to the staff; a blow now breaks it), the floor or the
## air shows the THREAT (exactly where, for as long as it takes), and it LANDS there and nowhere else.
var caster := false
const FX := ["FxStab", "FxSlash", "FxThrust", "FxSmash"]      # moves made for a long shaft held in both hands; `--old-ilyra`: the ones before
var speared := false
const DX := ["DxCut", "DxChain", "DxLong", "DxStep", "DxRise", "DxGuard", "DxJab", "DxS3", "DxS4", "DxTurnKick", "DxIdle", "DxWalk", "DxBack", "DxRun", "DxS1", "DxS2", "DxCast", "DxCast3", "DxThrow", "DxPower", "DxGut", "DxReel", "DxHitB", "DxDie", "DxWard", "DxWardHit"]
func heft() -> float: return 0.9
func star_size() -> float: return 0.6
func voice() -> String: return "ilyra"
func butt() -> float: return 0.55
func flesh() -> Array:
	return [["thigh.L", "shin.L", 0.17], ["thigh.R", "shin.R", 0.17], ["shin.L", "foot.L", 0.15], ["shin.R", "foot.R", 0.15], ["hips", "chest", 0.23], ["chest", "neck", 0.22], ["neck", "head", 0.15],
		["upper_arm.L", "forearm.L", 0.10], ["forearm.L", "hand.L", 0.08], ["upper_arm.R", "forearm.R", 0.10], ["forearm.R", "hand.R", 0.08]]
func weapon_hand() -> String: return "hand_r" if caster else ""
func trail_color() -> Color: return Color(1.0, 0.84, 0.5, 0.45)
func loops() -> Array: return ["DxIdle", "DxWalk", "DxBack", "DxRun", "DxS1", "DxS2"]
func gaits() -> Dictionary:
	return {"idle": ["DxIdle", 0.0], "walk": ["DxWalk", 1.6], "back": ["DxBack", 1.2], "run": ["DxRun", 4.2], "left": ["DxS2", 1.3], "right": ["DxS1", 1.3]} if caster else super.gaits()
func run_speed() -> float: return 5.0 if caster else 0.0
func run_from() -> float: return 6.5
func near() -> float: return 3.1 if caster else super.near()
func circles() -> bool: return caster
func flinch_clip(kind: String) -> String:
	return super.flinch_clip(kind) if not caster else "DxHitB" if kind == "light" else "DxGut" if kind == "heavy" else "DxReel"

var marks: Array = []          # {"n", "pos", "r", "left"}: where light is about to come down
var waves: Array = []          # {"o", "d", "x", "hit", "lane"}: a line of light on its way along the floor
var loosed := true             # the spell being cast has left her hands
var broken := 0                # spells he broke
var keep_t := 0.0              # drawing off to cast
var charge_t := 0.0
func hazards() -> Array:
	var out := marks.duplicate()
	for w in waves:
		var rel: Vector3 = (g.player.global_position - (w["o"] as Vector3)) * Vector3(1, 0, 1)
		var f := rel.dot(w["d"])
		if not w["hit"] and f > 0.0 and f < 15.0:
			out.append({"pos": (w["o"] as Vector3) + (w["d"] as Vector3) * f, "r": 1.0, "left": maxf(0.05, (f - float(w["x"])) / 15.0)})
	return out

func _mark(p: Vector3, secs: float) -> void:
	p = MID + ((p - MID) * Vector3(1, 0, 1)).limit_length(FAR + 3.0)
	if feel:
		marks.append({"n": lay(p, 3.4, 3.4, false, secs), "pos": p, "r": 1.7, "left": secs, "spear": _spear(p, secs)})
		return
	marks.append({"n": g.combat.fx.danger_disc(p, 1.7, secs, false), "pos": p, "r": 1.7, "left": secs})

func _lane(o: Vector3, d: Vector3) -> Node3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(2.0, 0.01, 14.0)
	mi.mesh = b
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(1.0, 0.29, 0.19, 0.16)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.world_root.add_child(mi)
	mi.global_transform = Transform3D(Basis.looking_at(d, Vector3.UP), o + d * 7.8 + Vector3.UP * 0.05)
	return mi

func _tick_spells(delta: float) -> void:
	var k: Vector3 = g.player.global_position
	for i in range(marks.size() - 1, -1, -1):
		var m: Dictionary = marks[i]
		m["left"] = float(m["left"]) - delta
		if float(m["left"]) > 0.0:
			continue
		marks.remove_at(i)
		var p: Vector3 = m["pos"]
		if feel:
			g.combat.fx.crack(p, 1.2, GOLD)
			g.combat.fx.flash(p + Vector3.UP * 0.5, GOLD, 1.6, 4.0)
			Light.pillar(g, p, 0.9, Light.GOLD)
			Light.burst(g, p, 1.9, 0.3, Light.GOLD)
			g.combat.sfx("light_land", p, 1.0)
		else:
			g.combat.fx.shroud(p, 0.9, 0.45, GOLD, 4.2)
			g.combat.fx.ring(p, 1.8, Color(GOLD, 0.7), 0.22)
		g.combat.fx.burst("stone", p + Vector3.UP * 0.2, Vector3.UP, 0.9)
		g.combat.sfx("slam", p, -5.0, 1.3)
		g.cam_shake = maxf(g.cam_shake, 0.16)
		var rel := (k - p) * Vector3(1, 0, 1)
		if rel.length() < 1.75 and not g.player_dead and not yielding:
			event_log.append(["fall:" + String(g.boss_blow(17.0 * hit_scale, rel if rel.length() > 0.1 else face, {"ranged": true})), "strike", state, t])
	for i in range(waves.size() - 1, -1, -1):
		var w: Dictionary = waves[i]
		if float(w["x"]) < 0.0:       # still in her hands: the lane only
			continue
		var was: float = w["x"]
		w["x"] = was + 15.0 * delta
		if feel and not w.has("broke"):
			if not w.has("front"):
				w["front"] = Light.crescent(g, (w["o"] as Vector3) + (w["d"] as Vector3) * was, w["d"], Light.RED)
			(w["front"] as Node3D).global_position = (w["o"] as Vector3) + (w["d"] as Vector3) * float(w["x"])
		for s in range(int(was / 0.9) + 1, int(float(w["x"]) / 0.9) + 1):
			var p: Vector3 = (w["o"] as Vector3) + (w["d"] as Vector3) * s * 0.9
			if feel and w.has("broke"):
				continue
			if feel:
				_erupt(p + (w["d"] as Vector3).cross(Vector3.UP) * randf_range(-0.55, 0.55), w["d"])
			else:
				g.combat.fx.shroud(p, 0.7, 0.3, GOLD, 2.0)
			g.combat.fx.burst("stone", p + Vector3.UP * 0.1, Vector3.UP + (w["d"] as Vector3) * 0.4, 0.7)
			if s % 3 == 0:
				g.combat.fx.crack(p, 1.1, GOLD)
		var rel2 := (k - (w["o"] as Vector3)) * Vector3(1, 0, 1)
		var f := rel2.dot(w["d"])
		if not w["hit"] and f > was - 0.5 and f < float(w["x"]) + 0.3 and absf(rel2.dot((w["d"] as Vector3).cross(Vector3.UP))) < 1.1 and k.y - 0.9 - MID.y < 0.7 and not g.player_dead and not yielding:
			w["hit"] = true
			if feel:      # it breaks on him
				Light.burst(g, k, 2.6, 0.32, Light.RED, 1.6)
				if w.has("front"):
					Light.let_out(w["front"], 0.18)
				w["broke"] = true
			event_log.append(["wave:" + String(g.boss_blow(26.0 * hit_scale, w["d"], {"ranged": true, "unblockable": true, "heavy": true})), "strike", state, t])
		if float(w["x"]) > 14.5:
			if w.has("front") and not w.has("broke"):
				Light.let_out(w["front"])
			if is_instance_valid(w["lane"]):
				(w["lane"] as Node).queue_free()
			waves.remove_at(i)

## What she was making comes apart: whatever has not left her hands.
func _drop_spell() -> void:
	for m in marks:
		if is_instance_valid(m["n"]):
			(m["n"] as Node3D).visible = false
			if feel:
				(m["n"] as Node).queue_free()
		if is_instance_valid(m.get("spear")):
			(m["spear"] as Node).queue_free()
	marks.clear()
	for i in range(waves.size() - 1, -1, -1):
		if float(waves[i]["x"]) < 0.0:
			if is_instance_valid(waves[i]["lane"]):
				(waves[i]["lane"] as Node).queue_free()
			waves.remove_at(i)
	for b in blades:
		if b["s"] == "aim":
			g.combat.fx.burst("amber", (b["n"] as Node3D).global_position, Vector3.UP, 0.8)
			_spend(b)

func _stride(d: float, delta: float) -> void:
	if caster and keep_t > 0.0:
		keep_t -= delta
		cooldown = maxf(cooldown, 0.05)
		var to := MID - _feet()
		to.y = 0.0
		var away := (-face + to.normalized() * clampf(to.length() / FAR, 0.0, 1.0) * 1.1)
		if d < 6.0 and away.length() > 0.35:
			_walk_clip("back", 2.6)
			_move(away.normalized() * 3.6, delta)
			return
		keep_t = 0.0
	super._stride(d, delta)

func walk_speed() -> float: return 3.6 if not caster else 2.4
func hold_chance() -> float: return [0.2, 0.3, 0.4][phase - 1]
func phase_at() -> Array: return [0.77, 0.53]
func intro_clip() -> String: return "Idle"
func events() -> Dictionary:
	var out := _events()
	if speared:
		out.merge({"DxChain": [[0.58, "f1_on"], [0.75, "f1_off"], [1.14, "f2_on"], [1.31, "f2_off"], [2.36, "f3_on"], [2.54, "f3_off"]],
			"FxSlash": [[0.64, "a_on"], [0.82, "a_off"]], "FxThrust": [[0.62, "r_on"], [0.80, "r_off"]], "FxStab": [[0.80, "p_on"], [0.98, "p_off"]],
			"FxSmash": [[0.90, "d_on"], [1.06, "d_off"]], "DxLong": [[0.68, "l_on"], [0.86, "l_off"]]}, true)
	return out
func _events() -> Dictionary:
	return {
		"Form": [[0.50, "f1_on"], [0.66, "f1_off"], [1.00, "f2_on"], [1.14, "f2_off"], [1.53, "f3_on"], [1.68, "f3_off"]],
		"Arc": [[0.79, "a_on"], [0.93, "a_off"]],
		"Reap": [[0.58, "r_on"], [0.76, "r_off"]],
		"Seven": [[0.40, "s1_on"], [0.56, "s1_off"], [1.08, "s2_on"], [1.24, "s2_off"], [1.78, "s3_on"], [1.94, "s3_off"], [2.48, "s4_on"], [2.64, "s4_off"]],
		"Bell": [[0.62, "bell"]],
	} if not caster else {
		"Form": [[0.50, "f1_on"], [0.66, "f1_off"], [1.00, "f2_on"], [1.14, "f2_off"], [1.53, "f3_on"], [1.68, "f3_off"]],
		"Arc": [[0.79, "a_on"], [0.93, "a_off"]],
		"Reap": [[0.58, "r_on"], [0.76, "r_off"]],
		"Seven": [[0.40, "s1_on"], [0.56, "s1_off"], [1.08, "s2_on"], [1.24, "s2_off"], [1.78, "s3_on"], [1.94, "s3_off"], [2.48, "s4_on"], [2.64, "s4_off"]],
		"Bell": [[0.62, "bell"]],
		"DxCast": [[0.50, "fall_mark"], [1.70, "fall"]],
		"DxCast3": [[0.90, "wave_mark"], [2.25, "wave"]],
		"DxThrow": [[0.16, "lance_mark"], [0.60, "lance"]],
	}
func attacks() -> Array:
	var all := _attacks()
	if speared:      # the same blows, as hard as they were, with moves made for a shaft; and three more, so that no one of them is half the fight
		for x in all:
			var was := String(x["clip"])
			x["clip"] = {"Form": "DxChain", "Arc": "FxSlash", "Reap": "FxThrust"}.get(was, was)
			if x["id"] == "form":
				x["weight"] = 0.8
				x["cd"] = 3.5
		all += [
			{"id": "pierce", "clip": "FxStab", "min": 1.4, "max": 5.0, "weight": 1.0, "cool": 0.45, "cd": 2.5, "step": 2.4, "turn": 2.8,
				"strikes": [{"on": "p_on", "off": "p_off", "zone": [-0.3, 4.2, 1.2], "dmg": 20.0, "heavy": true}]},
			{"id": "fell", "clip": "FxSmash", "min": 0.0, "max": 4.2, "weight": 0.8, "cool": 0.55, "cd": 3.5, "step": 1.8, "turn": 2.6,
				"strikes": [{"on": "d_on", "off": "d_off", "zone": [-0.3, 4.0, 1.4], "dmg": 22.0, "heavy": true}]},
			{"id": "draw", "clip": "DxLong", "min": 0.0, "max": 4.0, "weight": 0.9, "cool": 0.35, "cd": 2.0, "step": 1.6, "turn": 3.0,
				"strikes": [{"on": "l_on", "off": "l_off", "zone": [-0.3, 3.8, 2.2], "dmg": 13.0}]}]
	return all
func _attacks() -> Array:
	return ([] if not caster else [
		{"id": "fall", "clip": "DxCast", "spell": "fall", "min": 2.6, "max": 14.0, "weight": 1.5, "cool": 0.6, "cd": 5.0, "speed": 1.3, "turn": 2.4, "strikes": []},
		{"id": "wave", "clip": "DxCast3", "spell": "wave", "min": 3.0, "max": 13.0, "weight": 1.3, "cool": 0.7, "cd": 7.0, "speed": 1.7, "turn": 2.6, "strikes": []},
		{"id": "lance", "clip": "DxThrow", "spell": "lance", "min": 2.2, "max": 14.0, "weight": 1.9, "cool": 0.5, "cd": 3.2, "phase": 2, "speed": 0.75, "turn": 3.4, "strikes": []},
	]) + [
		{"id": "form", "clip": "Form", "min": 0.0, "max": 3.9, "weight": 1.2, "cool": 0.55, "step": 1.6, "turn": 3.0,
			"strikes": [{"on": "f1_on", "off": "f1_off", "zone": [-0.3, 3.7, 1.9], "dmg": 13.0}, {"on": "f2_on", "off": "f2_off", "zone": [-0.3, 3.7, 1.9], "dmg": 13.0},
				{"on": "f3_on", "off": "f3_off", "zone": [-0.3, 3.8, 1.8], "dmg": 20.0, "heavy": true}]},
		{"id": "arc", "clip": "Arc", "min": 0.0, "max": 4.2, "weight": 0.9, "cool": 0.45, "step": 1.6, "turn": 2.6,
			"strikes": [{"on": "a_on", "off": "a_off", "zone": [-0.5, 4.0, 3.0], "dmg": 22.0, "heavy": true}]},
		{"id": "reap", "clip": "Reap", "min": 2.4, "max": 7.0, "weight": 1.0, "cool": 0.5, "cd": 4.0, "step": 6.0, "turn": 3.0,
			"strikes": [{"on": "r_on", "off": "r_off", "zone": [-0.4, 3.6, 1.6], "dmg": 24.0, "heavy": true, "red": true}]},
		{"id": "seven", "clip": "Seven", "min": 0.0, "max": 4.0, "weight": 0.9, "cool": 1.0, "cd": 9.0, "phase": 2, "step": 1.8, "turn": 3.2,
			"strikes": [{"on": "s1_on", "off": "s1_off", "zone": [-0.3, 3.7, 1.9], "dmg": 11.0}, {"on": "s2_on", "off": "s2_off", "zone": [-0.3, 3.7, 1.9], "dmg": 11.0},
				{"on": "s3_on", "off": "s3_off", "zone": [-0.3, 3.7, 1.9], "dmg": 13.0}, {"on": "s4_on", "off": "s4_off", "zone": [-0.3, 3.9, 1.9], "dmg": 22.0, "heavy": true}]},
		{"id": "bell", "clip": "Bell", "min": 0.0, "max": 20.0, "weight": 1.6 if phase == 3 else 0.0, "cool": 0.8, "cd": 9.0, "phase": 3, "turn": 0.6, "strikes": []},
	]

func lend_moves() -> void:
	caster = borrow("duelist.glb", DX)
	speared = caster and not "--old-ilyra" in OS.get_cmdline_user_args() and borrow("folk.glb", FX) and has_clip("FxStab")
	var miss: Array = Lent.lend(model, ap, Lent.CAPTAIN, {"Form": "Attack1", "Arc": "Attack2", "Bell": "Cast", "Stagger": "Stagger", "Roar": "Cast"})
	miss += Lent.lend(model, ap, Lent.KAEL, {"Reap": "Sword_Regular_C", "Seven": "Sword_Heavy_Combo", "Glide": "Shield_Dash", "Kneel": "Fixing_Kneeling"})
	if not miss.is_empty():
		push_warning("ilyra: moves missing " + str(miss))

func setup(game, visual: Node3D) -> bool:
	if not super.setup(game, visual) or ap == null:
		return false
	_make_blades()
	g.combat.giant.g = g
	if feel:
		_cut_sword()
		glow = preload("res://scripts/combat/impact_fx.gd").SwordTrail.new()
		glow.ribbon = true
		glow.max_age = 0.75
		glow._mat.set_shader_parameter("veil", 1.0)
		glow.color = Color(1.0, 0.74, 0.34, 0.5)
		g.world_root.add_child(glow)
		state = "greet"
		t = 0.0
		face = Vector3.BACK
		_play("Idle", true, 0.0, 0.0)
		return true
	state = "greet"
	t = 0.0
	_play("Idle", true)
	var at: Vector3 = g.encounters[g.current_encounter]["spawn"]
	face = ((g.player.global_position - at) * Vector3(1, 0, 1)).normalized()
	if face.length() < 0.5:
		face = Vector3(0, 0, 1)
	if not _met:
		_met = true
		var f := face
		g.combat.giant.shot(3.2, func(x: float): return at + f * lerpf(5.0, 3.4, x) + f.cross(Vector3.UP) * lerpf(-1.8, -1.0, x) + Vector3.UP * lerpf(0.9, 1.6, x),
			func(_x: float): return at + Vector3.UP * 1.7, {"fov": 50.0, "in": 0.5, "out": 0.8})
	_say("\"Then show me. Not the sword. The hand that holds it.\"")
	return true

# --- The seven blades -------------------------------------------------------------------------------
static var _blade_mesh: ArrayMesh
static func _blade() -> ArrayMesh:
	if _blade_mesh != null:
		return _blade_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := 0.075
	var d := 0.022
	var ring := [Vector3(w, 0, 0), Vector3(0, 0, d), Vector3(-w, 0, 0), Vector3(0, 0, -d)]
	var top := Vector3(0, 1.45, 0)
	var foot := Vector3(0, -0.22, 0)
	for i in 4:
		var p: Vector3 = ring[i]
		var q: Vector3 = ring[(i + 1) % 4]
		var up := Vector3(0, 1.12, 0)
		for v in [p, q, q + up, p, q + up, p + up, p + up, q + up, top, q, p, foot]:
			st.add_vertex(v)
	for sx in [-1.0, 1.0]:      # the guard
		for v in [Vector3(0, 0.02, 0), Vector3(sx * 0.2, 0.05, 0), Vector3(0, -0.05, 0)]:
			st.add_vertex(v)
	st.generate_normals()
	_blade_mesh = st.commit()
	return _blade_mesh

func _make_blades() -> void:
	if feel:
		for i in 7:
			var q := _light_blade()
			g.world_root.add_child(q)
			q.visible = false
			blades.append({"n": q, "s": "spent", "t": 0.0, "v": Vector3.ZERO, "aim": 0.4, "k": 0.0})
		return
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.9, 1.45, 0.75, 0.85)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in 7:
		var n := MeshInstance3D.new()
		n.mesh = _blade()
		n.material_override = m
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.visible = false
		g.world_root.add_child(n)
		blades.append({"n": n, "s": "spent", "t": 0.0, "v": Vector3.ZERO, "aim": 0.4})

func _fan(i: int) -> Transform3D:
	var an := (i - 3) * 0.36
	var right := face.cross(Vector3.UP)
	if feel:      # close behind her shoulders, and it goes where they go
		an = (i - 3) * 0.40
		var o2 := Vector3.UP * cos(an) + right * sin(an)
		var at: Vector3 = fb.at("chest").lerp(fb.at("neck"), 0.4) - face * 0.30
		return Transform3D(Basis(o2.cross(-face), (o2 - face * 0.35).normalized(), -face).orthonormalized(), at + o2 * (0.40 + 0.02 * sin(Time.get_ticks_msec() * 0.002 + i)))
	var out := Vector3.UP * cos(an) + right * sin(an)
	var o := _feet() + Vector3.UP * (1.75 + hover) - face * 0.55 + out * (0.95 + 0.05 * sin(Time.get_ticks_msec() * 0.002 + i))
	return Transform3D(Basis(out.cross(-face), out, -face).orthonormalized(), o)

func _fan_left() -> int:
	var n := 0
	for b in blades:
		n += 1 if b["s"] == "fan" else 0
	return n

func _open_fan() -> void:
	for b in blades:
		if b["s"] in ["spent", "rest"]:
			b["s"] = "fan"
			(b["n"] as Node3D).visible = true
			(b["n"] as Node3D).scale = Vector3.ONE * 0.01
	g.combat.fx.flash(_feet() + Vector3.UP * 2.0, GOLD, 3.0 if not feel else 1.2, 7.0 if not feel else 4.0)
	g.combat.sfx("parry", _pos(), -4.0, 0.5)

func _loose(k: int) -> void:
	var out := 0
	for i in range(blades.size()):
		if k > 0 and blades[i]["s"] == "fan":
			blades[i]["s"] = "aim"
			blades[i]["t"] = 0.0
			blades[i]["aim"] = 0.5 if not caster else 0.62 + 0.2 * out
			out += 1
			k -= 1

func _tick_blades(delta: float) -> void:
	var chest: Vector3 = g.player.global_position + Vector3.UP * 0.25
	for i in range(blades.size()):
		var b: Dictionary = blades[i]
		var n: Node3D = b["n"]
		if not is_instance_valid(n):
			continue
		b["t"] = float(b["t"]) + delta
		if feel:
			_burn(b, delta)
		match String(b["s"]):
			"fan", "rest":
				var f := _fan(i)
				n.global_transform = Transform3D(Basis(n.global_basis.get_rotation_quaternion().slerp(f.basis.get_rotation_quaternion(), 1.0 - exp(-delta * 10.0))).scaled(Vector3.ONE * minf(1.0, n.scale.x + delta * 2.0)), n.global_position.lerp(f.origin, 1.0 - exp(-delta * 12.0)))
			"aim":      # it turns its point on him and hangs: that is the warning
				var to := (chest - n.global_position).normalized()
				if caster:
					if float(b["t"]) > float(b["aim"]) - 0.2 and b.has("to"):
						to = b["to"]            # it has chosen its line, and will not leave it
					else:
						b["to"] = (chest + Vector3(g.player.velocity.x, 0.0, g.player.velocity.z) * 0.22 - n.global_position).normalized()
					if not feel:
						_beam(b, n.global_position, to, float(b["t"]) / float(b["aim"]))
				n.global_position += Vector3.UP * delta * 0.9
				_point(n, to, 1.0 - exp(-delta * 12.0))
				if float(b["t"]) > float(b["aim"]):
					b["s"] = "fly"
					b["t"] = 0.0
					if feel:
						Light.burst(g, n.global_position, 0.7, 0.18, Light.GOLD)
					b["v"] = (b["to"] as Vector3) * 23.0 if caster else (chest + Vector3(g.player.velocity.x, 0.0, g.player.velocity.z) * 0.18 - n.global_position).normalized() * 21.0
					g.combat.sfx("swing_heavy" if not feel else "light_loose", n.global_position, -7.0 if not feel else 0.0, 1.9 if not feel else 1.0)
			"fly":
				if b.has("ray"):
					(b["ray"] as Node3D).visible = false
				n.global_position += (b["v"] as Vector3) * delta
				_point(n, (b["v"] as Vector3).normalized(), 1.0)
				if n.global_position.distance_to(chest) < 0.95 and not g.player_dead:
					var res: String = g.boss_blow(13.0 * hit_scale, b["v"], {"ranged": true})
					event_log.append(["blade:" + res, "strike", state, t])
					if res == "parried":
						b["s"] = "back"
						b["t"] = 0.0
						returned += 1
						if not feel:
							g.combat.fx.star(n.global_position, GOLD, 1.8, 0.3)
					elif res != "none":
						if feel:
							Light.burst(g, n.global_position, 1.5, 0.25, Light.GOLD)
						_spend(b)
				elif float(b["t"]) > 1.1 or n.global_position.y < MID.y + 0.05:
					g.combat.fx.burst("dust", n.global_position, Vector3.UP, 0.6)
					_spend(b)
			"back":
				var home := _feet() + Vector3.UP * 1.4
				n.global_position = n.global_position.move_toward(home, 30.0 * delta)
				_point(n, (home - n.global_position).normalized(), 1.0)
				if n.global_position.distance_to(home) < 0.7:
					_spend(b)
					g.combat.fx.flash(home, GOLD, 4.0, 6.0)
					g.combat.sfx("parry", home, 0.0, 1.3)
					g.combat.duel.add(20.0)
					if not yielding:
						if feel:
							struck_at({"bone": "chest", "at": home}, "light", 1.0)
						g._damage_enemy(18.0, "RETURNED")
						if yielding or g.boss_ctl != self:
							return

static func _point(n: Node3D, dir: Vector3, w: float) -> void:
	if dir.length() < 0.1:
		return
	var side := dir.cross(Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT).normalized()
	var q := Basis(side, dir, side.cross(dir)).get_rotation_quaternion()
	n.global_basis = Basis(n.global_basis.get_rotation_quaternion().slerp(q, w))

## The path of a blade before it flies: a thread of light from its point to where it will strike.
func _beam(b: Dictionary, from: Vector3, dir: Vector3, k: float) -> void:
	if not b.has("ray"):
		var mi := MeshInstance3D.new()
		var bx := BoxMesh.new()
		bx.size = Vector3(0.03, 0.03, 1.0)
		mi.mesh = bx
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.world_root.add_child(mi)
		b["ray"] = mi
	var r: MeshInstance3D = b["ray"]
	var far := minf(14.0, (from.y - MID.y) / maxf(0.02, -dir.y))
	r.visible = true
	(r.material_override as StandardMaterial3D).albedo_color = Color(1.0, 0.78, 0.36, 0.12 + 0.5 * k * k)
	r.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT).scaled_local(Vector3(1, 1, far)), from + dir * far * 0.5)

func _spend(b: Dictionary) -> void:
	b.erase("to")
	if b.has("ray") and is_instance_valid(b["ray"]):
		(b["ray"] as Node3D).visible = false
	b["s"] = "spent"
	(b["n"] as Node3D).visible = false

## What is about to land on him from outside her staff (the tests' player reads this, as a player reads the screen).
func threats() -> Array:
	var out := []
	for i in range(blades.size()):
		if blades[i]["s"] == "fly":
			out.append({"id": "blade%d" % i, "lead": maxf(0.0, ((blades[i]["n"] as Node3D).global_position.distance_to(g.player.global_position) - 0.95) / 21.0), "red": false})
	for b in bells:
		if not b["hit"]:
			out.append({"id": "bell", "lead": (Vector2(g.player.global_position.x - ring_at.x, g.player.global_position.z - ring_at.z).length() - float(b["r"])) / 8.0, "still": true})
	return out

# --- The bell ----------------------------------------------------------------------------------------
func _toll() -> void:
	ring_at = _feet()
	bells.append({"r": 0.3, "hit": false})
	if feel:
		bells[-1]["n"] = _floor_light(ring_at)
		g.combat.sfx("toll", ring_at + Vector3.UP, 5.0)
		g.combat.fx.burst("stone", ring_at + face * 0.4, Vector3.UP, 0.8)
		g.cam_shake = maxf(g.cam_shake, 0.3)
		return
	g.combat.fx.ring(ring_at + Vector3.UP * 0.15, 17.0, Color(GOLD, 1.0), 17.0 / 8.0)
	g.combat.fx.ring(ring_at + Vector3.UP * 1.0, 17.0, Color(GOLD, 0.5), 17.0 / 8.0)
	g.combat.fx.flash(ring_at + Vector3.UP * 2.0, GOLD, 5.0, 12.0)
	if g.has_method("play_chime"):
		g.play_chime(0.5)

func _tick_bells(delta: float) -> void:
	var v := Vector2(g.player.velocity.x, g.player.velocity.z).length()
	var busy: bool = v > 0.9 or g.dodge_time > 0.0 or not g.player.is_on_floor() or String(g.combat.atk) != ""
	still = 0.0 if busy else still + delta
	for i in range(bells.size() - 1, -1, -1):
		var b: Dictionary = bells[i]
		b["r"] = float(b["r"]) + 8.0 * delta
		if b.has("n") and is_instance_valid(b["n"]):
			_carry(b["n"], float(b["r"]))
		var rel: Vector3 = g.player.global_position - ring_at
		if not b["hit"] and float(b["r"]) >= Vector2(rel.x, rel.z).length():
			b["hit"] = true
			if still < 0.12:
				g.player_iframes = 0.0
				var res: String = g.boss_blow(24.0 * hit_scale, rel, {"ranged": true, "unblockable": true, "heavy": true})
				moved_hits += 1 if res == "hit" else 0
				event_log.append(["bell:" + res, "strike", state, t])
			else:
				unmoved += 1
				event_log.append(["bell:unmoved", "strike", state, t])
				g._add_floater(g.player.global_position + Vector3.UP * 2.0, "UNMOVED", Color("#ffe2a0"), 20)
				g.combat.duel.add(24.0)
		if bells.is_empty():      # standing through it broke her stance, and that silenced the bell
			return
		if float(b["r"]) > 17.0:
			bells.remove_at(i)

func on_event(ev: String) -> void:
	match ev:
		"fall_mark":
			var n: int = [1, 3, 4][phase - 1]
			var wait: float = 1.2 / (1.3 * speed_mul) / (1.1 if feel else 1.0)
			var v := Vector3(g.player.velocity.x, 0.0, g.player.velocity.z)
			for i in n:
				var p: Vector3 = g.player.global_position + v * 0.35 * i
				if i > 0 and v.length() < 1.0:
					p += Vector3(1, 0, 0).rotated(Vector3.UP, randf() * TAU) * randf_range(1.8, 3.0)
				_mark(Vector3(p.x, MID.y, p.z), wait + 0.24 * i)
		"wave_mark":
			waves.append({"o": _feet(), "d": face, "x": -1.0, "hit": false, "lane": _lane(_feet(), face) if not feel else lay(_feet() + face * 7.8, 2.0, 14.0, true, 1.35 / (1.7 * speed_mul * 1.1), false, atan2(-face.x, -face.z))})
		"lance_mark":
			if _fan_left() == 0:
				_open_fan()
			_loose([1, 2, 3][phase - 1])
		"fall":
			loosed = true
			g.combat.sfx("slam", _pos(), -4.0, 1.1)
			if not feel:
				g.combat.fx.ring(_feet() + face * 0.8, 1.6, Color(GOLD, 0.6), 0.25)
		"wave":
			loosed = true
			for w in waves:
				if float(w["x"]) < 0.0:
					w["x"] = 0.6
			g.combat.sfx("slam", _pos(), 0.0, 0.8)
			g.cam_shake = maxf(g.cam_shake, 0.35)
		"lance":
			loosed = true
		"f1_on", "f2_on", "l_on", "s1_on", "s2_on", "s3_on":
			g.combat.sfx("swing_heavy", _pos(), -5.0, 1.25)
		"f3_on", "a_on", "r_on", "p_on", "d_on", "s4_on":
			g.combat.sfx("swing_heavy", _pos(), -1.0, 1.0)
			if not feel:
				g.combat.fx.ring(_feet() + face * 1.2 + Vector3.UP * 0.1, 2.6, Color(GOLD, 0.6), 0.3)
		"bell":
			if state != "attack":      # each toll swings the staff again; only the first one begins the bell
				return
			tolls = 2 + randi() % 2
			toll_t = 0.35
			state = "tolling"
			t = 0.0
			if not feel:
				g._show_message("BE STILL")
			g.show_toast("\"Be still.\"", GOLD, 2.4)

func start(at: Dictionary) -> void:
	super.start(at)
	cuts = 0
	loosed = not at.has("spell")
	if caster and (at.has("spell") or String(at["id"]) == "bell"):
		return
	# While the staff is busy the light is not.
	if phase >= 2 and _fan_left() > 0 and String(at["id"]) in ["arc", "reap"]:
		_loose(1)

func fling() -> float: return 0.0 if yielding else 4.0      # she is moved, never thrown down
func drops() -> bool: return false
func throws_kael() -> bool: return true
func on_phase(n: int) -> void:
	var o := _feet()
	var f := face
	_free_hands_if()
	if n == 2:
		speed_mul = 1.08
		_open_fan()
		_say("\"Seven carried it before you. Let them look at you.\"")
	else:
		speed_mul = 1.15
		_open_fan()
		cds["bell"] = 0.0
		_say("\"Now the last thing. The hardest.\"")
	if feel:      # both of them in it, from the side: what leaves her is seen to reach him
		var d := clampf(_to_kael().length(), 2.5, 9.0)
		var rt := f.cross(Vector3.UP)
		var sd: float = g.combat.paired.open_side(o + f * d * 0.5 + Vector3.UP * 1.4, rt, 5.5, 1.0)
		var near_k: Vector3 = g.player.global_position
		g.combat.giant.shot(2.3, func(x: float): return o + f * (d * 0.35 + 0.6 * x) + rt * sd * (4.3 + d * 0.28) + Vector3.UP * lerpf(1.5, 1.8, x),
			func(_x: float): return (o + Vector3.UP * 1.5).lerp(g.player.global_position + Vector3.UP * 0.2, 0.34 + 0.22 * clampf(near_k.distance_to(g.player.global_position) / 6.0, 0.0, 1.0)), {"fov": 62.0, "in": 0.35, "out": 0.6})
		return
	g.combat.giant.shot(2.0, func(x: float): return o + f * lerpf(3.6, 2.8, x) + f.cross(Vector3.UP) * lerpf(3.2, 2.6, x) + Vector3.UP * lerpf(0.7, 1.2, x),
		func(_x: float): return o + Vector3.UP * 2.1, {"fov": 56.0, "in": 0.35, "out": 0.6})

func damage_scale() -> float:
	if feel and _wards():
		return 0.12
	return 0.0 if yielding or state in ["glide", "greet", "done"] else super.damage_scale()

func on_strike(info: Dictionary) -> void:
	if caster and state == "attack" and a.has("spell") and not loosed and not yielding:
		broken += 1
		_drop_spell()
		loosed = true
		var at := _pos() + Vector3.UP * 0.7
		g.combat.fx.burst("amber", at, info.get("dir", -face), 2.0)
		g.combat.sfx("parry", at, 0.0, 0.6)
		g._add_floater(_feet() + Vector3.UP * 2.5, "SPELL BROKEN", Color("#ffe2a0"), 20)
		g.combat.duel.add(26.0)
		hover = -0.02
		_flinch(info.get("dir", -face), true)
		flinch_len = 1.15
		if rig != null:
			rig.kick(info.get("dir", -face), 2.0)
		return
	if feel and _wards():
		_ward(info)
		return
	super.on_strike(info)
	cuts += 1
	if cuts >= 4 and state in ["chase", "recover"]:
		cuts = 0
		_glide()

## She is not there any more: a step the length of the hall's shadow, and the light where she stood.
var glide_to := Vector3.ZERO    # chosen once: chosen anew each tick she only trembled when she stood in the middle
func _glide() -> void:
	_stop_attack()
	state = "glide"
	t = 0.0
	if feel:      # she goes, and the light she goes in can be followed
		g.combat.sfx("glide", _pos(), 1.0)
		g.combat.fx.burst("amber", _pos(), Vector3.UP, 1.4)
		var side := face.cross(Vector3.UP)
		glide_to = (side * (1.2 if (MID - _feet()).dot(side) >= 0.0 else -1.2) - face * 0.7).normalized()
		_play("DxS1" if (MID - _feet()).dot(side) >= 0.0 else "DxS2", true, 2.4, 0.06)
		return
	g.combat.fx.shroud(_feet(), 1.0, 0.5, GOLD, 2.0)
	g.combat.sfx("swing_heavy", _pos(), -8.0, 2.2)
	_play("Glide", true, 1.2, 0.05)

## The game calls this in place of ending the fight the instant she is beaten.
func yield_now() -> void:
	if yielding:
		return
	yielding = true
	_stop_attack()
	_hush()
	_clear_spells()
	if feel:
		g.enemy_health = g.enemy_max_health * 0.3
		g.combat.duel.broken_t = 0.0
		if not g.combat.paired.on:      # else it follows from where that leaves them
			g.combat.paired.begin(yield_move(false), "kills")
		return
	for b in blades:
		_spend(b)
	state = "yield"
	t = 0.0
	g.enemy_health = g.enemy_max_health * 0.3
	g.combat.duel.broken_t = 0.0
	g.combat.lock_target = null
	_play("Yield", true, 1.0, 0.25)
	g.combat.slow_motion(0.4, 0.45)
	g.player_iframes = 4.0
	var o := _feet()
	var f := face
	g.combat.giant.shot(3.0, func(x: float): return o + f * lerpf(3.2, 2.6, x) + f.cross(Vector3.UP) * lerpf(1.4, 0.9, x) + Vector3.UP * lerpf(1.7, 1.2, x),
		func(x: float): return o + Vector3.UP * lerpf(1.7, 1.1, x), {"fov": 48.0, "in": 0.4, "out": 0.6})

func _to_chase(cool: float) -> void:
	var from := state
	super._to_chase(cool)
	if feel:
		_free_hands_if()
		if from != "chase":
			wards = 0 if randf() < 0.25 else 1 + randi() % 2
	if caster and from == "attack" and _to_kael().length() < 4.0 and randf() < [0.35, 0.6, 0.65][phase - 1]:
		keep_t = 1.3

func break_stance(secs: float) -> bool:
	_drop_spell()
	if yielding or state in ["greet", "glide"]:
		return false
	_hush()
	if not super.break_stance(secs):
		return false
	if feel:
		meet_t = 0.0
		steps.clear()
		_play("DxDie", true, 1.3, 0.16)
		g.combat.sfx("staff_ground", _feet() + face * 0.5, 1.0)
	return true

## However she was moved, she stays on her feet.
func thrown(dir: Vector3, k: float) -> void:
	super.thrown(dir, k)
	if feel and state == "thrown":
		_play("DxReel", true, 1.6, 0.08)

func update(delta: float) -> void:
	if dead:
		return
	_tick_blades(delta)
	if g.boss_ctl != self:
		return
	if feel:
		_tick_feel(delta)
	_tick_bells(delta)
	_tick_spells(delta)
	if caster and state == "attack" and a.has("spell") and not loosed:      # the light runs up the staff while she casts
		charge_t -= delta
		if feel and _hand >= 0:
			pass
		elif charge_t <= 0.0:
			charge_t = 0.09
			var h := skel.find_bone("hand_r")
			var hp: Vector3 = (skel.global_transform * skel.get_bone_global_pose(h)).origin if h >= 0 else _pos()
			g.combat.fx.burst("amber", hp + Vector3.UP * randf_range(0.0, 0.9), Vector3.UP, 0.35)
	if not yielding and g.player_health <= 1.01 and not g.player_dead and state != "mercy":
		# He is down. She waits for him.
		_stop_attack()
		_free_hands_if()
		falls += 1
		state = "mercy"
		t = 0.0
		_hush()
		_clear_spells()
		for b in blades:
			_spend(b)
		g.player_iframes = 3.4
		_play("Talk", true)
		_say("\"Up. Again.\"")
	if phase == 3 and not belled and state == "chase":
		belled = true
		for x in attacks():
			if x["id"] == "bell":
				start(x)
	super.update(delta)
	wheel_cd -= delta
	if state == "chase" and not yielding and wheel_cd <= 0.0 and cooldown > 0.12 and _to_kael().length() < 6.5 and not g.player_dead:
		wheel_cd = [3.4, 2.6, 2.2][phase - 1] * randf_range(0.8, 1.25)
		wheel_way = -wheel_way if randf() < 0.7 else wheel_way
		wheels += 1
		state = "wheel"
		t = 0.0
		_play("Walk" if not feel else "DxRun", true, 2.2 if not feel else 1.7, 0.08)
		g.combat.sfx("swing_heavy" if not feel else "glide", _pos(), -5.0, 1.5 if not feel else 1.2)
	hover = lerpf(hover, 0.0 if phase == 1 or yielding or state in ["stagger", "mercy"] else 0.28 + 0.06 * sin(t * 2.0), 1.0 - exp(-delta * 3.0))
	if feel:      # her feet are on the floor she keeps
		hover = 0.0
	model.position.y = -HALF + hover
	if phase >= 2 and not yielding:
		if _fan_left() == 0:
			regrow += delta
			if regrow > (9.0 if phase == 2 else 7.0) and state == "chase":
				regrow = 0.0
				_open_fan()
		elif state == "chase" and not caster:
			volley_t -= delta
			if volley_t <= 0.0:
				volley_t = randf_range(1.1, 1.9)
				_loose(1 if randf() < 0.65 else 2)

func tick_state(delta: float) -> bool:
	match state:
		"greet":
			if feel:
				_enter(delta)
				return true
			_turn(2.0, delta)
			_move(Vector3.ZERO, delta)
			if t > 2.6:
				_to_chase(0.4)
			return true
		"paired":
			return true
		"stagger":
			if feel:
				_tick_open()
			return false
		"glide":
			var away := MID - _feet()
			away.y = 0.0
			var side := face.cross(Vector3.UP) * (1.0 if away.dot(face.cross(Vector3.UP)) >= 0.0 else -1.0)
			var d := (side * 1.2 - face * 0.7 + away * 0.12).normalized()
			if feel:
				d = glide_to
			_move(d * (14.0 if feel else 11.0) * (1.0 - smoothstep(0.2, 0.42, t)), delta)
			_turn(9.0, delta)
			if t > 0.45:
				_to_chase(0.25)
			return true
		"wheel":      # round to his flank in one breath, never touching him, and straight into the next blow
			var k := _to_kael()
			var out := -k.normalized() if k.length() > 0.1 else -face
			var want: Vector3 = g.player.global_position + out.rotated(Vector3.UP, wheel_way * 0.55) * 3.0
			var go := Vector3(want.x - _feet().x, 0.0, want.z - _feet().z)
			_move(go.normalized() * 12.5 * (1.0 - smoothstep(0.26, 0.42, t)), delta)
			_turn(12.0, delta)
			shade_t -= delta
			if shade_t <= 0.0 and t < 0.34:
				shade_t = 0.07
				if not feel:
					g.combat.fx.flash(_pos() + Vector3.UP * 0.4, GOLD, 1.6, 3.5)
				g.combat.fx.burst("amber", _feet() + Vector3.UP * 0.9, -go.normalized() + Vector3.UP * 0.3, 0.7)
			if t > 0.44:
				_to_chase(0.05)
			return true
		"tolling":
			_turn(1.0, delta)
			_move(Vector3.ZERO, delta)
			toll_t -= delta
			if feel:
				_ring_staff()
			if toll_t <= 0.0:
				if tolls <= 0:
					_to_chase(1.1)
					return true
				tolls -= 1
				toll_t = randf_range(0.9, 1.7)      # never an even beat
				if not feel:
					_play("Bell", true, 1.5, 0.1)
				_toll()
			return true
		"mercy":
			_move(Vector3.ZERO, delta)
			if t > 1.0:
				g.player_health = minf(g.player_max_health * 0.6, g.player_health + g.player_max_health * 0.5 * delta)
				g.enemy_health = minf(g.enemy_max_health * [1.0, 0.77, 0.53][phase - 1], g.enemy_health + g.enemy_max_health * 0.06 * delta)
			if t > 2.6:
				_to_chase(1.0)
			return true
		"yield":
			_move(Vector3.ZERO, delta)
			if t > 2.9:
				state = "done"
				g._end_encounter(true)
			return true
		"done":
			return true
	return false

func _clear_spells() -> void:
	_drop_spell()
	for w in waves:
		if w.has("front") and not w.has("broke"):
			Light.let_out(w["front"])
		if is_instance_valid(w["lane"]):
			(w["lane"] as Node).queue_free()
	waves.clear()

func free_fx() -> void:
	super.free_fx()
	_hush()
	_clear_spells()
	if orb != null and is_instance_valid(orb):
		orb.queue_free()
	for x in [glow, key, card]:
		if x != null and is_instance_valid(x):
			x.queue_free()
	if is_instance_valid(loose):
		loose.queue_free()
	if feel and g.combat.finisher != null and not g.combat.paired.on:
		g.combat.finisher._loud()
	for b in blades:
		if b.has("ray") and is_instance_valid(b["ray"]):
			(b["ray"] as Node).queue_free()
	g.combat.giant.stop()
	for b in blades:
		if is_instance_valid(b["n"]):
			(b["n"] as Node).queue_free()
	blades.clear()
	bells.clear()

# ================================================================================================
# How it feels (feel.gd, boss_scene.gd): light with a body to it, a staff that turns a blade, and the end
# ================================================================================================
const BUTT := 1.36             # metres of the staff below her hand
var wards := 1                 # how many cuts the staff will still turn
var warded := 0
var glow                       # the light she leaves where she has moved
var from_knee := false
var stood := 0.0               # how high the staff is lifted before it rings the floor

func _key_wants() -> float: return 1.5 if state == "greet" else 1.1 if state == "paired" else 0.8
func _own_cue() -> float:      # what she is making gathers at the head of the staff
	if state != "attack" or not a.has("spell") or loosed or _hand < 0:
		return 0.0
	var x := skel.global_transform * _drawn(_hand)
	edge.set_shader_parameter("a", x * (_tip * 0.6))
	edge.set_shader_parameter("b", x * _tip)
	edge.set_shader_parameter("hot", Feel.DODGE_COL if String(a["id"]) == "wave" else Feel.PARRY_COL)
	return smoothstep(0.05, 0.45, t)

func _free_hands_if() -> void:
	if feel and own_blade:
		_free_hands()

# --- Light ----------------------------------------------------------------------------------------------
static var _lathe: ArrayMesh
static func _lathe_mesh() -> ArrayMesh:
	if _lathe != null:
		return _lathe
	var prof := [[-0.10, 0.004], [-0.04, 0.020], [0.0, 0.026], [0.26, 0.022], [0.31, 0.050], [0.42, 0.044], [0.60, 0.026], [0.80, 0.003]]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in prof.size() - 1:
		for s in 10:
			var q := []
			for c in [[i, s], [i + 1, s + 1], [i + 1, s], [i, s], [i, s + 1], [i + 1, s + 1]]:
				var an: float = TAU * float(c[1]) / 10.0
				var y: float = prof[c[0]][0]
				var r: float = prof[c[0]][1]
				st.set_normal(Vector3(cos(an), 0.0, sin(an)))
				st.set_uv(Vector2(float(c[1]) / 10.0, (y + 0.10) / 0.90))
				st.add_vertex(Vector3(cos(an) * r, y, sin(an) * r))
	_lathe = st.commit()
	return _lathe

func _light_blade() -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = _lathe_mesh()
	var m := ShaderMaterial.new()
	m.shader = preload("res://assets/shaders/fx_lightblade.gdshader")
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_to_group("fight_piece")
	return n

## How bright each blade burns: banked in the first part, full in the rest, nearly out when she is beaten back.
func _burn(b: Dictionary, delta: float) -> void:
	var want := 0.0
	match String(b["s"]):
		"rest": want = 0.42
		"fan": want = 0.85
		"aim": want = 1.0 + 0.5 * smoothstep(0.0, 1.0, float(b["t"]) / maxf(0.1, float(b["aim"])))
		"fly", "back": want = 1.4
	if b["s"] in ["rest", "fan"]:
		if state in ["stagger", "flinch", "mercy", "paired", "thrown"]:
			want *= 0.16
		elif state == "tolling":
			want *= 1.0 + 0.5 * stood
	b["k"] = move_toward(float(b["k"]), want, delta * (2.6 if want < float(b["k"]) else 3.6))
	((b["n"] as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("power", b["k"])

## The light that is going to come down: it hangs over its place, and falls point first.
func _spear(p: Vector3, secs: float) -> Node3D:
	var n := _light_blade()
	g.world_root.add_child(n)
	var m := n.material_override as ShaderMaterial
	m.set_shader_parameter("power", 0.0)
	n.global_transform = Transform3D(Basis.from_euler(Vector3(PI, randf() * TAU, 0.0)).scaled(Vector3.ONE * 2.0), p + Vector3.UP * 5.2)
	var tw: Tween = n.create_tween()
	tw.tween_method(func(k: float): m.set_shader_parameter("power", k), 0.0, 1.1, maxf(0.05, secs - 0.16))
	tw.tween_property(n, "global_position", p + Vector3.UP * 1.35, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_interval(0.25)
	tw.tween_method(func(k: float): m.set_shader_parameter("power", k), 1.1, 0.0, 0.35)
	tw.tween_callback(n.queue_free)
	return n

## Light coming up through the floor along its way.
func _erupt(p: Vector3, d: Vector3) -> void:
	var n := _light_blade()
	g.world_root.add_child(n)
	var m := n.material_override as ShaderMaterial
	var up := (Vector3.UP + d * 0.55 + Vector3(randf_range(-0.2, 0.2), 0.0, randf_range(-0.2, 0.2))).normalized()
	_point(n, up, 1.0)
	n.scale = Vector3(1.9, 1.7, 1.9)
	n.global_position = p - up * 1.4
	m.set_shader_parameter("power", 1.1)
	var tw: Tween = n.create_tween()
	tw.tween_property(n, "global_position", p, 0.08).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(k: float): m.set_shader_parameter("power", k), 1.1, 0.0, 0.36)
	tw.tween_callback(n.queue_free)

func _floor_light(p: Vector3) -> Node3D:
	var n := MeshInstance3D.new()
	var bx := BoxMesh.new()
	bx.size = Vector3(40.0, 1.2, 40.0)
	n.mesh = bx
	var m := ShaderMaterial.new()
	m.shader = preload("res://assets/shaders/fx_toll.gdshader")
	m.set_shader_parameter("cracks", 1.0 if OS.get_cmdline_user_args().has("--old-tells") else 0.0)
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_to_group("fight_piece")
	g.world_root.add_child(n)
	n.global_position = p
	return n

func _carry(n: Node3D, r: float) -> void:
	var m := (n as MeshInstance3D).material_override as ShaderMaterial
	m.set_shader_parameter("r", r)
	m.set_shader_parameter("power", 1.15 * (1.0 - smoothstep(13.0, 17.0, r)))
	if r > 16.9:
		n.queue_free()

## The bell stops: what it has sent out goes with it.
func _hush() -> void:
	for b in bells:
		if b.has("n") and is_instance_valid(b["n"]):
			var n: Node3D = b["n"]
			var m := (n as MeshInstance3D).material_override as ShaderMaterial
			var tw: Tween = n.create_tween()
			tw.tween_method(func(k: float): m.set_shader_parameter("power", k), 1.0, 0.0, 0.3)
			tw.tween_callback(n.queue_free)
	bells.clear()

func _tick_feel(delta: float) -> void:
	if speared:      # she stands like one who has stood here a long time, and keeps both hands on it
		var own_moves: bool = state in ["greet", "roar", "tolling", "mercy"]
		pose.tall = 0.0 if state in ["paired", "stagger", "yield", "done", "thrown"] else 1.0 if own_moves else 0.8 if state == "attack" else 0.6 if walking else 1.0
		pose.both = 1.0 if state in ["chase", "recover", "wheel", "glide"] or state == "attack" and not a.has("spell") and String(a.get("id", "")) != "bell" else 0.0
	_light_them(delta)
	_gather(delta)
	if glow != null and is_instance_valid(glow):
		glow.active = state == "glide" and t < 0.44 or state == "wheel" and t < 0.36
		if glow.points.is_empty():
			glow._travel = 0.0
		if glow.active or not glow.points.is_empty():
			glow.push(_feet() + Vector3.UP * 0.35, _feet() + Vector3.UP * 2.1)
		glow.tick(delta)
	if g.combat.lock_target == null and _lost_t > 0.0 and state in ["chase", "attack"]:      # she moved, not he: his eye follows her
		g.combat.lock_target = g.combat._legacy
	_lost_t = 0.6 if state in ["glide", "wheel"] and g.combat.lock_target != null else _lost_t - delta
	if state == "roar":
		_vow()
	if meet_t > 0.0:
		meet_t -= delta
		pose.grip("hand.R", meet_p - meet_d * 0.34, 1.0, 18.0)
		pose.grip("hand.L", meet_p + meet_d * 0.34, 1.0, 18.0)
		if meet_t <= 0.0:
			pose.let_go("", 6.0)
	if own_blade and state in ["chase", "attack", "recover", "flinch"]:
		_free_hands()
## What she is about to throw grows at the head of the glaive, and is gone from there when it leaves it.
var orb: MeshInstance3D
var orb_k := 0.0
var mote_t := 0.0
func _gather(delta: float) -> void:
	var casting: bool = state == "attack" and a.has("spell") and not loosed
	var calling: bool = state == "roar" and t < 0.68
	var cols: Array = Light.RED if casting and String(a["id"]) == "wave" else Light.GOLD
	if not casting and not calling:
		if orb != null and is_instance_valid(orb):
			if orb_k > 0.35:
				Light.burst(g, orb.global_position, 0.9 + orb_k, 0.22, Light.RED if orb.has_meta("red") else Light.GOLD)
			orb.queue_free()
		orb = null
		orb_k = 0.0
		return
	if _hand < 0:
		return
	var at: Vector3 = (skel.global_transform * _drawn(_hand)) * (_tip * 0.82)
	if orb == null or not is_instance_valid(orb):
		orb = Light.gather(g, cols)
		if cols == Light.RED:
			orb.set_meta("red", true)
	orb_k = move_toward(orb_k, 1.0, delta * 1.5)
	orb.global_position = at
	orb.scale = Vector3.ONE * (0.15 + 0.75 * orb_k + 0.05 * sin(t * 31.0))
	Light.power(orb, 0.7 + 1.1 * orb_k)
	(orb.get_meta("light") as OmniLight3D).light_energy = 4.0 * orb_k
	mote_t -= delta
	if mote_t <= 0.0:
		mote_t = 0.045
		Light.draw_in(g, at, cols)

## Her light goes out from where the glaive struck the stone; he is thrown when it gets to him (clash.gd).
func throw_delay() -> float:
	if not feel:
		return 0.0
	if _once("outward"):
		var o := _feet() + face * 0.44 + Vector3.UP * 0.3
		Light.burst(g, o, 11.0, 0.55, Light.GOLD, 1.2)
		Light.burst(g, o, 6.0, 0.40, Light.GOLD, 1.5)
		g.combat.sfx("toll", o, 2.0, 1.3)
	return clampf(_to_kael().length() / 24.0, 0.03, 0.4)
func thrown_by_light() -> void:
	var k: Vector3 = g.player.global_position
	Light.burst(g, k, 2.2, 0.3, Light.GOLD, 2.0)
	g.combat.fx.burst("amber", k, _to_kael().normalized(), 2.0)
var _lost_t := 0.0
var _vowed := 1

## Between two trials she lifts the staff, looks at him, and sets it down on the stone.
func _vow() -> void:
	if _vowed != phase:
		_vowed = phase
		steps.erase("vow")
		steps.erase("outward")
		meet_t = 0.0
		_play("Idle", true, 1.0, 0.25)
	var up := smoothstep(0.05, 0.45, t) * (1.0 - smoothstep(0.58, 0.70, t))
	_plant(BUTT + 0.42 * up, 0.34, 0.44, true)
	pose.lean = Vector3(5.0 * up - 6.0 * smoothstep(0.58, 0.72, t) * (1.0 - smoothstep(0.9, 1.5, t)), 0, 0)
	fb.turn("head", Vector3(5, 0, 0), 9.0)
	if t > 0.68 and _once("vow"):
		g.combat.sfx("staff_ground", _feet() + face * 0.44, 5.0)
		g.combat.fx.burst("stone", _feet() + face * 0.44, Vector3.UP, 1.0)
		g.combat.fx.crack(_feet() + face * 0.44, 0.9, GOLD)

# --- The staff ------------------------------------------------------------------------------------------
func _wards() -> bool:
	return feel and wards > 0 and state == "chase" and not yielding and _to_kael().length() > 0.1 and face.dot(_to_kael().normalized()) > 0.35
func guards() -> bool: return _wards()

## A cut is met on the shaft, between her hands. A heavy one goes through it: her arms are thrown wide.
func _ward(info: Dictionary) -> void:
	var heavy := String(info.get("str", "")) == "heavy"
	warded += 1
	wards -= 1
	cuts = 0
	var c = g.combat
	var kb: Vector3 = (c._tip() - c._hilt()).normalized()
	var p := _meet_cut(heavy)
	meet_d = kb.cross(face)
	meet_d = (meet_d if meet_d.y >= 0.0 else -meet_d).normalized() if meet_d.length() > 0.3 else (Vector3.UP + face.cross(Vector3.UP) * 0.6).normalized()
	meet_t = 0.34
	c.fx.burst("metal", p, -face + Vector3.UP * 0.6, 1.8 if heavy else 1.1)
	c.fx.burst("amber", p, -face, 0.5)
	c.sfx("staff_ward", p, 3.0 if heavy else 1.0, randf_range(0.92, 1.08))
	c.hitstop(0.10 if heavy else 0.05)
	g.cam_shake = maxf(g.cam_shake, 0.24 if heavy else 0.1)
	c.duel.add(20.0 if heavy else 5.0)
	if heavy:
		wards = 0
		meet_t = 0.10
		_flinch(info.get("dir", -face), true)
		fb.fling_v += 7.0
		return
	g.push_vel += face * 2.0
	knocked(0.4)
	if wards > 0:
		shaken = 0.30
		return
	c._end_attack()      # the last of them she turns over, and answers
	c.buffered = ""
	g.push_vel += face * 2.6
	if randf() < 0.3:
		_glide()
		return
	for x in attacks():
		if x["id"] == ("arc" if randf() < 0.45 else "draw" if speared else "form"):
			start(x)
			return

## The staff stood on the floor: her hand `h` metres up it, so far to her right and in front.
func _plant(h: float, side := 0.34, fwd := 0.42, two := false, w := 1.0, lean_ := 0.0) -> void:
	var r := face.cross(Vector3.UP)
	var p := _feet() + r * side + face * fwd + Vector3.UP * h
	own_blade = true
	pose.grip("hand.R", p, w)
	pose.blade = (Vector3.UP + face * lean_).normalized()
	pose.blade_w = w
	if two:
		pose.grip("hand.L", p + pose.blade * 0.26 - r * 0.03, w)

## Before each stroke of the bell the staff goes up; then it comes down.
func _ring_staff() -> void:
	_play("Idle", false, 1.0, 0.25)
	var up := smoothstep(0.62, 0.16, toll_t) if tolls > 0 and toll_t > 0.05 else 0.0
	stood = up if up > 0.0 else move_toward(stood, 0.0, 0.34)
	_plant(BUTT + 0.36 * stood, 0.30, 0.46, true)
	pose.lean = Vector3(-9.0 * (1.0 - stood) + 5.0 * stood, 0, 0)
	fb.turn("head", Vector3(12.0 * stood - 6.0, 0, 0), 8.0)

## Her strength is gone from her knees: she hangs on the staff with both hands.
func _tick_open() -> void:
	if ap.current_animation == "DxDie" and ap.current_animation_position > 0.95:
		_scrub("DxDie", 0.97)
	var b := sin(t * 4.6)
	_plant(1.30 + 0.012 * b, 0.10, 0.50, true, _ease(0.10, 0.42, t), -0.16)
	pose.lean = Vector3(-17.0 + 2.5 * b, 0, 0)
	pose.hips = Vector3(0, -0.24 + 0.014 * b, 0.06)
	fb.turn("head", Vector3(-24 + 5 * b, 9 * sin(t * 1.6), 0), 5.0)
	if _once("b%d" % int(t / 1.3)):
		g.combat.sfx("ilyra_breath", fb.at("head"), 0.0)

# --- The way in -------------------------------------------------------------------------------------------
const IN := {"lift": 0.8, "sweep": 1.45, "plant": 3.05, "card": 3.0, "end": 4.6}
func _enter(_delta: float) -> void:
	var c = g.combat
	g.motion_lock = true
	g.enemy.velocity = Vector3.ZERO
	if _once("floor"):      # she was put down a little under the stone she stands on, and nothing moves her until the fight begins
		var fl: Vector3 = fb.on_floor(g, _feet() + Vector3.UP * 0.9)
		if absf(fl.y - _feet().y) < 0.9:
			g.enemy.global_position.y = fl.y + HALF + 0.01
	var o := _feet()
	if _once("start"):
		c.finisher._quiet()
		_say("\"Then show me. Not the sword. The hand that holds it.\"")
		face = _to_kael().normalized() if _to_kael().length() > 0.5 else Vector3.BACK
		var f := face
		var r := f.cross(Vector3.UP)
		g.player.rotation.y = atan2(f.x, f.z)
		g.camera_yaw = g.player.rotation.y
		c.giant.shot(IN["end"] + 0.6, func(_x: float) -> Vector3:
				var u := smoothstep(0.0, IN["sweep"], t)
				var v := smoothstep(IN["sweep"], IN["end"], t)
				return o + f * (lerpf(3.0, 4.3, u) - 0.2 * v) - r * (lerpf(1.1, 1.5, u) - 0.5 * v) + Vector3.UP * (lerpf(1.7, 0.75, u) + 0.35 * v),
			func(_x: float) -> Vector3: return o + Vector3.UP * lerpf(1.95, 1.45, smoothstep(0.3, IN["sweep"], t)),
			{"fov": 46.0, "in": 0.01, "out": 0.9})
		fb.turn("head", Vector3(-26, 0, 0), 40.0)
	var skip: bool = t > 0.5 and (Input.is_key_pressed(KEY_ESCAPE) or Input.is_key_pressed(KEY_F) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))
	if skip:
		t = IN["end"]
	if t < IN["sweep"]:
		_plant(BUTT, 0.36, 0.34)
	if t > IN["lift"] and _once("lift"):      # stone, until she is not
		fb.turn("head", Vector3(4, 0, 0), 4.0)
		c.sfx("ilyra_breath", fb.at("head"), 2.0)
		c.fx.burst("dust", fb.at("chest"), Vector3.UP, 0.8)
		c.fx.burst("dust", fb.at("hand.R"), Vector3.DOWN, 0.6)
	if t > IN["sweep"] and _once("sweep") and not skip:
		_free_hands()
		_play("Form" if not speared else "FxSlash", true, 1.15 if not speared else 0.9, 0.22)
		ap.seek(0.72 if not speared else 0.30, true)
		c.sfx("ilyra_effort", fb.at("head"), 2.0)
	if t > IN["sweep"] + 0.5 and _once("whoosh") and not skip:
		c.sfx("swing_heavy", _pos(), 2.0, 0.85)
		c.fx.burst("dust", _feet() + face * 1.2, face, 1.6)
	if trail != null:
		trail.active = t > IN["sweep"] + 0.4 and t < IN["sweep"] + 0.95
	if t > IN["plant"] - 0.45 and _once("back") and not skip:
		_play("Idle", true, 1.0, 0.35)
	if t > IN["plant"] - 0.40 and not skip:
		var d := smoothstep(IN["plant"] - 0.10, IN["plant"], t)
		_plant(BUTT + 0.30 * (1.0 - d), 0.34, 0.42)
	if t > IN["plant"] and _once("plant"):
		c.sfx("staff_ground", _feet() + face * 0.4, 5.0)
		c.fx.burst("stone", _feet() + face * 0.42, Vector3.UP, 1.0)
		c.fx.crack(_feet() + face * 0.42, 0.9, GOLD)
		g.cam_shake = maxf(g.cam_shake, 0.3)
		for i in blades.size():
			blades[i]["s"] = "spent"
	if t > IN["plant"]:      # one for each of the Seven
		for i in blades.size():
			if t > IN["plant"] + 0.10 + 0.09 * i and _once("light%d" % i):
				_kindle(i)
	if t > IN["card"] and not skip and _once("card"):
		_card("GUARDIAN ILYRA")
	if t >= IN["end"]:
		if skip:
			c.giant.release()
			_play("Idle", true, 1.0, 0.1)
		if is_instance_valid(card):
			var tw := card.create_tween()
			tw.tween_property(card, "modulate:a", 0.0, 0.5)
			tw.tween_callback(card.queue_free)
		g.motion_lock = false
		c.finisher._loud()
		_free_hands()
		fb.slack()
		_to_chase(0.5)
		wards = 2
		if music == null:
			music = preload("res://scripts/combat/boss_music.gd").make(g, "ilyra")
			music.phase(1)

func _kindle(i: int) -> void:
	var b: Dictionary = blades[i]
	b["s"] = "rest"
	b["k"] = 1.5
	var n: Node3D = b["n"]
	n.visible = true
	n.global_transform = _fan(i)
	n.scale = Vector3.ONE * 0.05
	g.combat.sfx("kindle", n.global_position, -2.0, 0.9 + 0.07 * i)

# --- Two bodies -------------------------------------------------------------------------------------------
func _enter_pair() -> void:
	_stop_attack()
	_free_hands()
	_drop_spell()
	state = "paired"
	t = 0.0
	meet_t = 0.0
	own_blade = true
	steps.clear()
	g.combat.trail.points.clear()
	if trail != null:
		trail.points.clear()
	if music != null:
		music.duck = 1.0

func _put(p: Vector3) -> void:
	g.enemy.global_position = Vector3(p.x, _base + HALF, p.z)
var _base := 0.0

## Holding the staff, wherever the scene has it: her hands go to it.
func _hands_on(p: Vector3, d: Vector3, right_at: float, left_at: float, w := 1.0) -> void:
	_arm(false)
	_sword_at(p, d)
	pose.blade_w = 0.0
	pose.grip("hand.R", p + d * right_at, w, 14.0)
	pose.grip("hand.L", p + d * left_at, w, 14.0)

## One knee down and the other foot in front of it.
func _on_knee(k: float, fw: Vector3, rt: Vector3) -> void:
	_scrub("DxDie", lerpf(1.10, 2.25, k), 0.16)
	pose.planted = false
	pose.grip("foot.L", _feet() + fw * 0.34 - rt * 0.17 + Vector3.UP * pose.ankle, _ease(0.35, 0.9, k), 9.0)

## She heaves the staff off the floor and drives it at him. He lets it go past his ribs and has it under his hand; hauls
## her onto her toes with it; turns it over between them, and leans on it until her knee is on the stone. His edge comes
## to her throat, and stops there.
func grab_move() -> Dictionary:
	_enter_pair()
	var c = g.combat
	var from: Vector3 = g.player.global_position + Vector3.DOWN * 0.9
	var o := _feet()
	_base = o.y
	var f0 := face
	var fw := _to_kael().normalized()
	var rt := fw.cross(Vector3.UP)
	var s: float = c.paired.open_side(o + fw * 0.7 + Vector3.UP * 1.4, rt, 3.6, 1.0)
	var gap0 := from.distance_to(o)
	var r := clampf(absf(gap0 - 2.15) / 5.5, 0.30, 0.55)
	var T := {"catch": r + 0.20, "pull": r + 0.72, "turn": r + 1.12, "knee": r + 1.72, "neck": r + 2.15, "off": r + 2.95, "end": r + 3.35}
	var her := func(x: float) -> float: return Body.path([[0.0, Vector3.ZERO], [r, Vector3(-0.08, 0, 0)], [T["catch"], Vector3(0.30, 0, 0)], [T["pull"] - 0.12, Vector3(0.30, 0, 0)], [T["pull"], Vector3(0.62, 0, 0)], [T["turn"], Vector3(0.52, 0, 0)], [T["knee"], Vector3(0.34, 0, 0)], [T["end"], Vector3(0.34, 0, 0)]], x).x
	var his := func(x: float) -> float: return Body.path([[0.0, Vector3(gap0, 0, 0)], [r, Vector3(2.22, 0, 0)], [T["catch"], Vector3(2.16, 0, 0)], [T["pull"] - 0.12, Vector3(2.30, 0, 0)], [T["pull"], Vector3(1.90, 0, 0)], [T["turn"], Vector3(1.42, 0, 0)], [T["knee"], Vector3(1.24, 0, 0)], [T["off"], Vector3(1.24, 0, 0)], [T["end"], Vector3(1.75, 0, 0)]], x).x
	# Where the staff is: the point her right hand had it by, and the way its head lies.
	var where := func(x: float) -> Vector3:
		var h: float = her.call(x)
		return Body.path([[0.0, o + rt * 0.10 + fw * 0.50 + Vector3.UP * BUTT], [r - 0.06, o + rt * 0.36 - fw * 0.22 + Vector3.UP * 1.30],
			[T["catch"], o + rt * 0.36 + fw * (0.42 + h) + Vector3.UP * 1.26], [T["pull"] - 0.12, o + rt * 0.36 + fw * (0.42 + h) + Vector3.UP * 1.26],
			[T["pull"], o + rt * 0.34 + fw * (0.36 + h) + Vector3.UP * 1.30], [T["turn"], o + rt * 0.36 + fw * (0.44 + h) + Vector3.UP * 1.62],
			[T["knee"], o + rt * 0.34 + fw * (0.46 + h) + Vector3.UP * 1.18], [T["end"], o + rt * 0.34 + fw * (0.46 + h) + Vector3.UP * 1.20]], x)
	var way := func(x: float) -> Vector3:
		var a0 := (Vector3.UP - fw * 0.16).normalized()
		var a1 := (fw - rt * 0.02 - Vector3.UP * 0.02).normalized()
		var a2 := (Vector3.UP * 0.9 + fw * 0.45 - rt * 0.45).normalized()
		var a3 := (-rt + Vector3.UP * 0.10).normalized()
		var d := a0.slerp(a1, _ease(0.02, r - 0.04, x))
		if x > T["pull"]:
			var k := _ease(T["pull"], T["turn"] + 0.10, x)
			d = a1.slerp(a2, k * 2.0) if k < 0.5 else a2.slerp(a3, k * 2.0 - 1.0)
		return d
	var catch_ := func(x: float) -> Vector3:      # his hand on the shaft
		var along := lerpf(1.56, 1.05, _ease(T["pull"] - 0.05, T["pull"] + 0.12, x))
		along = lerpf(along, 0.30, _ease(T["pull"] + 0.08, T["turn"], x))
		return (where.call(x) as Vector3) + (way.call(x) as Vector3) * along
	return {"secs": T["end"], "in": 0.3, "out": 0.7,
		"feet": func(x: float) -> Transform3D:
			face = f0.slerp(fw, _ease(0.0, r * 0.7, x)).normalized() if f0.dot(fw) > -0.95 else fw
			_put(o + fw * (her.call(x) as float))
			_grab_body(x, T, fw, rt, where.call(x), way.call(x), r)
			if x < r:
				return Body.stand(from.lerp(o + fw * 2.22, _ease(0.0, r, x)), -fw, -fw)
			return Body.stand(o + fw * (his.call(x) as float) - rt * 0.10 * (1.0 - _ease(T["pull"], T["turn"], x)), -fw, -fw),
		"body": func(x: float) -> Array:
			if x < r - 0.05:
				return ["pair_run", "guard", "Sprint_Loop", fposmod(x, 0.66), 1.0]
			if x > T["pull"] and x < T["turn"]:
				return ["pair_step", "guard", "Walk_Loop", 0.02 + 0.5 * _ease(T["pull"], T["turn"], x), 1.0]
			return ["pair_stand", "guard", "Walk_Loop", 0.02, 1.0],
		"limbs": func(x: float) -> Dictionary:
			var out := {}
			if x > r - 0.06 and x < T["end"]:
				out = {"hand_l": catch_.call(x), "w": _ease(r - 0.06, T["catch"], x) * (1.0 - _ease(T["off"], T["off"] + 0.2, x))}
				if x > T["neck"] - 0.35:      # the edge, laid beside her throat
					var n: Vector3 = fb.at("neck") - rt * 0.17 + Vector3.UP * 0.02
					var away := _ease(T["neck"] - 0.35, T["neck"], x)
					var dir := (-fw * 0.93 + rt * 0.16 + Vector3.UP * 0.12).normalized()
					var chest_k := g.player.global_position as Vector3
					var up_ := chest_k + Vector3.UP * 0.75 - rt * 0.55 + fw * 0.05
					out["hand_r"] = up_.lerp(n - dir * 0.62, away)
					out["blade"] = (Vector3.UP * 0.5 - rt * 0.6 - fw * 0.3).normalized().slerp(dir, away)
			return out,
		"tilt": func(x: float) -> Quaternion:
			var lean_ := -0.16 * _ease(T["catch"], T["pull"] - 0.1, x) * (1.0 - _ease(T["pull"], T["turn"], x)) + 0.30 * _ease(T["turn"], T["knee"], x) * (1.0 - 0.7 * _ease(T["knee"] + 0.1, T["neck"], x)) * (1.0 - _ease(T["off"], T["end"], x))
			return Quaternion(Vector3.RIGHT, lean_),
		"beats": [
			[maxf(0.02, r - 0.16), func():
				c.sfx("ilyra_effort", fb.at("head"), 3.0)
				c.sfx("swing_heavy", _pos(), 0.0, 1.15)],
			[T["catch"], func():
				c.weigh("parry", -fw)
				c.sfx("staff_catch", catch_.call(T["catch"]), 5.0)
				c.fx.burst("dust", catch_.call(T["catch"]), -fw, 0.9)
				c.fx.burst("amber", catch_.call(T["catch"]), Vector3.UP, 0.7)],
			[T["pull"] - 0.10, func(): c.sfx("kael_effort", g.player.global_position, 2.0, 0.9)],
			[T["pull"], func():
				c.weigh("light", fw)
				c.sfx("ilyra_pain", fb.at("head"), 1.0)],
			[T["turn"], func(): c.sfx("staff_ward", where.call(T["turn"]), 0.0, 0.8)],
			[T["knee"], func():
				biting = true
				c.finisher.bare = true
				c.duel._finishing_blow()
				c.finisher.bare = false
				biting = false
				c.sfx("staff_ground", _feet(), 5.0, 0.8)
				c.sfx("body_fall", _feet(), 0.0, 1.2)
				c.sfx("ilyra_pain", fb.at("head"), 3.0, 0.9)
				c.fx.burst("dust", _feet() + fw * 0.2, Vector3.UP, 1.8)
				c.fx.burst("stone", _feet() - rt * 0.1, Vector3.UP, 0.9)],
			[T["neck"], func():
				c.sfx("sword_draw", fb.at("neck"), -2.0, 1.2)
				c.sfx("ilyra_breath", fb.at("head"), 3.0)]],
		"eye": func(x: float) -> Vector3:
			var u := _ease(T["turn"], T["neck"], x)
			return o + rt * s * (3.35 - 0.75 * u) + fw * (1.35 + 0.75 * u) + Vector3.UP * lerpf(1.55, 1.25, u),
		"look": func(x: float) -> Vector3: return o + fw * lerpf(1.05, 0.85, _ease(T["catch"], T["knee"], x)) + Vector3.UP * lerpf(1.28, 1.08, _ease(T["turn"], T["knee"], x)),
		"fov": func(x: float) -> float: return 50.0 - 6.0 * _ease(T["knee"], T["neck"], x),
		"done": func():
			if yielding:      # that was the last of it
				c.paired.begin(yield_move(true), "kills")
				return
			if music != null:
				music.duck = 0.0
			_arm(true)
			_free_hands()
			if state != "paired":
				return
			c.duel.broken_t = 0.0
			_glide()}      # and she is out from under it
var biting := false

func _grab_body(x: float, T: Dictionary, fw: Vector3, rt: Vector3, p: Vector3, d: Vector3, r: float) -> void:
	pose.rate = 14.0
	pose.planted = false
	_hands_on(p, d, 0.0, lerpf(0.26, 0.62, _ease(0.05, r, x)))
	if x < T["catch"]:
		_scrub("DxIdle", 0.2, 0.12)
		var k := _ease(r - 0.06, T["catch"], x)
		pose.lean = Vector3(lerpf(4.0, -17.0, k), 0, 0)
		pose.hips = Vector3(0, -0.10 - 0.08 * k, -0.18 * k)
		if _once("up"):
			fb.turn("head", Vector3(6, 0, 0), 14.0)
	elif x < T["turn"]:
		_scrub("DxIdle", 0.2, 0.12)
		pose.lean = Vector3(-20, 0, 0) if x < T["pull"] + 0.1 else Vector3(2, 0, 0)
		pose.hips = Vector3(0, -0.12, -0.10)
		if x > T["pull"] and _once("pull"):
			fb.turn("head", Vector3(16, 0, 0), 20.0)
	else:
		_on_knee(_ease(T["turn"], T["knee"], x), fw, rt)
		pose.lean = Vector3(lerpf(4.0, 9.0, _ease(T["turn"], T["knee"], x)), 0, 0)
		pose.hips = Vector3.ZERO
		if _once("down"):
			fb.turn("head", Vector3(-10, 8, 0), 12.0)
		if x > T["neck"] - 0.1 and _once("chin"):      # her chin comes up off the edge
			fb.turn("head", Vector3(20, -6, 0), 7.0)

# --- The end of the trial ------------------------------------------------------------------------------------
## Nobody dies here. She stands the staff in front of her and goes down on one knee behind it; the seven lights go out,
## one after another. She breathes. Kael comes to her with the sword still in his hand, and lowers it, and puts it away.
## She looks up. He gives her his hand.
func yield_move(knee: bool) -> Dictionary:
	from_knee = knee
	_enter_pair()
	var c = g.combat
	c.lock_target = null
	var from: Vector3 = g.player.global_position + Vector3.DOWN * 0.9
	var o := _feet()
	_base = o.y
	var f0 := face
	var fw := _to_kael().normalized() if _to_kael().length() > 0.3 else face
	var rt := fw.cross(Vector3.UP)
	var s: float = c.paired.open_side(o + fw * 0.7 + Vector3.UP * 1.4, rt, 3.6, 1.0)
	var gap0 := from.distance_to(o)
	var k0 := 0.0 if knee else 1.1
	var walk := clampf(absf(gap0 - 1.85) / 1.7, 0.5, 2.6)
	var there := maxf(k0 + 0.9 + walk, 2.4)
	var T := {"plant": 0.55, "knee": maxf(0.6, k0 + 0.1), "go": there - walk, "there": there, "sheath": there + 0.45, "look": there + 1.15, "hand": there + 2.0, "clasp": there + 2.65, "rise": there + 3.9, "part": there + 4.3, "end": there + 5.2}
	var foot := o + fw * 0.44 + rt * 0.27      # where the staff stands
	var p0: Vector3 = loose.global_position if knee and loose != null else _hand_at()
	var d0: Vector3 = (loose.global_basis * _tip).normalized() if knee and loose != null else (skel.global_basis * _drawn(_hand).basis * _tip).normalized()
	var p1 := foot + Vector3.UP * BUTT
	var his := func(x: float) -> float: return Body.path([[T["go"], Vector3(gap0, 0, 0)], [T["there"], Vector3(1.85, 0, 0)], [T["hand"] - 0.1, Vector3(1.85, 0, 0)], [T["hand"] + 0.35, Vector3(1.20, 0, 0)], [T["part"], Vector3(1.24, 0, 0)], [T["end"] - 0.2, Vector3(1.75, 0, 0)]], x).x
	var palm := func(x: float) -> Vector3: return o + fw * 0.66 - rt * 0.04 + Vector3.UP * lerpf(1.02, 1.28, _ease(T["clasp"], T["rise"], x))
	return {"secs": T["end"], "in": 0.5, "out": 1.0,
		"feet": func(x: float) -> Transform3D:
			face = f0.slerp(fw, _ease(0.0, 0.5, x)).normalized() if f0.dot(fw) > -0.95 else fw
			_put(o)
			var u := _ease(0.10, T["plant"], x)
			_yield_body(x, T, fw, rt, p0.lerp(p1, u) + Vector3.UP * 0.25 * sin(u * PI), d0.slerp(Vector3.UP, u) if d0.dot(Vector3.UP) > -0.98 else Vector3.UP, palm.call(x))
			var line := from.lerp(o + fw * gap0, _ease(0.0, maxf(0.1, T["go"]), x))
			return Body.stand(line if x < T["go"] else o + fw * (his.call(x) as float), -fw, -fw),
		"body": func(x: float) -> Array:
			if x < T["go"]:
				return ["pair_ready", "guard", "Sword_Idle", fposmod(x, 1.6), 1.0]
			if x < T["there"]:
				return ["pair_walk", "guard", "Walk_Loop", fposmod((x - float(T["go"])) * clampf((gap0 - 1.85) / walk / 1.5, 0.5, 1.8), 1.0), 1.0]
			if x < T["sheath"]:
				return ["pair_low", "guard", "Walk_Loop", 0.02, 1.0]
			return ["ladder_mercy", "gesture", "Walk_Loop", 0.02, 1.0],
		"limbs": func(x: float) -> Dictionary:
			var me: Vector3 = g.player.global_position
			if x > T["go"] + 0.2 and x < T["sheath"]:      # the point goes down
				var k := _ease(T["go"] + 0.2, T["there"] + 0.1, x)
				return {"hand_r": me - rt * 0.36 + Vector3.UP * lerpf(0.12, -0.02, k) - fw * lerpf(0.30, 0.04, k), "blade": (-fw * lerpf(0.9, 0.35, k) - Vector3.UP * lerpf(-0.1, 0.9, k) - rt * 0.15).normalized(), "w": _ease(T["go"] + 0.2, T["go"] + 0.6, x)}
			if x > T["hand"]:
				return {"hand_l": (palm.call(x) as Vector3) + fw * 0.07, "palm_l": -fw + Vector3.UP * 0.12, "w": _ease(T["hand"], T["hand"] + 0.45, x) * (1.0 - _ease(T["part"], T["part"] + 0.5, x))}
			return {},
		"tilt": func(x: float) -> Quaternion: return Quaternion(Vector3.RIGHT, 0.14 * _ease(T["hand"], T["clasp"], x) * (1.0 - _ease(T["clasp"] + 0.2, T["rise"], x)) - 0.08 * _ease(T["clasp"], T["clasp"] + 0.4, x) * (1.0 - _ease(T["rise"] - 0.2, T["part"], x))),
		"beats": [
			[T["plant"], func():
				c.sfx("staff_ground", foot, 4.0)
				c.fx.burst("stone", foot, Vector3.UP, 0.7)
				g.cam_shake = maxf(g.cam_shake, 0.16)],
			[T["knee"] + 0.05, func():
				c.sfx("ilyra_stagger", fb.at("head"), 0.0)
				if not knee:
					c.sfx("body_fall", o, -4.0, 1.3)
					c.fx.burst("dust", o, Vector3.UP, 1.0)
				if music != null:
					music.leave()
					music = null],
			[T["there"] - 0.7, func(): c.sfx("ilyra_breath", fb.at("head"), 4.0)],
			[T["sheath"], func(): c.sfx("sword_draw", g.player.global_position, -3.0, 0.75)],
			[T["look"], func(): c.sfx("ilyra_breath", fb.at("head"), 2.0, 1.1)],
			[T["clasp"], func(): c.sfx("staff_catch", palm.call(T["clasp"]), -8.0, 1.1)],
			[T["clasp"] + 0.3, func(): c.sfx("ilyra_effort", fb.at("head"), -4.0, 0.85)]],
		"eye": func(x: float) -> Vector3:
			var u := _ease(T["there"], T["look"], x)
			var v := _ease(T["clasp"], T["end"], x)      # round to his shoulder, where they will talk
			var side := lerpf(lerpf(3.3, 2.5, u), 1.0, v)
			return o + rt * s * side + fw * lerpf(lerpf(1.25, 1.5, u), 3.05, v) + Vector3.UP * lerpf(lerpf(1.5, 1.05, u), 1.72, v),
		"look": func(x: float) -> Vector3: return o + fw * lerpf(lerpf(0.95, 0.65, _ease(T["there"], T["look"], x)), 0.45, _ease(T["clasp"], T["end"], x)) + Vector3.UP * lerpf(1.12, 1.62, _ease(T["clasp"], T["end"], x)),
		"fov": func(x: float) -> float: return 50.0 - 5.0 * _ease(T["there"], T["look"], x) + 1.0 * _ease(T["clasp"], T["end"], x),
		"done": func():
			_arm(true)
			state = "done"
			for b in blades:
				_spend(b)
			g.set_meta("ilyra_talk", [(c.paired.d["eye"] as Callable).call(T["end"]), (c.paired.d["look"] as Callable).call(T["end"]) + Vector3.UP * 0.2])
			g.set_meta("ilyra_stands", Transform3D(Basis.looking_at(fw, Vector3.UP), o))
			g._end_encounter(true)}

func _hand_at() -> Vector3: return skel.global_transform * _drawn(_hand).origin

func _yield_body(x: float, T: Dictionary, fw: Vector3, rt: Vector3, p: Vector3, d: Vector3, palm_: Vector3) -> void:
	pose.planted = false
	pose.rate = 8.0
	var down := 1.0 if from_knee else _ease(0.5, T["knee"], x)
	var up := _ease(T["clasp"], T["rise"], x)
	var k := down * (1.0 - up)
	var b := sin(x * 2.6)
	_arm(false)
	_sword_at(p, d)
	pose.blade_w = 0.0
	# Both hands on it while she is down; then one of them is his.
	var slide := lerpf(0.0, -0.20, k)
	pose.grip("hand.R", p + d * slide, 1.0, 9.0)
	var give := _ease(T["hand"] + 0.25, T["clasp"], x)
	if x < T["part"]:
		pose.grip("hand.L", (p + d * (slide - 0.22)).lerp(palm_ - fw * 0.07 + Vector3.UP * 0.015, give), _ease(0.3, 0.8, x), 7.0)
		if give > 0.0:
			pose.palm["hand.L"] = (Vector3.DOWN * 0.5 + fw).normalized().slerp((fw + Vector3.UP * 0.05).normalized(), give)
	elif _once("parted"):
		pose.let_go("hand.L", 3.0)
		pose.palm.clear()
	if k > 0.02:
		_on_knee(k, fw, rt)
	elif x > T["rise"] - 0.05 and _once("stands"):
		pose.let_go("foot.L", 5.0)
		_play("Idle", true, 1.0, 0.4)
	elif x < 0.6:
		_scrub("DxDie", 0.2, 0.2)
	pose.lean = Vector3((-7.0 + 2.2 * b) * k * (1.0 - _ease(T["look"], T["look"] + 0.8, x)), 0, 0)
	pose.hips = Vector3(0, 0.012 * b * k, 0)
	if x < T["look"]:
		fb.turn("head", Vector3((-28.0 + 3.0 * b) * maxf(down, 0.3), 0, 0), 4.0)
	elif x < T["rise"]:
		fb.turn("head", Vector3(24, 0, 0), 2.6)
	else:
		fb.turn("head", Vector3(4, 0, 0), 2.6)
	for i in blades.size():      # one after another
		if x > T["knee"] + 0.25 * i and _once("out%d" % i) and blades[i]["s"] != "spent":
			g.combat.fx.burst("amber", (blades[i]["n"] as Node3D).global_position, Vector3.UP, 0.4)
			g.combat.sfx("candle_out", (blades[i]["n"] as Node3D).global_position, -6.0, 1.2 + 0.05 * i)
			_spend(blades[i])
