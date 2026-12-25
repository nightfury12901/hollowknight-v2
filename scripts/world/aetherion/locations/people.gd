extends Node3D
## Those who stayed. Five people with something to say, a few others at work, and more of them in the
## streets once the Observatory's glasses have been put right.

const Folk := preload("res://scripts/world/folk.gd")
const BACK := "puzzle.a_align.solved"

var r
var k
var g
var a
var folk

func build() -> void:
	folk = Folk.new()
	add_child(folk)
	folk.setup(r, g)
	var v := func(x: float, y: float, z: float) -> Vector3: return Vector3(x, y, z)
	folk.add("orin", [[v.call(355.4, 93.1, -62.6), "Work", 14.0, 230.0], [v.call(353.0, 93.1, -61.6), "Work", 10.0, 90.0], [v.call(357.4, 93.1, -63.6), "Read", 8.0, 10.0]], {"id": "orin", "title": "Orin Pell", "speed": 1.4})
	folk.add("halden", [[v.call(374.0, 110.05, -120.6), "Read", 24.0, 180.0], [v.call(380.6, 110.05, -124.0), "Idle", 10.0, 40.0]], {"id": "halden", "title": "Keeper Halden", "speed": 0.8})
	folk.add("ione", [[v.call(392.4, 84.0, -24.4), "Read", 18.0, 150.0], [v.call(389.6, 84.0, -22.6), "Idle", 7.0, 190.0]], {"id": "ione", "title": "Ione Marr", "speed": 0.9})
	folk.add("perrin", [[v.call(398.2, 92.06, 79.0), "Idle", 9.0, 230.0], [v.call(397.4, 92.06, 86.6), "Work", 16.0, 160.0]], {"id": "perrin", "title": "Perrin", "speed": 0.8, "not_flag": "npc.perrin.told"})
	folk.add("cass", [[v.call(367.6, 84.06, 46.4), "Work", 14.0, 70.0], [v.call(369.2, 84.06, 43.6), "Idle", 8.0, 0.0]], {"id": "cass", "title": "Cass Renn"})
	# Before the glasses are turned: four, keeping to their own corners.
	folk.add("ae_crew", [[v.call(344.4, 78.0, -24.0), "Work", 20.0, 330.0], [v.call(340.0, 78.0, -19.6), "Idle", 6.0, 200.0]], {"title": "a crane hand", "says": ["It still lifts. There's nothing to lift. I still oil it.", "You came up the road? On purpose?", "They left the crane. They took the hook."]})
	folk.add("ae_scholar", [[v.call(364.6, 84.0, -4.6), "Read", 26.0, 90.0], [v.call(372.0, 84.0, -14.4), "Read", 18.0, 220.0]], {"title": "a reader", "speed": 0.7, "says": ["I'm on the ninth volume. There were forty when they were in order.", "Somebody has been correcting these. In pencil. Kindly."]})
	folk.add("ae_keeper", [[v.call(366.4, 93.05, -72.0), "Sweep", 16.0, 90.0], [v.call(380.6, 93.05, -72.6), "Sweep", 16.0, 270.0]], {"title": "a sweeper", "says": ["Leaves, up here. Where from? I'd like to know where from.", "The terrace stays swept. That was agreed."]})
	folk.add("ae_scholar", [[v.call(392.8, 110.05, -146.0), "Idle", 20.0, 250.0], [v.call(390.0, 110.05, -153.6), "Read", 14.0, 330.0]], {"title": "a night watcher", "dye": Color(1.25, 0.95, 0.8), "says": ["Quiet, please. I'm counting.", "Something walked along that ridge on the ninth night. On four feet. It went round the shrubs."]})
	# Afterwards.
	folk.add("ae_keeper", [[v.call(330.6, 78.0, -12.4), "Idle", 6.0, 40.0], [v.call(343.0, 78.0, -8.0), "Idle", 3.0], [v.call(351.0, 80.5, -8.0), "Walk", 0.0], [v.call(359.0, 84.0, -8.0), "Idle", 5.0, 270.0], [v.call(351.0, 80.5, -8.0), "Walk", 0.0], [v.call(343.0, 78.0, -8.0), "Walk", 0.0]], {"title": "a lamp keeper", "flag": BACK, "dye": Color(0.8, 0.95, 1.25), "says": ["Eleven lamps tonight. It was two.", "I was at the viaduct when the sky turned over. So I turned round."]})
	folk.add("ae_scholar", [[v.call(378.6, 84.0, 4.4), "Idle", 12.0, 200.0], [v.call(386.0, 84.0, -1.0), "Idle", 12.0, 80.0]], {"title": "someone come home", "flag": BACK, "dye": Color(0.85, 1.2, 0.9), "says": ["My street's gone. My door's still there. I tried the key.", "They said the light was back. I didn't ask which light."]})
	folk.add("ae_crew", [[v.call(380.2, 84.0, 4.8), "Talk", 12.0, 100.0], [v.call(384.4, 84.0, 1.0), "Talk", 12.0, 220.0]], {"title": "a porter", "flag": BACK, "dye": Color(1.2, 1.05, 0.75), "says": ["I carried a globe down nine days. I've carried it back up. Don't speak to me.", "Cass has work, she says. Real work."]})
	folk.add("ae_keeper", [[v.call(355.6, 84.28, 1.4), "Sit", 60.0, 180.0]], {"title": "an old porter", "flag": BACK, "dye": Color(1.2, 0.85, 0.8), "says": ["I'm resting. I've been resting since the bridge.", "My grandson asked was it always this high up. I said no, it used to be higher."]})
	a.piece(self, "ae_bench", Vector3(355.6, 84.26, 1.2), 180.0, {"solid": false})

func refresh() -> void:
	folk.refresh()

func tick(delta: float) -> void:
	folk.tick(delta)
