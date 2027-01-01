extends RefCounted
## Every squad enemy as data; foe.gd plays them. docs/combat/ADDING_CONTENT.md explains how to add one.
##   arch   basic | heavy | agile | ranged | corrupted | elite (the role it fills in a fight)
##   mass   < 0.9 is thrown by any heavy blow, >= 2 shrugs off everything until its poise breaks
##   brain  which engage behaviour foe.gd uses

# hits: [[start s, end s, damage, range m, arc deg], ...] measured from the start of the attack.
# tell = anticipation length (the clip is retimed so its strike frame lands on the first hit).
# kind: "melee" | "proj" | "aoe" | "special". unblockable = red tell, must be dodged.
const TYPES := {
	"hollowed_knight": {"arch": "basic", "name": "Hollowed Knight", "region": "sanctuary", "hp": 184.0, "poise": 90.0, "speed": 2.50, "run": 5.37, "radius": 0.45, "height": 2.0,
		"mass": 1.0, "mat": "metal", "xp": 22, "pref": 2.3, "aggro": 15.0, "brain": "knight", "turn": 6.0, "eye": Color("#ffb070"),
		"attacks": [
			{"id": "combo", "clip": "Attack1", "tell": 0.6, "hits": [[0.6, 0.72, 11.0, 2.5, 90.0], [1.05, 1.17, 13.0, 2.6, 90.0]], "dur": 1.75, "w": 3.0, "cd": 1.09, "min": 0.0, "max": 2.8, "lunge": 2.4},
			{"id": "thrust", "clip": "Attack2", "tell": 0.75, "hits": [[0.75, 0.88, 15.0, 3.2, 40.0]], "dur": 1.5, "w": 2.0, "cd": 1.36, "min": 1.6, "max": 3.6, "lunge": 4.0},
			{"id": "bash", "clip": "Special", "tell": 0.55, "hits": [[0.55, 0.66, 10.0, 2.0, 70.0]], "dur": 1.2, "w": 1.0, "cd": 2.72, "min": 0.0, "max": 2.2, "lunge": 2.0, "heavy": true, "poise_hit": 0.0},
		]},
	"frostbound_archer": {"arch": "ranged", "name": "Frostbound Archer", "region": "sanctuary", "hp": 64.0, "poise": 18.0, "speed": 3.25, "run": 6.34, "radius": 0.38, "height": 2.15,
		"mass": 0.6, "mat": "flesh", "xp": 18, "pref": 11.0, "aggro": 22.0, "brain": "archer", "turn": 8.0, "eye": Color("#a8e8ff"),
		"attacks": [
			{"id": "arrow", "clip": "Attack1", "tell": 0.85, "kind": "proj", "dmg": 9.0, "dur": 1.4, "w": 3.0, "cd": 1.22, "min": 4.0, "max": 20.0, "speed": 24.0},
			{"id": "charged", "clip": "Attack2", "tell": 1.5, "kind": "proj", "dmg": 19.0, "dur": 2.0, "w": 1.2, "cd": 4.08, "min": 6.0, "max": 22.0, "speed": 34.0, "unblockable": true, "pierce": true},
			{"id": "frost_trap", "clip": "Special", "tell": 0.7, "kind": "aoe", "dmg": 8.0, "dur": 1.2, "w": 1.0, "cd": 5.44, "min": 3.0, "max": 14.0, "radius": 2.2, "delay": 1.1, "at_target": true},
			{"id": "kick", "clip": "Attack3", "tell": 0.45, "hits": [[0.45, 0.55, 7.0, 1.9, 80.0]], "dur": 0.9, "w": 2.0, "cd": 1.70, "min": 0.0, "max": 2.0, "lunge": 1.0, "knock": 8.0},
		]},
	"oathbreaker_sentinel": {"arch": "heavy", "name": "Oathbreaker Sentinel", "region": "sanctuary", "hp": 360.0, "poise": 140.0, "speed": 1.88, "run": 3.17, "radius": 1.05, "height": 4.2,
		"mass": 4.0, "mat": "stone", "xp": 60, "pref": 3.6, "aggro": 16.0, "brain": "golem", "turn": 2.2, "armor": 90.0, "eye": Color("#ffcf70"),
		"attacks": [
			{"id": "overhead", "clip": "Attack1", "tell": 1.25, "hits": [[1.25, 1.4, 34.0, 4.4, 34.0]], "dur": 2.6, "w": 2.0, "cd": 2.04, "min": 0.0, "max": 4.2, "lunge": 1.5, "unblockable": true, "heavy": true, "shock": 2.6},
			{"id": "sweep", "clip": "Attack2", "tell": 1.0, "hits": [[1.0, 1.25, 24.0, 4.6, 200.0]], "dur": 2.2, "w": 2.0, "cd": 2.04, "min": 0.0, "max": 4.2, "heavy": true},
			{"id": "slam", "clip": "Special", "tell": 1.35, "kind": "aoe", "dmg": 28.0, "dur": 2.6, "w": 1.4, "cd": 4.76, "min": 0.0, "max": 6.0, "radius": 4.6, "delay": 0.0, "unblockable": true},
		]},
	"pale_wraith": {"arch": "agile", "name": "Pale Wraith", "region": "sanctuary", "hp": 88.0, "poise": 34.0, "speed": 4.00, "run": 7.32, "radius": 0.4, "height": 2.4,
		"mass": 0.7, "mat": "spirit", "xp": 24, "pref": 3.0, "aggro": 16.0, "brain": "wraith", "turn": 9.0, "float": 0.35, "eye": Color("#d8f4ff"),
		"attacks": [
			{"id": "rend", "clip": "Attack1", "tell": 0.42, "hits": [[0.42, 0.52, 9.0, 2.6, 100.0], [0.72, 0.82, 9.0, 2.6, 100.0]], "dur": 1.3, "w": 3.0, "cd": 0.95, "min": 0.0, "max": 2.8, "lunge": 3.0},
			{"id": "wail", "clip": "Special", "tell": 1.0, "kind": "aoe", "dmg": 14.0, "dur": 2.6, "w": 1.0, "cd": 4.76, "min": 0.0, "max": 3.5, "radius": 3.6, "delay": 0.0, "unblockable": true, "vuln": 1.4},
			{"id": "lance", "clip": "Attack2", "tell": 0.7, "kind": "proj", "dmg": 10.0, "dur": 1.2, "w": 1.5, "cd": 2.38, "min": 4.0, "max": 14.0, "speed": 18.0},
		]},
	"rootbound_stalker": {"arch": "agile", "name": "Rootbound Stalker", "region": "vareth", "hp": 100.0, "poise": 26.0, "speed": 4.50, "run": 9.76, "radius": 0.5, "height": 1.3,
		"mass": 0.7, "mat": "wood", "xp": 18, "pref": 5.0, "aggro": 14.0, "brain": "stalker", "turn": 10.0, "eye": Color("#9cff7a"),
		"attacks": [
			{"id": "claws", "clip": "Attack1", "tell": 0.38, "hits": [[0.38, 0.46, 7.0, 2.2, 90.0], [0.6, 0.68, 7.0, 2.2, 90.0], [0.86, 0.96, 9.0, 2.4, 90.0]], "dur": 1.35, "w": 3.0, "cd": 1.22, "min": 0.0, "max": 2.4, "lunge": 2.2},
			{"id": "pounce", "clip": "Leap", "tell": 0.55, "hits": [[0.75, 0.95, 14.0, 2.0, 120.0]], "dur": 1.5, "w": 2.0, "cd": 2.38, "min": 3.5, "max": 9.0, "leap": true, "unblockable": true, "miss_recover": 1.3},
		]},
	"blightmaw": {"arch": "heavy", "name": "Blightmaw", "region": "vareth", "hp": 260.0, "poise": 90.0, "speed": 3.00, "run": 6.10, "radius": 1.1, "height": 2.2,
		"mass": 3.0, "mat": "wood", "xp": 45, "pref": 4.0, "aggro": 18.0, "brain": "beast", "turn": 3.0, "eye": Color("#ffb040"),
		"attacks": [
			{"id": "bite", "clip": "Attack1", "tell": 0.55, "hits": [[0.55, 0.68, 18.0, 3.4, 60.0]], "dur": 1.3, "w": 3.0, "cd": 1.09, "min": 0.0, "max": 3.4, "lunge": 2.5},
			{"id": "charge", "clip": "Charge", "tell": 1.0, "kind": "special", "dmg": 24.0, "dur": 3.2, "w": 2.0, "cd": 4.08, "min": 5.0, "max": 16.0, "unblockable": true, "heavy": true},
			{"id": "tackle", "clip": "Attack2", "tell": 0.8, "hits": [[0.8, 0.98, 20.0, 3.2, 70.0]], "dur": 1.6, "w": 1.5, "cd": 2.04, "min": 1.5, "max": 4.0, "lunge": 5.0, "heavy": true},
			{"id": "stomp", "clip": "Special", "tell": 1.0, "kind": "aoe", "dmg": 18.0, "dur": 2.0, "w": 1.0, "cd": 4.08, "min": 0.0, "max": 3.0, "radius": 3.6, "delay": 0.0, "unblockable": true},
		]},
	"thornbound": {"arch": "heavy", "name": "Thornbound", "region": "vareth", "hp": 320.0, "poise": 120.0, "speed": 2.00, "run": 3.17, "radius": 0.95, "height": 3.9,
		"mass": 3.5, "mat": "wood", "xp": 60, "pref": 4.5, "aggro": 17.0, "brain": "thornbound", "turn": 2.6, "eye": Color("#ffb84a"),
		"attacks": [
			{"id": "sweep", "clip": "Attack1", "tell": 0.95, "hits": [[0.95, 1.2, 22.0, 4.4, 180.0]], "dur": 2.1, "w": 2.5, "cd": 1.63, "min": 0.0, "max": 4.2, "heavy": true},
			{"id": "eruption", "clip": "Special", "tell": 1.0, "kind": "roots", "dmg": 20.0, "dur": 2.2, "w": 2.0, "cd": 3.40, "min": 3.0, "max": 14.0, "radius": 1.6, "delay": 0.9, "unblockable": true},
			{"id": "thorn_ring", "clip": "Attack2", "tell": 1.2, "kind": "ring", "dmg": 16.0, "dur": 2.2, "w": 1.2, "cd": 5.44, "min": 0.0, "max": 6.0, "radius": 1.4, "delay": 1.0, "unblockable": true},
		]},
	"blightcaller": {"arch": "ranged", "name": "Blightcaller", "region": "vareth", "hp": 88.0, "poise": 28.0, "speed": 3.00, "run": 5.37, "radius": 0.42, "height": 2.3,
		"mass": 0.8, "mat": "wood", "xp": 30, "pref": 11.0, "aggro": 20.0, "brain": "caller", "turn": 6.0, "eye": Color("#8aff6a"),
		"attacks": [
			{"id": "orb", "clip": "Attack1", "tell": 0.8, "kind": "proj", "dmg": 10.0, "dur": 1.4, "w": 3.0, "cd": 1.36, "min": 3.0, "max": 20.0, "speed": 14.0, "homing": 1.6},
			{"id": "blight_zone", "clip": "Special", "tell": 1.0, "kind": "zone", "dmg": 4.0, "dur": 1.6, "w": 1.5, "cd": 6.12, "min": 3.0, "max": 16.0, "radius": 2.8, "delay": 0.8, "linger": 5.0, "at_target": true},
			{"id": "empower", "clip": "Cast", "tell": 1.6, "kind": "buff", "dur": 2.2, "w": 2.0, "cd": 8.16, "min": 0.0, "max": 30.0},
		]},
	# CORRUPTED: a robed keeper the darkness has emptied. Uses the same fragment Kael carries: its
	# touch adds corruption and drinks Umbra, and it hesitates before a Kael who is half gone.
	"hollow_acolyte": {"arch": "corrupted", "name": "Hollow Acolyte", "region": "aetherion", "hp": 104.0, "poise": 34.0, "speed": 3.00, "run": 5.86, "radius": 0.42, "height": 2.25,
		"mass": 0.8, "mat": "flesh", "xp": 34, "pref": 6.5, "aggro": 18.0, "brain": "acolyte", "turn": 7.0, "eye": Color("#c08cff"),
		"attacks": [
			{"id": "scythe", "clip": "Attack1", "tell": 0.6, "hits": [[0.6, 0.72, 13.0, 3.0, 130.0], [1.0, 1.12, 13.0, 3.0, 130.0]], "dur": 1.7, "w": 3.0, "cd": 1.22, "min": 0.0, "max": 3.2, "lunge": 3.0, "taint": 1.5, "drink": 12.0},
			{"id": "shade_orb", "clip": "Attack2", "tell": 0.8, "kind": "proj", "dmg": 11.0, "dur": 1.4, "w": 2.6, "cd": 1.77, "min": 4.5, "max": 18.0, "speed": 13.0, "homing": 1.8, "taint": 1.0},
			{"id": "grasp", "clip": "Special", "tell": 0.95, "kind": "grasp", "dmg": 8.0, "dur": 1.6, "w": 1.6, "cd": 5.44, "min": 3.5, "max": 11.0, "unblockable": true, "taint": 2.0},
		]},
	# ELITE: an Order captain still holding its post. Guards, answers a blocked blow at once, breaks
	# into a longer chain when wounded, and leads whoever stands with it.
	"oathbound_captain": {"arch": "elite", "name": "Oathbound Captain", "region": "aetherion", "hp": 420.0, "poise": 150.0, "speed": 3.00, "run": 6.59, "radius": 0.55, "height": 2.45,
		"mass": 1.7, "mat": "metal", "xp": 90, "pref": 2.8, "aggro": 18.0, "brain": "captain", "turn": 6.5, "armor": 70.0, "eye": Color("#ffd890"),
		"attacks": [
			{"id": "combo", "clip": "Attack1", "tell": 0.62, "hits": [[0.62, 0.74, 15.0, 3.0, 110.0], [1.05, 1.17, 15.0, 3.0, 110.0], [1.6, 1.74, 20.0, 3.2, 90.0]], "dur": 2.4, "w": 3.0, "cd": 1.22, "min": 0.0, "max": 3.2, "lunge": 3.0},
			{"id": "impale", "clip": "Attack2", "tell": 0.85, "hits": [[0.85, 1.0, 26.0, 4.4, 34.0]], "dur": 1.8, "w": 2.0, "cd": 2.72, "min": 1.8, "max": 6.0, "lunge": 8.0, "unblockable": true, "heavy": true},
			{"id": "leap", "clip": "Leap", "tell": 0.7, "hits": [[1.05, 1.2, 28.0, 2.6, 140.0]], "dur": 2.2, "w": 1.6, "cd": 4.08, "min": 4.5, "max": 10.0, "leap": true, "unblockable": true, "heavy": true, "shock": 2.8},
			{"id": "counter", "clip": "Special", "tell": 0.34, "hits": [[0.34, 0.46, 18.0, 3.0, 120.0]], "dur": 1.0, "w": 0.0, "cd": 1.02, "min": 0.0, "max": 3.2, "lunge": 3.0, "heavy": true},
			{"id": "order", "clip": "Cast", "tell": 1.4, "kind": "buff", "dur": 2.0, "w": 1.2, "cd": 10.88, "min": 0.0, "max": 30.0},
		]},
	# ------------------------------------------------ Ashen Reach
	# A covered soldier: shield up, in line, and gone when the line is broken. They were never asked to die here.
	"ash_soldier": {"arch": "basic", "name": "Covered Soldier", "region": "ashen", "hp": 205.0, "poise": 96.0, "speed": 2.60, "run": 5.40, "radius": 0.45, "height": 2.05,
		"mass": 1.1, "mat": "metal", "xp": 30, "pref": 2.4, "aggro": 16.0, "brain": "soldier", "turn": 6.0, "yields": 0.24, "eye": Color("#ffb070"),
		"attacks": [
			{"id": "cut", "clip": "Attack1", "tell": 0.6, "hits": [[0.6, 0.72, 13.0, 2.6, 90.0], [1.05, 1.17, 14.0, 2.6, 90.0]], "dur": 1.7, "w": 3.0, "cd": 1.1, "min": 0.0, "max": 2.8, "lunge": 2.6},
			{"id": "thrust", "clip": "Attack2", "tell": 0.72, "hits": [[0.72, 0.85, 17.0, 3.2, 40.0]], "dur": 1.5, "w": 2.0, "cd": 1.4, "min": 1.6, "max": 3.8, "lunge": 4.4},
			{"id": "bash", "clip": "Special", "tell": 0.55, "hits": [[0.55, 0.66, 10.0, 2.0, 70.0]], "dur": 1.2, "w": 1.2, "cd": 3.0, "min": 0.0, "max": 2.2, "lunge": 2.4, "heavy": true, "knock": 8.0},
		]},
	# Heats the ground from a distance; close to, he only has the pipe.
	"ash_bellows": {"arch": "ranged", "name": "Bellows-man", "region": "ashen", "hp": 120.0, "poise": 44.0, "speed": 2.50, "run": 4.60, "radius": 0.50, "height": 2.05,
		"mass": 1.2, "mat": "flesh", "xp": 32, "pref": 9.0, "aggro": 20.0, "brain": "caller", "turn": 5.0, "eye": Color("#ff9a50"),
		"attacks": [
			{"id": "gout", "clip": "Attack1", "tell": 0.85, "kind": "proj", "dmg": 11.0, "dur": 1.5, "w": 2.4, "cd": 1.7, "min": 3.0, "max": 17.0, "speed": 17.0},
			{"id": "heat", "clip": "Special", "tell": 1.0, "kind": "zone", "dmg": 5.0, "dur": 1.7, "w": 2.2, "cd": 5.0, "min": 3.0, "max": 16.0, "radius": 2.6, "delay": 1.1, "linger": 4.5, "at_target": true},
			{"id": "vent", "clip": "Attack2", "tell": 0.7, "kind": "aoe", "dmg": 14.0, "dur": 1.6, "w": 2.0, "cd": 3.4, "min": 0.0, "max": 3.0, "radius": 3.2, "delay": 0.0, "unblockable": true},
		]},
	"slag_hound": {"arch": "agile", "name": "Slag Hound", "region": "ashen", "hp": 128.0, "poise": 34.0, "speed": 4.40, "run": 9.40, "radius": 0.55, "height": 1.4,
		"mass": 0.9, "mat": "stone", "xp": 24, "pref": 4.6, "aggro": 16.0, "brain": "stalker", "turn": 9.0, "eye": Color("#ff8a3c"),
		"attacks": [
			{"id": "maul", "clip": "Attack1", "tell": 0.42, "hits": [[0.42, 0.50, 9.0, 2.2, 90.0], [0.64, 0.72, 9.0, 2.2, 90.0], [0.92, 1.02, 12.0, 2.5, 90.0]], "dur": 1.4, "w": 3.0, "cd": 1.3, "min": 0.0, "max": 2.5, "lunge": 2.6},
			{"id": "pounce", "clip": "Leap", "tell": 0.6, "hits": [[0.8, 1.0, 17.0, 2.1, 120.0]], "dur": 1.6, "w": 2.0, "cd": 2.6, "min": 3.5, "max": 9.0, "leap": true, "unblockable": true, "miss_recover": 1.4, "shock": 2.2},
		]},
	# The Smiling do not hit. They hold on.
	"smiling_a": {"arch": "basic", "name": "The Smiling", "region": "ashen", "hp": 84.0, "poise": 26.0, "speed": 1.70, "run": 2.90, "radius": 0.40, "height": 1.9,
		"mass": 0.7, "mat": "flesh", "xp": 6, "pref": 1.6, "aggro": 14.0, "brain": "smiling", "turn": 5.0, "eye": Color("#ffe8c8"),
		"attacks": [
			{"id": "hold", "clip": "Special", "tell": 0.75, "hits": [[0.75, 0.95, 3.0, 1.9, 110.0]], "dur": 1.7, "w": 3.0, "cd": 1.6, "min": 0.0, "max": 2.0, "lunge": 2.0, "holds": 1.6, "unblockable": true},
		]},
	"smiling_b": {"arch": "basic", "name": "The Smiling", "region": "ashen", "hp": 84.0, "poise": 26.0, "speed": 1.60, "run": 2.70, "radius": 0.40, "height": 1.8,
		"mass": 0.7, "mat": "flesh", "xp": 6, "pref": 1.6, "aggro": 14.0, "brain": "smiling", "turn": 5.0, "eye": Color("#ffe8c8"),
		"attacks": [
			{"id": "hold", "clip": "Special", "tell": 0.75, "hits": [[0.75, 0.95, 3.0, 1.9, 110.0]], "dur": 1.7, "w": 3.0, "cd": 1.6, "min": 0.0, "max": 2.0, "lunge": 2.0, "holds": 1.6, "unblockable": true},
		]},
	# ------------------------------------------------ the Drowned Kingdom
	"drowned_guard": {"arch": "basic", "name": "Drowned Sentinel", "region": "drowned", "hp": 225.0, "poise": 104.0, "speed": 2.30, "run": 5.00, "radius": 0.48, "height": 2.1,
		"mass": 1.2, "mat": "metal", "xp": 34, "pref": 3.2, "aggro": 16.0, "brain": "soldier", "turn": 5.5, "tide": true, "eye": Color("#8fffe8"),
		"attacks": [
			{"id": "sweep", "clip": "Attack1", "tell": 0.7, "hits": [[0.7, 0.86, 15.0, 3.4, 130.0]], "dur": 1.6, "w": 3.0, "cd": 1.2, "min": 0.0, "max": 3.4, "lunge": 2.4},
			{"id": "lance", "clip": "Attack2", "tell": 0.78, "hits": [[0.78, 0.92, 19.0, 4.4, 30.0]], "dur": 1.6, "w": 2.4, "cd": 1.7, "min": 2.0, "max": 5.2, "lunge": 5.0},
			{"id": "undertide", "clip": "Special", "tell": 1.0, "kind": "aoe", "dmg": 15.0, "dur": 1.9, "w": 1.0, "cd": 5.5, "min": 0.0, "max": 4.0, "radius": 3.6, "delay": 0.0, "unblockable": true},
		]},
	"sea_dancer": {"arch": "agile", "name": "Tidebound Dancer", "region": "drowned", "hp": 118.0, "poise": 32.0, "speed": 3.80, "run": 6.60, "radius": 0.42, "height": 2.0,
		"mass": 0.7, "mat": "spirit", "xp": 28, "pref": 3.4, "aggro": 16.0, "brain": "wraith", "turn": 9.0, "eye": Color("#c8f4ff"),
		"attacks": [
			{"id": "turn", "clip": "Attack1", "tell": 0.5, "hits": [[0.5, 0.62, 10.0, 2.6, 160.0], [0.86, 0.98, 10.0, 2.6, 160.0]], "dur": 1.5, "w": 3.0, "cd": 1.1, "min": 0.0, "max": 2.8, "lunge": 3.4},
			{"id": "ribbon", "clip": "Attack2", "tell": 0.75, "kind": "proj", "dmg": 10.0, "dur": 1.3, "w": 1.6, "cd": 2.4, "min": 4.0, "max": 14.0, "speed": 15.0, "homing": 1.2},
			{"id": "embrace", "clip": "Special", "tell": 0.85, "hits": [[0.85, 1.05, 6.0, 2.1, 110.0]], "dur": 1.7, "w": 1.2, "cd": 5.0, "min": 0.0, "max": 2.4, "lunge": 2.6, "holds": 1.2, "unblockable": true},
		]},
	"hollow_diver": {"arch": "heavy", "name": "Hollow Diver", "region": "drowned", "hp": 340.0, "poise": 130.0, "speed": 1.80, "run": 3.20, "radius": 0.62, "height": 2.3,
		"mass": 2.4, "mat": "metal", "xp": 52, "pref": 3.4, "aggro": 16.0, "brain": "golem", "turn": 2.6, "armor": 60.0, "eye": Color("#8fffe8"),
		"attacks": [
			{"id": "hook", "clip": "Attack1", "tell": 0.95, "hits": [[0.95, 1.12, 24.0, 3.4, 150.0]], "dur": 2.0, "w": 2.4, "cd": 1.7, "min": 0.0, "max": 3.4, "lunge": 2.0, "heavy": true},
			{"id": "drop", "clip": "Attack2", "tell": 1.2, "hits": [[1.2, 1.36, 32.0, 3.4, 50.0]], "dur": 2.4, "w": 1.8, "cd": 2.4, "min": 0.0, "max": 3.4, "lunge": 1.6, "heavy": true, "unblockable": true, "shock": 2.6},
			{"id": "breath", "clip": "Special", "tell": 1.1, "kind": "zone", "dmg": 5.0, "dur": 2.0, "w": 1.2, "cd": 6.0, "min": 2.0, "max": 10.0, "radius": 2.8, "delay": 0.8, "linger": 4.0, "at_target": true},
		]},
	"royal_guardian": {"arch": "elite", "name": "Royal Guardian", "region": "drowned", "hp": 470.0, "poise": 160.0, "speed": 2.80, "run": 6.20, "radius": 0.58, "height": 2.5,
		"mass": 1.8, "mat": "metal", "xp": 96, "pref": 3.2, "aggro": 18.0, "brain": "captain", "turn": 6.0, "armor": 70.0, "eye": Color("#ffe0a0"),
		"attacks": [
			{"id": "combo", "clip": "Attack1", "tell": 0.66, "hits": [[0.66, 0.78, 16.0, 3.4, 120.0], [1.10, 1.22, 16.0, 3.4, 120.0], [1.66, 1.80, 22.0, 3.6, 100.0]], "dur": 2.5, "w": 3.0, "cd": 1.3, "min": 0.0, "max": 3.6, "lunge": 3.0},
			{"id": "impale", "clip": "Attack2", "tell": 0.85, "hits": [[0.85, 1.0, 26.0, 4.8, 32.0]], "dur": 1.9, "w": 2.0, "cd": 2.8, "min": 1.8, "max": 6.4, "lunge": 8.0, "unblockable": true, "heavy": true},
			{"id": "leap", "clip": "Leap", "tell": 0.7, "hits": [[1.05, 1.2, 28.0, 2.8, 140.0]], "dur": 2.2, "w": 1.6, "cd": 4.2, "min": 4.5, "max": 10.0, "leap": true, "unblockable": true, "heavy": true, "shock": 3.0},
			{"id": "counter", "clip": "Special", "tell": 0.36, "hits": [[0.36, 0.48, 18.0, 3.2, 120.0]], "dur": 1.0, "w": 0.0, "cd": 1.0, "min": 0.0, "max": 3.4, "lunge": 3.0, "heavy": true},
			{"id": "order", "clip": "Cast", "tell": 1.4, "kind": "buff", "dur": 2.0, "w": 1.0, "cd": 11.0, "min": 0.0, "max": 30.0},
		]},
	"abyssal_stalker": {"arch": "agile", "name": "Abyssal Stalker", "region": "drowned", "hp": 142.0, "poise": 32.0, "speed": 4.60, "run": 9.80, "radius": 0.52, "height": 1.4,
		"mass": 0.8, "mat": "flesh", "xp": 28, "pref": 5.0, "aggro": 16.0, "brain": "stalker", "turn": 10.0, "eye": Color("#7fffe0"),
		"attacks": [
			{"id": "bite", "clip": "Attack1", "tell": 0.40, "hits": [[0.40, 0.48, 9.0, 2.3, 90.0], [0.62, 0.70, 9.0, 2.3, 90.0], [0.90, 1.00, 12.0, 2.5, 90.0]], "dur": 1.4, "w": 3.0, "cd": 1.2, "min": 0.0, "max": 2.6, "lunge": 2.8},
			{"id": "breach", "clip": "Leap", "tell": 0.55, "hits": [[0.75, 0.95, 17.0, 2.1, 120.0]], "dur": 1.5, "w": 2.2, "cd": 2.4, "min": 3.5, "max": 10.0, "leap": true, "unblockable": true, "miss_recover": 1.3},
		]},
	# ------------------------------------------------ the Frostbound Expanse
	# Put at a door. It keeps its shield between itself and you the whole time, and only a heavy blow or a parry moves it.
	"frost_sentinel": {"arch": "basic", "name": "Frozen Sentinel", "region": "frost", "hp": 250.0, "poise": 120.0, "speed": 1.90, "run": 3.60, "radius": 0.52, "height": 2.3,
		"mass": 1.6, "mat": "frost", "xp": 40, "pref": 3.0, "aggro": 13.0, "brain": "ward", "turn": 4.2, "eye": Color("#8fd8ff"),
		"attacks": [
			{"id": "reap", "clip": "Attack1", "tell": 0.78, "hits": [[0.78, 0.92, 17.0, 3.4, 130.0], [1.24, 1.38, 17.0, 3.4, 130.0]], "dur": 1.9, "w": 2.4, "cd": 1.5, "min": 0.0, "max": 3.5, "lunge": 2.0},
			{"id": "pike", "clip": "Attack2", "tell": 0.85, "hits": [[0.85, 1.0, 22.0, 4.6, 28.0]], "dur": 1.7, "w": 2.6, "cd": 1.8, "min": 2.0, "max": 5.2, "lunge": 4.0},
			{"id": "bash", "clip": "Special", "tell": 0.6, "hits": [[0.6, 0.74, 12.0, 2.3, 80.0]], "dur": 1.4, "w": 1.6, "cd": 3.0, "min": 0.0, "max": 2.4, "lunge": 3.4, "heavy": true, "knock": 10.0},
		]},
	# It only hurries while nobody is looking.
	"memory_shade": {"arch": "agile", "name": "Memory Shade", "region": "frost", "hp": 124.0, "poise": 30.0, "speed": 1.30, "run": 8.40, "radius": 0.42, "height": 1.95,
		"mass": 0.7, "mat": "spirit", "xp": 30, "pref": 5.0, "aggro": 18.0, "brain": "unseen", "turn": 9.0, "eye": Color("#c8ecff"),
		"attacks": [
			{"id": "rend", "clip": "Attack1", "tell": 0.55, "hits": [[0.55, 0.67, 12.0, 2.6, 120.0], [0.90, 1.02, 12.0, 2.6, 120.0]], "dur": 1.5, "w": 3.0, "cd": 1.4, "min": 0.0, "max": 2.8, "lunge": 3.2},
			{"id": "pane", "clip": "Attack2", "tell": 0.85, "kind": "proj", "dmg": 12.0, "dur": 1.4, "w": 2.2, "cd": 2.6, "min": 4.0, "max": 15.0, "speed": 16.0, "homing": 0.8},
			{"id": "stare", "clip": "Special", "tell": 1.0, "hits": [[1.0, 1.15, 8.0, 2.2, 100.0]], "dur": 1.9, "w": 1.0, "cd": 6.0, "min": 0.0, "max": 2.4, "lunge": 2.0, "holds": 1.0, "unblockable": true},
		]},
	# The crystal is its armour. Break it and what is underneath is faster, and angry, and soft.
	"crystalbound": {"arch": "heavy", "name": "Crystalbound", "region": "frost", "hp": 370.0, "poise": 140.0, "speed": 1.70, "run": 3.10, "radius": 0.66, "height": 2.35,
		"mass": 2.6, "mat": "frost", "xp": 58, "pref": 3.4, "aggro": 15.0, "brain": "crystal", "turn": 2.6, "armor": 80.0, "eye": Color("#9fd8ff"),
		"attacks": [
			{"id": "fall", "clip": "Attack1", "tell": 1.0, "hits": [[1.0, 1.15, 28.0, 3.4, 60.0]], "dur": 2.2, "w": 2.4, "cd": 1.9, "min": 0.0, "max": 3.5, "lunge": 2.0, "heavy": true, "shock": 2.4},
			{"id": "swing", "clip": "Attack2", "tell": 0.95, "hits": [[0.95, 1.12, 24.0, 3.6, 150.0]], "dur": 2.1, "w": 2.2, "cd": 1.7, "min": 0.0, "max": 3.6, "lunge": 2.0, "heavy": true},
			{"id": "growth", "clip": "Special", "tell": 1.3, "kind": "roots", "dmg": 17.0, "dur": 2.6, "w": 2.0, "cd": 5.0, "min": 3.4, "max": 11.0, "radius": 1.7, "delay": 0.5, "unblockable": true},
		]},
	# It has no blows of its own. What it does is the last thing it saw you do.
	"forgotten_knight": {"arch": "elite", "name": "Forgotten Knight", "region": "frost", "hp": 330.0, "poise": 130.0, "speed": 2.90, "run": 6.40, "radius": 0.50, "height": 2.05,
		"mass": 1.3, "mat": "metal", "xp": 70, "pref": 2.6, "aggro": 17.0, "brain": "mimic", "turn": 7.0, "eye": Color("#bfe6ff"),
		"attacks": [
			{"id": "as_light", "clip": "Attack1", "tell": 0.52, "hits": [[0.52, 0.64, 12.0, 2.9, 120.0], [0.92, 1.04, 12.0, 2.9, 120.0], [1.42, 1.56, 17.0, 3.1, 100.0]], "dur": 2.2, "w": 3.0, "cd": 1.2, "min": 0.0, "max": 3.0, "lunge": 3.0},
			{"id": "as_heavy", "clip": "Attack2", "tell": 0.80, "hits": [[0.80, 0.95, 26.0, 3.4, 70.0]], "dur": 1.8, "w": 2.0, "cd": 1.8, "min": 0.0, "max": 4.4, "lunge": 4.6, "heavy": true},
			{"id": "as_dash", "clip": "Leap", "tell": 0.6, "hits": [[0.95, 1.1, 22.0, 2.6, 130.0]], "dur": 1.9, "w": 1.4, "cd": 3.4, "min": 4.0, "max": 9.5, "leap": true, "heavy": true, "shock": 2.2},
			{"id": "as_shadow", "clip": "Cast", "tell": 0.95, "kind": "fan", "dmg": 11.0, "dur": 1.6, "w": 1.6, "cd": 3.0, "min": 3.4, "max": 15.0, "speed": 17.0},
			{"id": "counter", "clip": "Special", "tell": 0.36, "hits": [[0.36, 0.48, 17.0, 3.0, 120.0]], "dur": 1.0, "w": 0.0, "cd": 1.0, "min": 0.0, "max": 3.2, "lunge": 3.0, "heavy": true},
		]},
	# Keeps its distance, always moving, and blows you off whatever you are standing on.
	"frost_wraith": {"arch": "ranged", "name": "Frost Wraith", "region": "frost", "hp": 132.0, "poise": 36.0, "speed": 3.60, "run": 6.40, "radius": 0.42, "height": 2.1,
		"mass": 0.6, "mat": "spirit", "xp": 32, "pref": 8.5, "aggro": 20.0, "brain": "caller", "turn": 8.0, "float": 0.45, "eye": Color("#b8f0ff"),
		"attacks": [
			{"id": "kick", "clip": "Special", "tell": 0.75, "kind": "gust", "dmg": 8.0, "dur": 1.5, "w": 1.5, "cd": 4.5, "min": 0.0, "max": 4.0, "radius": 4.2, "delay": 0.0},
			{"id": "sleet", "clip": "Attack2", "tell": 0.85, "kind": "fan", "dmg": 10.0, "dur": 1.5, "w": 3.0, "cd": 2.0, "min": 3.0, "max": 18.0, "speed": 18.0},
			{"id": "white", "clip": "Attack1", "tell": 0.95, "kind": "zone", "dmg": 5.0, "dur": 1.6, "w": 1.6, "cd": 6.0, "min": 4.0, "max": 16.0, "radius": 2.6, "delay": 1.0, "linger": 4.0},
		]},
	# ------------------------------------------------ the Hollow Depths
	# Forty miners who agreed with something. They step together, they lift together, and they never raise their voices.
	"the_even": {"arch": "basic", "name": "The Even", "region": "depths", "hp": 215.0, "poise": 90.0, "speed": 2.10, "run": 3.80, "radius": 0.46, "height": 1.85,
		"mass": 1.1, "mat": "flesh", "xp": 34, "pref": 2.6, "aggro": 16.0, "brain": "even", "turn": 5.0, "eye": Color("#ffd08a"),
		"attacks": [
			{"id": "pick", "clip": "Attack1", "tell": 0.85, "hits": [[0.85, 1.0, 22.0, 2.9, 60.0]], "dur": 1.8, "w": 3.0, "cd": 1.6, "min": 0.0, "max": 3.0, "lunge": 2.4, "heavy": true},
			{"id": "both", "clip": "Attack2", "tell": 0.80, "hits": [[0.80, 0.92, 14.0, 2.8, 130.0], [1.25, 1.38, 14.0, 2.8, 130.0]], "dur": 1.9, "w": 2.2, "cd": 1.8, "min": 0.0, "max": 2.9, "lunge": 2.6},
			{"id": "spike", "clip": "Special", "tell": 1.0, "hits": [[1.0, 1.14, 21.0, 3.6, 34.0]], "dur": 2.0, "w": 1.6, "cd": 3.0, "min": 2.0, "max": 5.0, "lunge": 6.0, "unblockable": true},
		]},
	# Never named. They come apart when they are hit and put themselves together again unless they are finished properly.
	"the_undone": {"arch": "corrupted", "name": "The Undone", "region": "depths", "hp": 172.0, "poise": 52.0, "speed": 2.50, "run": 5.60, "radius": 0.44, "height": 1.85,
		"mass": 0.8, "mat": "spirit", "xp": 30, "pref": 2.4, "aggro": 17.0, "brain": "undone", "turn": 7.0, "eye": Color("#d8b48a"),
		"attacks": [
			{"id": "rake", "clip": "Attack1", "tell": 0.6, "hits": [[0.6, 0.72, 12.0, 2.4, 120.0], [1.0, 1.12, 12.0, 2.4, 120.0]], "dur": 1.5, "w": 3.0, "cd": 1.2, "min": 0.0, "max": 2.6, "lunge": 3.0},
			{"id": "drop", "clip": "Attack2", "tell": 0.9, "hits": [[0.9, 1.05, 20.0, 2.6, 80.0]], "dur": 1.6, "w": 1.8, "cd": 2.2, "min": 0.0, "max": 2.8, "lunge": 3.0, "heavy": true},
			{"id": "reach", "clip": "Special", "tell": 0.8, "hits": [[0.8, 0.95, 7.0, 2.2, 90.0]], "dur": 1.7, "w": 1.2, "cd": 5.0, "min": 1.0, "max": 4.0, "lunge": 5.0, "holds": 0.9, "unblockable": true},
		]},
}
