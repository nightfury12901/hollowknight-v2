extends Node
## Drums under a fight, in three stretches that carry the same beat: a new phase brings the next one in without missing it.
## Files: assets/audio/combat/<boss>_drums_<1..3>.wav (made by tools/audio/make_combat_sounds.py).
var players: Array[AudioStreamPlayer] = []
var want := 0
var duck := 0.0        # 1 while a paired move has the floor

static func make(parent: Node, boss: String) -> Node:
	var n = (load("res://scripts/combat/boss_music.gd") as GDScript).new()
	n.name = "BossMusic"
	for k in (0 if preload("res://scripts/combat/combat_audio.gd").recorded() else 3):      # the music proper (score.gd) carries the fight; these drums were made by sums
		var p := "res://assets/audio/combat/%s_drums_%d.wav" % [boss, k + 1]
		if not ResourceLoader.exists(p):
			continue
		var s := (load(p) as AudioStreamWAV).duplicate() as AudioStreamWAV
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = int(s.get_length() * s.mix_rate)
		var a := AudioStreamPlayer.new()
		a.stream = s
		a.bus = "Music"
		a.volume_db = -60.0
		n.add_child(a)
		n.players.append(a)
	parent.add_child(n)
	return n

func phase(k: int) -> void:
	if want == 0 and k > 0:
		for p in players:
			p.play()
	want = k

func leave() -> void:
	want = -1

func _process(delta: float) -> void:
	var loud := false
	for i in players.size():
		var goal := 1.0 - 0.6 * duck if want == i + 1 else 0.0
		var now := db_to_linear(players[i].volume_db)
		now = move_toward(now, goal, delta * (0.9 if want > 0 else 0.4))
		players[i].volume_db = linear_to_db(maxf(now, 0.001))
		loud = loud or now > 0.002
	if want < 0 and not loud:
		queue_free()
