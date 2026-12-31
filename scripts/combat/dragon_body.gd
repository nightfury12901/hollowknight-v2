extends "res://scripts/combat/boss_body.gd"
## The dragon as a blade finds it. Not a man's body: four legs that each give on their own, a neck, wings, a tail.
## Where everything is comes from dragon_rig.gd, which knows how it was drawn.

## [from, to, thickness in metres, what it is part of]
const PARTS := [["arm_l", "elbow_l", 0.75, "arm_l"], ["elbow_l", "paw_l", 0.48, "arm_l"], ["paw_l", "paw_l", 0.75, "arm_l"],
	["arm_r", "elbow_r", 0.75, "arm_r"], ["elbow_r", "paw_r", 0.48, "arm_r"], ["paw_r", "paw_r", 0.75, "arm_r"],
	["thigh_l", "knee_l", 0.9, "leg_l"], ["knee_l", "hock_l", 0.55, "leg_l"], ["hock_l", "toe_l", 0.45, "leg_l"], ["thigh_r", "knee_r", 0.9, "leg_r"], ["knee_r", "hock_r", 0.55, "leg_r"], ["hock_r", "toe_r", 0.45, "leg_r"],
	["hips", "mid", 1.4, "flank"], ["mid", "chest", 1.4, "flank"], ["chest", "neck0", 1.1, "neck"], ["neck0", "neck2", 0.95, "neck"], ["neck2", "skull", 0.75, "neck"], ["skull", "teeth", 0.85, "head"],
	["tail0", "tail1", 0.85, "tail"], ["tail1", "tail2", 0.6, "tail"], ["tail2", "tail3", 0.42, "tail"], ["tail3", "tail5", 0.32, "tail"], ["wing_l0", "wing_l1", 0.5, "wing_l"], ["wing_r0", "wing_r1", 0.5, "wing_r"], ["wing_l1", "wing_l2", 0.45, "wing_l"], ["wing_r1", "wing_r2", 0.45, "wing_r"], ["wing_l2", "wing_lw", 0.4, "wing_l"], ["wing_r2", "wing_rw", 0.4, "wing_r"]]
const SAME := {"chest": "chest", "head": "skull", "neck": "neck2", "hips": "hips", "hand.R": "paw_r", "hand.L": "paw_l"}
var rig
var worn := {"arm_l": 0.0, "arm_r": 0.0, "leg_l": 0.0, "leg_r": 0.0}
var last := "flank"            # what was struck last
var last_at := Vector3.ZERO

func at(n: String) -> Vector3:
	n = SAME.get(n, n)
	return rig.at[n] if rig != null and rig.at.has(n) else g.enemy.global_position

func touch(hilt: Vector3, tip: Vector3) -> Dictionary:
	var best := {"d": 99.0, "at": tip, "bone": "flank"}
	for f in PARTS:
		var r := seg(hilt, tip, at(f[0]), at(f[1]) + Vector3.UP * 0.01)
		var d: float = float(r[2]) - float(f[2])
		if d < float(best["d"]):
			var q: Vector3 = r[1]
			best = {"d": maxf(d, 0.0), "at": q + ((r[0] as Vector3) - q).limit_length(float(f[2])), "bone": f[3]}
	return best

## The nearest of it to a place on the floor that a sword can reach: [how far (metres to its skin), where]
func nearest(k: Vector3) -> Array:
	var best := [99.0, g.enemy.global_position]
	for f in PARTS:
		var r := seg(k + Vector3.DOWN * 0.5, k + Vector3.UP * 0.9, at(f[0]), at(f[1]) + Vector3.UP * 0.01)
		var d := float(r[2]) - float(f[2])
		if d < float(best[0]):
			best = [d, r[1]]
	return best

## No lens in among it.
func clear(eye: Vector3, room := 0.9) -> Vector3:
	for again in 3:
		var moved := false
		for f in PARTS:
			var a := at(f[0])
			var q := Geometry3D.get_closest_point_to_segment(eye, a, at(f[1]) + Vector3.UP * 0.01)
			var off := eye - q
			var want: float = float(f[2]) + room
			if off.length() < want:
				var way: Vector3 = off.normalized() if off.length() > 0.05 else ((g.player.global_position - q) * Vector3(1, 0, 1)).normalized()
				eye = q + way * want
				moved = true
		if not moved:
			break
	return eye

func struck(n: Dictionary, strength: String, _side: float, _own: Basis) -> Vector3:
	log["hits"] += 1
	last = String(n["bone"])
	last_at = n["at"]
	var heavy := strength == "heavy"
	if worn.has(last):
		worn[last] = float(worn[last]) + (2.5 if heavy else 1.0)
	if heavy and pain_cd <= 0.0:
		pain_cd = 1.4
		g.combat.sfx(voice + "_pain", at("head"), 1.0)
	return Vector3.ZERO

func tick(dt: float, _may_move := true) -> void:
	pain_cd -= dt
	press_cd -= dt
	for k in worn:
		worn[k] = maxf(0.0, float(worn[k]) - dt * 0.22)
