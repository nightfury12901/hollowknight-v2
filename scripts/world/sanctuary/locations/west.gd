extends Node3D
## West of the courtyard: the Western Bastion (Seven Blades puzzle and armory vault), the Whispering
## Woods shrine (root wall, waystones, the Seventh Blade), the West Gate across the root-cut gorge,
## the Ancient Way portal and the sealed Vareth Waygate.

const DIRS := ["NORTH", "NORTH-EAST", "EAST", "SOUTH-EAST", "SOUTH", "SOUTH-WEST", "WEST", "NORTH-WEST"]
## Correct facing (index into DIRS) and starting facing for each founder statue.
const FOUNDERS := [
	{"name": "ARDEN", "dir": 0, "start": 3, "pose": "raised", "clue": "Arden faced the Dreadspire and the cold north road."},
	{"name": "TAMSIN", "dir": 1, "start": 6, "pose": "lowered", "clue": "Tamsin kept watch over the Hospice, between the north and the dawn."},
	{"name": "HESK", "dir": 2, "start": 5, "pose": "raised", "clue": "Hesk looked to the sunrise over the Silverspine."},
	{"name": "ORREL", "dir": 3, "start": 0, "pose": "crossed", "clue": "Orrel held the ash road, between the dawn and the noon sun."},
	{"name": "CORVANE", "dir": 4, "start": 1, "pose": "lowered", "clue": "Corvane guarded the Archive beneath the southern cliff."},
	{"name": "LISS", "dir": 6, "start": 2, "pose": "raised", "clue": "Liss kept the gorge road, where the sun drowns."},
	{"name": "THE SEVENTH", "dir": 7, "start": 4, "pose": "kneel", "clue": "The Seventh faced the Woods, where her blade was laid to rest."},
]
const KEEP_C := Vector3(-55.0, 0.0, 32.0)
const Land := preload("res://scripts/world/region_landmarks.gd")
const FLOOR_Y := -0.6
const SHRINE_ALTAR := Vector3(-85.0, 0.0, -36.9)   # on the open floor: at -90 the bank buried it
const SHRINE_FLOOR := 2.0

const RegionScript := preload("res://scripts/world/sanctuary/sanctuary_region.gd")
const KitScript := preload("res://scripts/world/sanctuary/kit.gd")
const Monuments := preload("res://scripts/world/sanctuary/monuments.gd")
const RegionDress := preload("res://scripts/world/sanctuary/region_dress.gd")
const Interiors := preload("res://scripts/world/sanctuary/interiors.gd")
## Court of the Seven Blades: ring centre, ring radius and the crypt vault beneath it.
const COURT_C := Vector3(-51.0, 0.0, 32.0)
const COURT_R := 9.5
const CRYPT_Y := -11.0
const CRYPT_C := Vector3(-51.0, -11.0, 32.0)

var r: RegionScript
var k: KitScript
var g

var statues: Array = []          # Node3D roots
var statue_blades: Array = []    # MeshInstance3D
var statue_rings: Array = []     # bronze turntable mechanisms (kit 3), runes lit when the founder is right
var seventh_hilt: Node3D
var seventh_sword: Node3D
var waystones: Array = []        # {"node": Node3D, "dir": int, "start": int, "eye": MeshInstance3D}
var roots_holder: Node3D
var shrine_lid: Node3D
var lid_open := false

func build() -> void:
	r.add_zone("The Western Bastion", Vector3(-66, -8, 18), Vector3(-38, 30, 46))
	r.add_zone("The Vault of the Seven", Vector3(-58, CRYPT_Y - 2, 26), Vector3(-44, CRYPT_Y + 6, 38))
	r.add_zone("The Whispering Woods", Vector3(-100, -10, -60), Vector3(-60, 40, 12))
	r.add_zone("The Woodland Shrine", Vector3(-95, -5, -46), Vector3(-76, 30, -32))
	r.add_zone("The Root-Cut Gorge", Vector3(-125, -5, -22), Vector3(-100, 60, 6), "zone.root_gorge.visited")
	_build_bastion()
	_build_shrine()
	_build_west_gate()
	_build_gorge()
	refresh()

# ================================================================================ BASTION =====
	_region_woods()

func _build_bastion() -> void:
	var granite: Material = k.m("granite")
	# Foundation platform: the bastion stands on a levelled stone footing above the marsh.
	k.box(self, Vector3(28.0, 4.0, 28.0), Vector3(-52.0, FLOOR_Y - 2.0, 32.0), k.m("granite_dark"))
	# The outer wall leans a metre past that footing on the west, over nothing: carry the stone down.
	k.box(self, Vector3(1.3, 4.0, 29.6), Vector3(-66.6, FLOOR_Y - 2.05, 32.0), k.m("granite"))
	k.box(self, Vector3(27.6, 0.1, 27.6), Vector3(-52.0, FLOOR_Y + 0.02, 32.0), k.m("paving"), false)
	# Ramps up to the east gate and the north postern.
	# East gate at z 26: at z 32 the ramp ran straight into the courtyard's south-west tower.
	k.stairs(self, Vector3(-34.0, k.gy(-34.0, 26.0), 26.0), Vector3(-38.0, FLOOR_Y, 26.0), 5.0, k.m("paving"))
	k.stairs(self, Vector3(-52.0, k.gy(-52.0, 14.0), 14.0), Vector3(-52.0, FLOOR_Y, 18.0), 3.0, k.m("paving"))
	# Curtain walls (x -66..-38, z 18..46) with gates east (z 32) and north (x -52).
	var y := FLOOR_Y
	var h := 7.0
	var walls_from := get_child_count()
	k.wall_at(self, Vector3(-66, 0, 18), Vector3(-54.5, 0, 18), y, h, 1.5, granite)
	k.wall_at(self, Vector3(-49.5, 0, 18), Vector3(-38, 0, 18), y, h, 1.5, granite)
	k.wall_at(self, Vector3(-66, 0, 46), Vector3(-38, 0, 46), y, h, 1.5, granite)
	k.wall_at(self, Vector3(-66, 0, 18), Vector3(-66, 0, 46), y, h, 1.5, granite)
	k.wall_at(self, Vector3(-38, 0, 18), Vector3(-38, 0, 23), y, h, 1.5, granite)
	k.wall_at(self, Vector3(-38, 0, 29), Vector3(-38, 0, 46), y, h, 1.5, granite)
	k.arch(self, Vector3(-38.0, y, 26.0), 90.0, 6.0, 5.5, 1.8, k.m("granite_pale"), 1.2)
	k.arch(self, Vector3(-52.0, y, 18.0), 0.0, 5.0, 4.5, 1.8, k.m("granite_pale"), 1.0)
	if RegionDress.on():
		# Region pass: curtain modules and Order arches over the primitive walls (colliders kept).
		RegionDress.hide_new(self, walls_from)
		var bc := Vector3(-52.0, 0.0, 32.0)
		for run in [[Vector3(-66, 0, 18), Vector3(-54.5, 0, 18)], [Vector3(-49.5, 0, 18), Vector3(-38, 0, 18)], [Vector3(-66, 0, 46), Vector3(-38, 0, 46)],
				[Vector3(-66, 0, 18), Vector3(-66, 0, 46)], [Vector3(-38, 0, 18), Vector3(-38, 0, 23)], [Vector3(-38, 0, 29), Vector3(-38, 0, 46)]]:
			var mid: Vector3 = (Vector3(run[0]) + Vector3(run[1])) * 0.5
			RegionDress.curtain_run(self, run[0], run[1], h, mid - bc, func(_x, _z): return y + 0.3, int(mid.x * 7.0 + mid.z), false)
		Monuments.place(self, "arch", Vector3(-38.0, y, 26.0), 90.0, 1.02)
		Monuments.place(self, "arch", Vector3(-52.0, y, 18.0), 0.0, 0.85)
		# One worn threshold stone: the seam between stair, footing and court showed as a black gap.
		k.box(self, Vector3(4.9, 0.4, 2.7), Vector3(-52.0, y - 0.1, 18.0), k.m("paving"))
	k.inscription(self, Vector3(-36.95, y + 9.35, 26.0) if Monuments.Cut.on() else Vector3(-36.75, y + 6.4, 26.0), 90.0, "THE WESTERN BASTION", Vector2(4.6, 0.62) if Monuments.Cut.on() else Vector2(6.0, 0.8), 52 if Monuments.Cut.on() else 64)
	# Crenellations along the top.
	for i in range(14):
		for side in [[Vector3(-66 + i * 2.0 + 1.0, 0, 46)], [Vector3(-66 + i * 2.0 + 1.0, 0, 18)]]:
			var p: Vector3 = side[0]
			if i % 2 == 0:
				k.box(self, Vector3(1.0, 0.9, 1.5), Vector3(p.x, y + h + 0.45, p.z), granite, false)
	# Corner watch platforms (SW tower with ladder; NE wall stair).
	var tw := Vector3(-63.5, y, 43.5)
	var twb := k.box(self, Vector3(5.0, 10.0, 5.0), tw + Vector3(0.0, 5.0, 0.0), k.m("granite_dark"))
	if Monuments.SR("sr_tower_5x10f"):
		twb.visible = false
		Monuments.place(self, "sr_tower_5x10f", tw, 0.0, 1.0)
	k.box(self, Vector3(6.0, 0.5, 6.0), tw + Vector3(0.0, 10.25, 0.0), k.m("granite_pale"))
	for sx in [-1.0, 1.0]:
		k.box(self, Vector3(1.0, 1.0, 6.0), tw + Vector3(sx * 2.6, 11.0, 0.0), granite, true)
		k.box(self, Vector3(6.0, 1.0, 1.0), tw + Vector3(0.0, 11.0, sx * 2.6), granite, true)
	r.ladder(self, tw + Vector3(3.0, 0.0, -1.0), tw + Vector3(2.2, 10.5, -1.0), Vector3(-1, 0, 0), "the watch platform ladder")
	k.brazier(self, tw + Vector3(-1.0, 10.5, -1.0), true, false, 1.2)
	r.record(self, tw + Vector3(1.0, 10.5, 1.2), "bastion_watch_log", "note", 0.0)
	_build_keep()
	_build_arcades()
	_build_armory()
	for p in [Vector3(-41, y, 21), Vector3(-41, y, 43)]:
		k.brazier(self, p, true, false, 0.9)
	k.rubble(self, Vector3(-62.5, y, 21.5), 2.0, 7, k.m("rubble"), 51, false, false)
	k.banner(self, Vector3(-38.8, y + 5.6, 36.5), 90.0, 3.5, 1.4, k.m("cloth_red"))

## Engaged Order pillars along the inner faces of the north and south curtain walls, joined by
## arches, so the court reads as a built hall open to the sky rather than a walled yard. Three
## pillar variants cycle; one is broken and its capital lies in the court. The north gate stays open.
func _build_arcades() -> void:
	var y := FLOOR_Y
	var kinds := ["pillar_a", "pillar_b", "pillar_a", "pillar_c", "pillar_b"]
	var s := 0.55
	# South row stops at the armory awning (x -50.5..-41.5); the north row skips the gate at -52.
	for row in [[44.3, 0, [-63.0, -57.75, -52.5]], [19.7, 1, [-63.0, -57.5, -52.0, -46.5, -40.6]]]:
		var z: float = row[0]
		var north: bool = row[1] == 1
		var xs: Array = row[2]
		var prev_ok := false
		var prev_x := 0.0
		for i in xs.size():
			var x: float = xs[i]
			if north and absf(x - (-52.0)) < 3.0:
				prev_ok = false
				continue
			var kind: String = kinds[(i + (2 if north else 0)) % kinds.size()]
			var pl := Monuments.place(self, kind, Vector3(x, y, z), 0.0 if north else 180.0, s)
			if pl == null:
				k.pillar(self, Vector3(x, y, z), 7.0, 0.5, k.m("granite"), false)
			var ok := kind != "pillar_c"
			if ok and prev_ok:
				var arch := Monuments.place(self, "arch_span", Vector3((x + prev_x) * 0.5, y + 13.85 * s, z), 0.0, s)
				if arch != null:
					arch.scale = Vector3((x - prev_x) / 8.0, s, s)
			if kind == "pillar_c":
				var cap := Monuments.place(self, "capital_fallen", Vector3(x + 1.4, y, z + (2.4 if north else -2.4)), 35.0, s)
				if cap != null:
					cap.rotation_degrees.z = 14.0
			prev_ok = ok
			prev_x = x
	k.light(self, Vector3(-51.0, y + 6.0, 41.0), Color("#ffd8b0"), 0.5, 12.0)

## The open-air Court of the Seven Blades. Seven founders of the Order, each ~10 m on a carved
## pedestal, stand on turntables in a ring around the compass dais. Their giant blades are the
## puzzle: turn each founder until the blade faces the road the relief names. The great bronze
## door in the west wall opens on the vault crypt below the court.
func _build_keep() -> void:
	var y := FLOOR_Y
	var c := Vector3(COURT_C.x, y, COURT_C.z)
	# Compass dais: three stepped rings with an inlaid rose and carved cardinal letters.
	k.cyl(self, 5.2, 5.4, 0.3, c + Vector3(0.0, 0.15, 0.0), k.m("granite_dark"), true, 24)
	k.cyl(self, 4.4, 4.5, 0.25, c + Vector3(0.0, 0.42, 0.0), k.m("granite_pale"), true, 24)
	var top := y + 0.56
	for i in range(8):
		var a := deg_to_rad(-90.0 + i * 45.0)
		var len_m := 3.8 if i % 2 == 0 else 2.4
		var arm := k.box(self, Vector3(0.32, 0.05, len_m), Vector3(c.x, top, c.z) + Vector3(cos(a) * len_m * 0.5, 0.0, sin(a) * len_m * 0.5), k.m("bronze_lit") if i == 0 else k.m("bronze"), false, Vector3(0.0, -rad_to_deg(a) + 90.0, 0.0))
		arm.name = "CompassArm" + str(i)
	k.cyl(self, 0.6, 0.6, 0.08, Vector3(c.x, top + 0.02, c.z), k.m("bronze_lit"), false, 16)
	for d in [["N", Vector3(0, 0, -4.1)], ["E", Vector3(4.1, 0, 0)], ["S", Vector3(0, 0, 4.1)], ["W", Vector3(-4.1, 0, 0)]]:
		var l := k.sign_text(self, Vector3(c.x, top + 0.03, c.z) + d[1], 0.0, d[0], 160, Color("#ffd27a"))
		l.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		l.outline_size = 0
	r.record(self, c + Vector3(7.0, 0.0, -4.2), "seven_blades_reliefs", "lectern", -60.0)
	# Seven founders. Slot angles step 45 degrees; the slot beside the east gate stays empty.
	statues.clear()
	statue_blades.clear()
	statue_rings.clear()
	for i in range(FOUNDERS.size()):
		var f: Dictionary = FOUNDERS[i]
		var a := deg_to_rad(22.5 + i * 45.0)
		var p := c + Vector3(cos(a) * COURT_R, 0.0, sin(a) * COURT_R)
		var to_c := (c - p).normalized()
		var face_yaw := rad_to_deg(atan2(-to_c.x, -to_c.z))
		var root := Node3D.new()
		root.name = "Founder_" + String(f["name"]).replace(" ", "_")
		var kind := "founder_kneel" if i == 6 else ("founder_salute" if String(f["pose"]) == "raised" else "founder_planted")
		var ped := Monuments.place(self, "pedestal", p, face_yaw)
		root.position = p + Vector3(0.0, 1.95 if ped != null else 0.0, 0.0)
		root.rotation_degrees.y = _yaw_for(int(f["start"]))
		add_child(root)
		var model := Monuments.place(root, kind, Vector3.ZERO, 0.0)
		var blade: MeshInstance3D = null
		if model != null:
			Monuments.set_sword(model, i)   # each founder's own sword (the Seventh's is broken)
			blade = Monuments.blade_of(model)
			if i == 6 and Land.on():
				Land.hide(model, ["Blade", "Hilt"])   # the old kneeling figure was a lump; the sword stays his
				Land.put(root, "rl_kneel", Vector3.ZERO, 0.0, Vector3.ONE * 2.3)
			if i == 6:
				var hilts := model.find_children("Hilt*", "MeshInstance3D", true, false)
				seventh_hilt = hilts[0] if hilts.size() > 0 else null
				seventh_sword = blade
		else:
			var fallback: Node3D = k.statue(root, Vector3.ZERO, 0.0, String(f["pose"]), k.m("granite_pale"), 2.4)
			blade = fallback.find_child("Blade", true, false) as MeshInstance3D
			if i == 6 and blade != null:
				seventh_sword = blade.get_parent() as Node3D
		statues.append(root)
		statue_blades.append(blade)
		# The founder stands on a bronze toothed turntable that turns with it around the fixed pedestal.
		var ring := Monuments.place(root, "mech_ring", Vector3(0.0, -(root.position.y - FLOOR_Y) + 0.02, 0.0), 0.0, 1.0)
		statue_rings.append(ring)
		# The founder's name cut into a pale stone tablet set into the pedestal's inner face (it
		# used to be a dark panel with bright unshaded text that floated in front of the shaft and
		# read as a UI label). Dark letters on pale stone read as carving in the ASCII pass.
		k.inscription(self, p + to_c * 1.42 + Vector3(0.0, 1.05, 0.0), rad_to_deg(atan2(to_c.x, to_c.z)), String(f["name"]), Vector2(1.7, 0.6), 76, Color("#2c261e"), k.m("granite_pale"), 0.7)
		# A warm uplight at each foot so the monuments carry their silhouettes at night.
		if i % 2 == 0:
			k.light(self, p + to_c * 2.6 + Vector3(0.0, 0.6, 0.0), Color("#ffd8b0"), 0.5, 8.0)
		var idx := i
		var title := "the statue of " + String(f["name"]).capitalize() if i != 6 else "the kneeling founder"
		r.interact(self, p + to_c * 2.7, "Turn" if i != 6 else "Tend", title, func(gm): _use_statue(idx), {"id": "seven_blades:" + str(i), "radius": 2.3, "height": 3.0,
			"condition": func() -> bool: return idx != 6 or GameState.has_flag("seven_blades.sword_placed") or GameState.has_item("sword.seventh"),
			"blocked": "The kneeling founder's hands are empty. Somewhere a seventh sword was laid to rest."})
	# The vault: a great bronze door set in the west curtain, under a pointed arch.
	var vd := Vector3(-65.0, y, 32.0)
	# A recessed Order portal frames the vault door: three stepped orders, founders in the niches.
	var vault_arch := Monuments.place(self, "portal", vd + Vector3(0.45, 0.0, 0.0), -90.0, 0.75)
	if vault_arch == null:
		vault_arch = Monuments.place(self, "arch", vd + Vector3(0.4, 0.0, 0.0), 90.0, 0.85)
	if vault_arch == null:
		k.box(self, Vector3(1.0, 4.0, 3.4), vd + Vector3(0.0, 6.0, 0.0), k.m("granite"))
	for side in [-1.0, 1.0]:
		k.light(self, vd + Vector3(2.6, 3.2, side * 4.2), Color("#3ad8c8"), 0.6, 5.0)
	r.door(self, "bastion_vault", vd, 90.0, Vector3(4.2, 5.0, 0.6), k.m("bronze"), k.m("iron"), "sink")
	k.inscription(self, vd + Vector3(1.75 if vault_arch != null else 1.2, 8.9 if vault_arch != null else 7.4, 0.0), 90.0, "THE VAULT OF THE SEVEN", Vector2(5.0, 0.7), 64, Color("#2c261e"), k.m("granite_pale"), 0.3)
	r.interact(self, vd + Vector3(1.6, 0.0, 0.0), "Descend", "into the vault", func(gm): _enter_crypt(), {"id": "bastion:vault_enter", "radius": 2.4,
		"condition": func() -> bool: return r.door_open("bastion_vault"),
		"blocked": "The bronze door will not move. Seven blades must point to seven roads."})
	k.light(self, vd + Vector3(2.0, 4.0, 0.0), Color("#ffd27a"), 0.7, 7.0)
	_build_crypt()

func _build_crypt() -> void:
	var c := CRYPT_C
	k.room(self, c, Vector3(12.0, 5.0, 10.0), k.m("archive"), k.m("paving"), [], true, 1.0, k.m("archive_dark"))
	var vaulted: bool = k.InteriorArt.on()
	if vaulted:
		Interiors.vault_of_seven(k, self, c)
	for z in ([] if vaulted else [-3.2, 3.2]):
		for x in [-4.0, 0.0, 4.0]:
			k.pillar(self, c + Vector3(x, 0.0, z), 5.0, 0.35, k.m("granite_pale"), false)
	for ch in [[c + Vector3(-4.6, 0.0, -2.0), "insignia.joric", "vault_chest_a"], [c + Vector3(-4.6, 0.0, 2.0), "varynth.oathsteel_fitting", "vault_chest_b"]]:
		var cp: Vector3 = ch[0]
		if vaulted:
			k.InteriorArt.piece(self, "ik_chest", cp, -90.0, Vector3.ONE * 1.15, "sanctuary", true)
			k.collider(self, Vector3(0.9, 0.8, 1.4), cp + Vector3(0.0, 0.4, 0.0))
		else:
			k.box(self, Vector3(0.9, 0.8, 1.4), cp + Vector3(0.0, 0.4, 0.0), k.m("wood"))
			k.box(self, Vector3(1.0, 0.12, 1.5), cp + Vector3(0.0, 0.86, 0.0), k.m("bronze_lit"), false)
		var item_id: String = ch[1]
		var flag: String = "chest." + String(ch[2])
		r.interact(self, cp + Vector3(1.0, 0.0, 0.0), "Open", "the chest", func(gm): r.give(item_id), {"id": flag, "one_shot": true, "consumed_flag": flag})
	r.record(self, c + Vector3(-5.0, 0.0, 0.0), "joric_ledger", "lectern", 90.0)
	k.inscription(self, c + Vector3(-5.4 if vaulted else -5.85, 2.75, 0.0), 90.0, "WHAT THE SEVEN KEPT\nTHEY KEPT FOR THOSE WHO CAME AFTER", Vector2(4.4, 1.0), 46)
	k.light(self, c + Vector3(0.0, 3.8, 0.0), Color("#ffc890"), 1.2, 11.0)
	k.light(self, c + Vector3(-4.0, 1.6, 0.0), Color("#ffd27a"), 0.8, 5.0)
	k.stairs(self, c + Vector3(5.6, 0.0, 0.0), c + Vector3(5.6, 0.0, 0.0), 2.0, k.m("paving"))
	r.interact(self, c + Vector3(4.8, 0.0, 0.0), "Climb", "back to the court", func(gm): _leave_crypt(), {"id": "bastion:vault_exit", "radius": 2.0})

func _enter_crypt() -> void:
	g.fade_transition(func(): g._place_player(CRYPT_C + Vector3(3.5, 1.2, 0.0), deg_to_rad(90.0)))

func _leave_crypt() -> void:
	g.fade_transition(func(): g._place_player(Vector3(-62.4, FLOOR_Y + 1.2, 32.0), deg_to_rad(-90.0)))

func _build_armory() -> void:
	var y := FLOOR_Y
	# Weapon racks along the south curtain, under a timber awning.
	k.box(self, Vector3(9.0, 0.3, 2.6), Vector3(-46.0, y + 3.6, 44.4), k.m("wood"))
	for x in [-50.2, -41.8]:
		k.box(self, Vector3(0.3, 3.6, 0.3), Vector3(x, y + 1.8, 43.3), k.m("wood"))
	for i in range(4):
		var rx := -49.0 + i * 2.2
		k.box(self, Vector3(1.6, 0.12, 0.4), Vector3(rx, y + 1.6, 45.0), k.m("wood"), false)
		for j in range(3):
			k.box(self, Vector3(0.06, 1.4, 0.03), Vector3(rx - 0.5 + j * 0.5, y + 1.0, 44.9), k.m("iron"), false, Vector3(0, 0, 4 - j * 4))
	r.record(self, Vector3(-44.0, y, 43.0), "bastion_armory_ledger", "lectern", 0.0)

func _yaw_for(dir: int) -> float:
	return -45.0 * float(dir)

func _statue_dir(i: int) -> int:
	return int(GameState.get_flag("seven_blades.dir." + str(i), FOUNDERS[i]["start"]))

func _use_statue(i: int) -> void:
	if i == 6 and not GameState.has_flag("seven_blades.sword_placed"):
		GameState.set_flag("seven_blades.sword_placed")
		GameState.remove_item("sword.seventh")
		g.show_toast("You set the Seventh Blade in the kneeling founder's hands.", Color("#ffd27a"))
		refresh()
		_check_seven()
		return
	_turn_statue(i)

func _turn_statue(i: int) -> void:
	if GameState.has_flag("puzzle.seven_blades.solved"):
		g.show_toast("The founders hold their places. The vault is open.")
		return
	var d := (_statue_dir(i) + 1) % 8
	GameState.set_flag("seven_blades.dir." + str(i), d)
	var root: Node3D = statues[i]
	var tw := create_tween()
	tw.tween_property(root, "rotation_degrees:y", root.rotation_degrees.y - 45.0, 0.45).set_trans(Tween.TRANS_SINE)
	g.play_rumble()
	var f: Dictionary = FOUNDERS[i]
	g.show_toast(String(f["name"]) + " now faces " + DIRS[d] + ".\nRelief: \"" + String(f["clue"]) + "\"", Color("#e8dcc8"), 5.0)
	_update_blade(i)
	_check_seven()

func _update_blade(i: int) -> void:
	var ok := _statue_dir(i) == int(FOUNDERS[i]["dir"])
	if i == 6:
		ok = ok and GameState.has_flag("seven_blades.sword_placed")
	var b: MeshInstance3D = statue_blades[i]
	if b != null:
		b.material_override = k.m("glow_gold") if ok else null
	if i < statue_rings.size():
		Monuments.set_runes(statue_rings[i], ok)

func _check_seven() -> void:
	if GameState.has_flag("puzzle.seven_blades.solved"):
		return
	if not GameState.has_flag("seven_blades.sword_placed"):
		# Six founders right and the seventh empty-handed: say so, without naming where it lies.
		var six := true
		for i in range(6):
			six = six and _statue_dir(i) == int(FOUNDERS[i]["dir"])
		if six and not GameState.has_flag("seven_blades.six_hint"):
			GameState.set_flag("seven_blades.six_hint")
			g.show_toast("Six blades point true. The door stays shut: the kneeling founder's hands are still empty.", Color("#ffd27a"), 7.0)
		return
	for i in range(FOUNDERS.size()):
		if _statue_dir(i) != int(FOUNDERS[i]["dir"]):
			return
	GameState.set_flag("puzzle.seven_blades.solved")
	r.open_door("bastion_vault")
	g.play_chime(0.6)
	g.show_toast("Seven blades point to seven roads. Behind you, the vault door sinks into the floor.", Color("#ffd27a"), 6.0)

# ================================================================================ SHRINE ======
func _build_shrine() -> void:
	var c := Vector3(-85.0, SHRINE_FLOOR, -39.0)
	k.cyl(self, 8.0, 8.4, 3.0, c + Vector3(0.0, -1.5, 0.0), k.m("paving"), true, 16)
	k.stairs(self, Vector3(-74.5, k.gy(-74.5, -39.0), -39.0), Vector3(-77.4, SHRINE_FLOOR, -39.0), 3.0, k.m("paving"))
	# Ring of mossy standing stones; the only opening (east) is choked by roots.
	for i in range(18):
		var a := deg_to_rad(i * 20.0)
		if absf(wrapf(rad_to_deg(a), -180.0, 180.0)) < 16.0:
			continue  # east opening
		var p := c + Vector3(cos(a) * 8.2, 0.0, sin(a) * 8.2)
		var stone: MeshInstance3D = k.box(self, Vector3(2.4, 5.0 + float(i % 3), 1.4), p + Vector3(0.0, 2.4, 0.0), k.m("granite_dark"), true, Vector3(0.0, -rad_to_deg(a) + 90.0, float(i % 5) - 2.0))
		if Land.on():
			# Whispering stones: each bored with three flutes the wind sings through.
			stone.visible = false
			var up: float = k.gy(p.x, p.z) - 0.7 - p.y      # stand on the bank where it has crept over the ring
			if up > 3.6:
				continue   # wholly inside the hill
			Land.put(self, "rl_whisper", p + Vector3(0.0, maxf(-0.4, up), 0.0), Land.facing(c - p) + float(i % 5) * 3.0 - 6.0, Vector3(1.2, 1.2 + 0.17 * float(i % 3), 1.5))
	k.collider(self, Vector3(1.0, 8.0, 20.0), c + Vector3(-9.4, 4.0, 0.0))
	roots_holder = Node3D.new()
	roots_holder.name = "RootWall"
	add_child(roots_holder)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var Art = load("res://scripts/world/vareth/vareth_art.gd")
	var sculpted: bool = Art.has("vk_root_arch")
	if sculpted:
		# The same roots that split Vareth's stone, sick at the heart.
		for e in [["vk_root_arch", -1.6, -0.6, 90.0, 0.52, "vk_corrupt"], ["vk_root_arch", 1.4, -0.4, 78.0, 0.62, "vk_root"], ["vk_root_arch", 0.2, -1.6, 104.0, 0.46, "vk_root"], ["vk_root_crawl", 0.6, 0.4, 84.0, 0.42, "vk_corrupt"], ["vk_root_crawl", -0.4, 1.7, 96.0, 0.4, "vk_root"]]:
			var n: Node3D = Art.piece(roots_holder, e[0], c + Vector3(8.0, e[2], e[1]), e[3], e[4])
			for m in n.find_children("*", "MeshInstance3D", true, false):
				(m as MeshInstance3D).material_override = Art.mat(e[5])
	for i in range(0 if sculpted else 16):
		var p := c + Vector3(8.0 + rng.randf_range(-0.4, 0.4), rng.randf_range(0.2, 3.6), rng.randf_range(-2.6, 2.6))
		k.cyl(roots_holder, 0.16, 0.28, rng.randf_range(2.5, 5.0), p, k.m("wood") if i % 3 else k.m("corrupt_dim"), false, 6, Vector3(rng.randf_range(-70, 70), rng.randf() * 180.0, rng.randf_range(-70, 70)))
	k.collider(roots_holder, Vector3(1.2, 5.0, 6.0), c + Vector3(8.0, 2.5, 0.0))
	r.interact(self, c + Vector3(9.6, 0.0, 0.0), "Sever", "the roots with Varynth", func(gm): _cut_roots(), {"id": "woods:roots", "radius": 2.6,
		"condition": func() -> bool: return not GameState.has_flag("path.woods_roots.cut")})
	r.record(self, k.seat(Vector3(-72.0, 0.0, -35.0)), "woods_shrine_marker", "stone", 60.0)
	# Altar with a stone lid; the Seventh Blade lies beneath it.
	var alt := Vector3(SHRINE_ALTAR.x, SHRINE_FLOOR, SHRINE_ALTAR.z)
	k.box(self, Vector3(2.2, 1.0, 1.4), alt + Vector3(0.0, 0.5, 0.0), k.m("granite_pale"))
	k.sword_in_ground(self, alt + Vector3(0.0, 1.0, 0.0), 90.0, 85.0)
	shrine_lid = Node3D.new()
	shrine_lid.position = alt + Vector3(0.0, 1.1, 0.0)
	add_child(shrine_lid)
	k.box(shrine_lid, Vector3(2.4, 0.3, 1.6), Vector3.ZERO, k.m("granite"), true)
	if load("res://scripts/world/hero_set.gd").on():
		load("res://scripts/world/hero_set.gd").woodland_shrine(k, self, alt)
	else:
		k.light(self, alt + Vector3(0.0, 3.0, 0.0), Color("#5ae890"), 1.1, 9.0)   # emerald shrine light
	r.record(self, alt + Vector3(0.0, 0.0, -2.2), "woods_shrine_plaque", "plaque", 0.0)
	r.interact(self, alt + Vector3(1.6, 0.0, 0.0), "Take", "the Seventh Blade", func(gm):
		r.give("sword.seventh")
		gm.show_toast("A plain Order sword, oiled and wrapped as if someone meant to come back for it.", Color("#e8dcc8"), 5.0), {
		"id": "woods:sword", "one_shot": true, "consumed_flag": "woods.sword_taken",
		"condition": func() -> bool: return GameState.has_flag("puzzle.woods_stones.solved"),
		"blocked": "A heavy stone lid seals the altar. Three watchers stand around it."})
	# Three waystones whose carved eyes must all look at the altar.
	var stones := [[Vector3(5.0, 0.0, 0.0), 6, 2], [Vector3(4.0, 0.0, -4.0), 5, 1], [Vector3(4.0, 0.0, 4.0), 7, 4]]
	for i in range(stones.size()):
		var sp: Vector3 = alt + stones[i][0]
		var holder := Node3D.new()
		holder.position = sp
		add_child(holder)
		var body: Node3D = null
		if Monuments.SR("sr_watcher"):
			body = Monuments.place(holder, "sr_watcher", Vector3.ZERO, 0.0, 1.0)
			k.collider(holder, Vector3(1.1, 2.6, 0.8), Vector3(0.0, 1.3, 0.0))
		else:
			body = Monuments.place(holder, "watcher", Vector3.ZERO, 0.0, 1.0)
		if body == null:
			k.box(holder, Vector3(1.1, 2.4, 0.8), Vector3(0.0, 1.2, 0.0), k.m("granite_pale"))
		var eye := k.box(holder, Vector3(0.4, 0.4, 0.06), Vector3(0.0, 1.8, -0.43), k.m("glow_cold"), false, Vector3(0.0, 0.0, 45.0))
		var start: int = stones[i][2]
		holder.rotation_degrees.y = _yaw_for(int(GameState.get_flag("woods.stone." + str(i), start)))
		waystones.append({"node": holder, "dir": stones[i][1], "start": start, "eye": eye, "body": body})
		var idx := i
		r.interact(self, sp + (alt - sp).normalized() * -1.3, "Turn", "the watcher stone", func(gm): _turn_stone(idx), {"id": "woods:stone" + str(i), "radius": 1.8, "height": 2.8,
			"condition": func() -> bool: return GameState.has_flag("path.woods_roots.cut") and not GameState.has_flag("puzzle.woods_stones.solved"),
			"blocked": "The stone will not move."})

func _cut_roots() -> void:
	g._trigger_kael_action("slash", 0.32)
	g._fx_spawn("hitflash", g._feet(g.player) + g._aim_direction() * 1.2, g._feet(g.player), {"size": 1.0})
	GameState.set_flag("path.woods_roots.cut")
	g.show_toast("Varynth bites through the roots. They wither back from the old path.", Color("#c8e8c0"))
	refresh()

func _stone_dir(i: int) -> int:
	return int(GameState.get_flag("woods.stone." + str(i), waystones[i]["start"]))

func _turn_stone(i: int) -> void:
	var d := (_stone_dir(i) + 1) % 8
	GameState.set_flag("woods.stone." + str(i), d)
	var n: Node3D = waystones[i]["node"]
	create_tween().tween_property(n, "rotation_degrees:y", n.rotation_degrees.y - 45.0, 0.4)
	g.play_rumble()
	var all_ok := true
	for j in range(waystones.size()):
		var ok := _stone_dir(j) == int(waystones[j]["dir"])
		(waystones[j]["eye"] as MeshInstance3D).material_override = k.m("glow_gold") if ok else k.m("glow_cold")
		Monuments.set_runes(waystones[j].get("body"), ok, Color("#5ae890"))
		all_ok = all_ok and ok
	if all_ok:
		GameState.set_flag("puzzle.woods_stones.solved")
		g.play_chime(0.5)
		g.show_toast("Three gazes meet on the altar. The stone lid grinds aside.", Color("#c8e8c0"))
		refresh()

# ================================================================================ WEST GATE ===
func _build_west_gate() -> void:
	var gx := -102.0
	var gz := -4.5
	var floor_y := k.gy(gx, gz) - 0.2
	var p := Vector3(gx, floor_y, gz)
	for side in [-1.0, 1.0]:
		var tp := Vector3(gx, 0.0, gz + side * 6.0)
		var ty := minf(k.gy(tp.x, tp.z), floor_y) - 1.0
		var gb := k.box(self, Vector3(4.0, 14.0, 4.0), Vector3(gx, ty + 7.0, tp.z), k.m("granite"))
		var gc := k.box(self, Vector3(4.6, 0.6, 4.6), Vector3(gx, ty + 14.3, tp.z), k.m("granite_pale"), false)
		if Monuments.SR("sr_tower_4x14c"):
			gb.visible = false
			gc.visible = false
			Monuments.place(self, "sr_tower_4x14c", Vector3(gx, ty, tp.z), -90.0, 1.0)
	k.box(self, Vector3(3.0, 3.0, 8.2), p + Vector3(0.0, 8.5, 0.0), k.m("granite"))
	k.collider(self, Vector3(3.0, 30.0, 26.0), p + Vector3(0.0, 25.0, 0.0))
	r.door(self, "west_gate", p, 90.0, Vector3(8.0, 7.0, 0.8), k.m("wood"), k.m("iron"), "lift")
	k.sign_text(self, p + Vector3(1.6, 10.6, 0.0), 90.0, "WEST GATE\nTHE ROOT-CUT GORGE", 40)
	k.brazier(self, Vector3(gx + 3.0, floor_y, gz - 3.8), true, false, 1.0)
	k.brazier(self, Vector3(gx + 3.0, floor_y, gz + 3.8), true, false, 1.0)
	r.interact(self, p + Vector3(2.0, 0.0, 0.0), "Present", "the Gatewarden's Sigil", func(gm):
		r.open_door("west_gate")
		gm.show_toast("The sigil warms in your hand. Chains take the weight of the West Gate.", Color("#ffd27a")), {
		"id": "gate:west", "radius": 3.0,
		"condition": func() -> bool: return GameState.has_item("sigil.gatewarden") and not r.door_open("west_gate"),
		"blocked": func() -> String: return "" if r.door_open("west_gate") else "The West Gate is sealed with the Order's mark. The gatewarden's sigil would open it."})
	r.waystone(self, k.seat(Vector3(-95.0, 0.0, -1.0)), 90.0, "The West Gate")

func _build_gorge() -> void:
	# Roots hang down the gorge walls: the gorge was cut by roots, not water.
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	for i in range(24):
		var x := rng.randf_range(-120.0, -104.0)
		var side := -1.0 if i % 2 == 0 else 1.0
		# Kept against the walls and above head height so they frame the gorge, not the camera.
		var z := -9.0 + side * rng.randf_range(6.0, 8.0) - (x + 104.0) * 0.25
		var y := k.gy(x, z) + rng.randf_range(3.0, 6.0)
		k.cyl(self, 0.12, 0.3, rng.randf_range(4.0, 9.0), Vector3(x, y + 3.0, z), k.m("wood"), false, 6, Vector3(rng.randf_range(-25, 25), 0.0, rng.randf_range(-25, 25)))
	if Land.on():
		# The Root Bridge: living rock the roots never broke, over the only road west.
		var by: float = k.gy(-106.8, -8.4) - 0.6
		Land.put(self, "rl_natural_arch", Vector3(-106.8, by, -8.4), 90.0, Vector3(1.02, 1.05, 0.8))
		for s: float in [-1.0, 1.0]:
			k.collider(self, Vector3(3.6, 7.0, 3.0), Vector3(-106.8, by + 3.0, -8.4 + s * 7.6))
		var span := Node3D.new()   # the camera stays under the span instead of inside it
		span.position = Vector3(-106.8, by, -8.4)
		add_child(span)
		k.camera_blocker(span, Vector3(5.6, 5.0, 19.0), Vector3(0.0, 7.6, 0.0))
	# Ancient Way portal in the north wall of the gorge (the stair down to the Sanctum).
	var ap := Vector3(-112.0, k.gy(-112.0, -11.0) - 0.1, -12.6)
	k.box(self, Vector3(6.0, 6.0, 2.0), ap + Vector3(0.0, 3.0, -1.6), k.m("granite_dark"))
	if Monuments.SR("sr_way_portal"):
		Monuments.place(self, "sr_way_portal", ap + Vector3(0.0, 0.0, -0.9), 180.0, 1.0)
	elif Monuments.place(self, "arch", ap + Vector3(0.0, 0.0, -0.5), 0.0, 0.62) == null:
		k.arch(self, ap + Vector3(0.0, 0.0, -0.4), 0.0, 3.0, 4.0, 1.2, k.m("granite_pale"), 0.9)
	k.box(self, Vector3(3.0, 4.0, 0.2), ap + Vector3(0.0, 2.0, -0.9), k.m("black"), false)
	r.door(self, "ancient_way_gorge", ap + Vector3(0.0, 0.0, -0.3), 0.0, Vector3(3.0, 4.0, 0.4), k.m("granite"), k.m("bronze"), "sink")
	k.inscription(self, ap + Vector3(0.0, 6.4, 0.35), 0.0, "THE ANCIENT WAY", Vector2(4.2, 0.7), 60)
	k.brazier(self, ap + Vector3(-2.6, 0.0, 1.4), true, false, 0.8)
	k.brazier(self, ap + Vector3(2.6, 0.0, 1.4), true, false, 0.8)
	r.interact(self, ap + Vector3(0.0, 0.0, 1.2), "Descend", "the Ancient Way", func(gm):
		gm.fade_transition(func():
			gm._place_player(Vector3(-12.0, -24.0 + 1.0, 4.0), -PI * 0.5)
			gm.show_toast("The Ancient Way winds down through the rock to the Guardian's Sanctum.")), {
		"id": "ancient_way:gorge",
		"condition": func() -> bool: return r.door_open("ancient_way_gorge"),
		"blocked": "An Order door, sealed from the far side."})
	_build_waygate()

# ======================================================================== ANCIENT WAY TO VARETH ==
## The gorge ends at a cliff (terrain x ~ -121). The Waygate stands in the cliff face; behind it
## the Ancient Way runs west inside the mountain (terrain there is 60 m+ above), descending past
## Order arches to a sealed far door where Vareth's green light leaks through. Walking in
## completes the region; there is no black-screen teleport.
const WAY_X0 := -121.2        # gate plane
const WAY_X1 := -150.0        # far door
const WAY_Z := -12.0
const WAY_W := 6.0
const WAY_DROP := 3.6
var way_top := 0.0

func _build_waygate() -> void:
	way_top = k.gy(-119.0, WAY_Z) + 0.05
	var top := way_top
	r.add_zone("The Ancient Way", Vector3(WAY_X1 - 2.0, top - WAY_DROP - 2.0, WAY_Z - 5.0), Vector3(WAY_X0 + 0.5, top + 10.0, WAY_Z + 5.0))
	# Approach: broad landing steps up from the gorge floor to the gate.
	k.stairs(self, Vector3(-114.0, k.gy(-114.0, WAY_Z), WAY_Z), Vector3(-117.6, top, WAY_Z), 4.4, k.m("paving"))
	k.box(self, Vector3(3.8, 3.0, WAY_W + 0.4), Vector3(-119.4, top - 1.5, WAY_Z), k.m("paving"))
	var wp := Vector3(WAY_X0, top, WAY_Z)
	# The gate: a great pointed Order arch set into the cliff, a heavy surround, the inscription.
	if Monuments.place(self, "arch", wp + Vector3(0.6, 0.0, 0.0), 90.0, 1.1) == null:
		k.arch(self, wp + Vector3(0.6, 0.0, 0.0), 90.0, 6.0, 7.0, 1.6, k.m("granite_pale"), 1.2)
	for side in [-1.0, 1.0]:
		k.box(self, Vector3(2.4, 14.0, 3.0), wp + Vector3(-0.2, 7.0, side * (WAY_W * 0.5 + 2.6)), k.m("granite_dark"))
	k.box(self, Vector3(2.4, 4.0, WAY_W + 8.2), wp + Vector3(-0.2, 12.0, 0.0), k.m("granite_dark"))
	k.inscription(self, wp + Vector3(1.05, 10.9, 0.0), 90.0, "THE WAY TO VARETH", Vector2(6.0, 0.9), 84)
	for side in [-1.0, 1.0]:
		if Monuments.place(self, "founder_planted", Vector3(-116.0, k.gy(-116.0, WAY_Z + side * 4.6), WAY_Z + side * 4.6), 90.0 - side * 14.0, 0.5) == null:
			k.statue(self, wp + Vector3(1.6, 0.0, side * 4.2), 90.0, "lowered", k.m("granite_pale"), 1.1)
		k.brazier(self, wp + Vector3(1.8, 0.0, side * 2.4), true, false, 0.9)
	r.door(self, "vareth_waygate", wp + Vector3(0.1, 0.0, 0.0), 90.0, Vector3(4.4, 6.0, 0.5), k.m("bronze"), k.m("corrupt_dim"), "lift")
	k.light(self, wp + Vector3(3.0, 4.0, 0.0), Color("#c9a0ff"), 0.6, 9.0)
	# The tunnel: floor, walls, vault, descending stair, arches, braziers.
	var x_stair0 := WAY_X0 - 8.0
	var x_stair1 := WAY_X0 - 18.0
	k.box(self, Vector3(8.4, 1.0, WAY_W), Vector3(WAY_X0 - 4.0, top - 0.5, WAY_Z), k.m("paving"))
	k.stairs(self, Vector3(x_stair0, top, WAY_Z), Vector3(x_stair1, top - WAY_DROP, WAY_Z), WAY_W, k.m("paving"))
	# Walking back up from Vareth: the landing slab's edge stood 7 cm proud of the stair ramp and
	# stopped Kael. A short, slightly steeper bridge slab meets the landing edge flush.
	var edge_x := WAY_X0 - 8.2
	var slope := WAY_DROP / (x_stair0 - x_stair1)
	var low_x := edge_x - 1.2
	var low_y := top - (x_stair0 - low_x) * slope
	var ang := atan2(top + 0.005 - low_y, edge_x - low_x)
	var mid := Vector2((edge_x + low_x) * 0.5, (top + 0.005 + low_y) * 0.5)
	k.collider(self, Vector3(Vector2(edge_x - low_x, top - low_y).length(), 0.2, WAY_W), Vector3(mid.x + 0.1 * sin(ang), mid.y - 0.1 * cos(ang), WAY_Z), Vector3(0.0, 0.0, rad_to_deg(ang)))
	k.box(self, Vector3(WAY_X0 - 18.0 - WAY_X1 + 0.4, 1.0, WAY_W), Vector3((x_stair1 + WAY_X1) * 0.5, top - WAY_DROP - 0.5, WAY_Z), k.m("paving"))
	var len := WAY_X0 - WAY_X1
	var mid_x := (WAY_X0 + WAY_X1) * 0.5
	for side in [-1.0, 1.0]:
		k.box(self, Vector3(len, 12.0, 1.0), Vector3(mid_x, top - WAY_DROP + 5.0, WAY_Z + side * (WAY_W * 0.5 + 0.5)), k.m("granite"))
	k.box(self, Vector3(len, 1.0, WAY_W + 2.0), Vector3(mid_x, top + 8.0, WAY_Z), k.m("archive_dark"))
	# The far end opens onto Vareth: a frame around a 4.4 m doorway instead of a solid end wall.
	for side in [-1.0, 1.0]:
		k.box(self, Vector3(1.0, 12.0, (WAY_W + 2.0 - 4.4) * 0.5), Vector3(WAY_X1 - 0.5, top - WAY_DROP + 5.0, WAY_Z + side * (2.2 + (WAY_W + 2.0 - 4.4) * 0.25)), k.m("granite_dark"))
	k.box(self, Vector3(1.0, 6.0, 4.4), Vector3(WAY_X1 - 0.5, top - WAY_DROP + 9.0, WAY_Z), k.m("granite_dark"))
	for i in range(5):
		var ax := WAY_X0 - 3.0 - i * 6.0
		var floor_y := top if ax > x_stair0 else (top - WAY_DROP if ax < x_stair1 else lerpf(top, top - WAY_DROP, (x_stair0 - ax) / (x_stair0 - x_stair1)))
		Monuments.place(self, "arch", Vector3(ax, floor_y, WAY_Z), 90.0, 0.78)
		if i % 2 == 0:
			for side in [-1.0, 1.0]:
				k.brazier(self, Vector3(ax - 1.4, floor_y, WAY_Z + side * 2.3), true, false, 0.7)
	# The far door: sealed, Vareth's green light leaking round its edges.
	var fd := Vector3(WAY_X1 + 0.1, top - WAY_DROP, WAY_Z)
	# The far door sinks open once Kael has taken the Way (W1 is a walk, not a scene change).
	r.door(self, "vareth_far", fd + Vector3(-0.3, 0.0, 0.0), 90.0, Vector3(4.4, 6.0, 0.6), k.m("bronze"), k.flat(Color("#2e6a3a"), 0.9, 0.0, Color("#7fe08a"), 1.2), "sink")
	k.light(self, fd + Vector3(2.0, 3.0, 0.0), Color("#8fe0a0"), 1.6, 12.0)
	k.inscription(self, fd + Vector3(0.75, 7.0, 0.0), -90.0, "VARETH", Vector2(3.0, 0.8), 90)
	k.light(self, Vector3(WAY_X0 - 6.0, top + 5.0, WAY_Z), Color("#ffc890"), 0.8, 12.0)
	# Region pass 4: the tunnel is a vault of the Order: pilasters along both walls, pointed ribs.
	if RegionDress.on():
		RegionDress.dress_room(self, Vector3(mid_x, top - WAY_DROP, WAY_Z), Vector3(len, WAY_DROP + 7.5, WAY_W),
			[{"side": "e", "center": 0.0, "width": 7.0}, {"side": "w", "center": 0.0, "width": 7.0}])
	r.interact(self, wp + Vector3(2.0, 0.0, 0.0), "Walk", "the Ancient Way to Vareth", func(gm): _walk_into_way(), {
		"id": "route:vareth", "radius": 3.0, "color": Color("#c9a0ff"),
		"condition": func() -> bool: return r.door_open("vareth_waygate") and not GameState.has_flag("zone.vareth_gorge.reached"),
		"blocked": "The Waygate is sealed with the Guardian's mark. Only she can open it."})
	# Sealed gate: block the tunnel until the Guardian opens the way.
	way_block = k.collider(self, Vector3(1.0, 8.0, WAY_W), wp + Vector3(-0.6, 4.0, 0.0))

var way_block: Node3D

## Interact at the gate: Kael walks through it and onto the head of the descent (no fade).
func _walk_into_way() -> void:
	var top := way_top
	var pts: Array = [Vector3(WAY_X0 - 1.0, top + 1.2, WAY_Z), Vector3(WAY_X0 - 6.5, top + 1.2, WAY_Z)]
	g.play_motion(pts, 2.2, func(): _leave_for_vareth(), [], Vector3.LEFT)

func _leave_for_vareth() -> void:
	if GameState.has_flag("zone.vareth_gorge.reached"):
		return
	GameState.set_flag("zone.vareth_gorge.reached")
	g.camera_yaw = PI * 0.5   # look down the Way, toward Vareth
	g.set_checkpoint(g.player.global_position, PI * 0.5, "The Ancient Way")
	g.show_title_card("THE LAST SANCTUARY: COMPLETE")
	g.show_toast("The Ancient Way runs west toward Vareth.", Color("#c9a0ff"), 4.0)
	g.play_chime(0.6)
	g.save_now("")
	# The far door sinks and Vareth's light floods the end of the Way. --no-vareth keeps it shut.
	if g.get("vareth") != null:
		GameState.set_flag("door.vareth_far.open")

func tick(_delta: float) -> void:
	# Saves from before Vareth was walkable already hold the "reached" flag: open the far door for them too.
	if GameState.has_flag("zone.vareth_gorge.reached") and not GameState.has_flag("door.vareth_far.open") and g.get("vareth") != null:
		GameState.set_flag("door.vareth_far.open")
	if way_block != null:
		var open: bool = r.door_open("vareth_waygate")
		for c in way_block.get_children():
			if c is CollisionShape3D:
				(c as CollisionShape3D).disabled = open
	# Walking in past the gate counts as taking the Way, as much as the interaction does.
	if is_instance_valid(g.player) and not GameState.has_flag("zone.vareth_gorge.reached"):
		var p: Vector3 = g.player.global_position
		if p.x < WAY_X0 - 5.0 and absf(p.z - WAY_Z) < WAY_W and p.y > way_top - WAY_DROP - 2.0 and p.y < way_top + 6.0:
			_leave_for_vareth()

func refresh() -> void:
	for i in range(statues.size()):
		var root: Node3D = statues[i]
		root.rotation_degrees.y = _yaw_for(_statue_dir(i))
		_update_blade(i)
	if seventh_sword != null:
		seventh_sword.visible = GameState.has_flag("seven_blades.sword_placed")
	if seventh_hilt != null:
		seventh_hilt.visible = GameState.has_flag("seven_blades.sword_placed")
	if roots_holder != null and GameState.has_flag("path.woods_roots.cut") and roots_holder.visible:
		roots_holder.visible = false
		for c in roots_holder.get_children():
			if c is StaticBody3D:
				c.queue_free()
	if shrine_lid != null and GameState.has_flag("puzzle.woods_stones.solved") and not lid_open:
		lid_open = true
		create_tween().tween_property(shrine_lid, "position", shrine_lid.position + Vector3(-1.9, -0.2, 0.0), 1.2)
	for j in range(waystones.size()):
		var n: Node3D = waystones[j]["node"]
		n.rotation_degrees.y = _yaw_for(_stone_dir(j))
		(waystones[j]["eye"] as MeshInstance3D).material_override = k.m("glow_gold") if _stone_dir(j) == int(waystones[j]["dir"]) else k.m("glow_cold")
		Monuments.set_runes(waystones[j].get("body"), _stone_dir(j) == int(waystones[j]["dir"]), Color("#5ae890"))

## Region pass: a ruined hermit's chapel among the trees between the road and the shrine.
func _region_woods() -> void:
	if not Monuments.SR("sr_hermitage"):
		return
	var holder := Node3D.new()
	holder.position = k.seat(Vector3(-82.0, 0.0, -17.0), -0.2)
	holder.rotation_degrees.y = 25.0
	add_child(holder)
	Monuments.place(holder, "sr_hermitage", Vector3.ZERO, 0.0, 1.0)
	k.collider(holder, Vector3(6.4, 5.0, 0.8), Vector3(0.0, 2.5, -4.0))
	for sx in [-1.0, 1.0]:
		k.collider(holder, Vector3(0.8, 2.6, 8.0), Vector3(sx * 3.0, 1.3, 0.0))
	k.light(holder, Vector3(0.0, 1.6, -2.6), Color("#ffb468"), 0.7, 6.0)
	# Region pass 4: the woods were a hamlet once. Two ruined cottages under the firs, and the
	# Order's wayshrines along the path to the Woodland Shrine.
	RegionDress.ruin_house(self, k, 0, k.seat(Vector3(-87.0, 0.0, -24.0), -0.25), 75.0)
	RegionDress.ruin_house(self, k, 1, k.seat(Vector3(-90.0, 0.0, -53.0), -0.25), 60.0)
	RegionDress.wayshrine(self, k, k.seat(Vector3(-79.0, 0.0, -29.5), -0.1), -90.0)
	RegionDress.wayshrine(self, k, k.seat(Vector3(-86.0, 0.0, -3.0), -0.1), -120.0)
