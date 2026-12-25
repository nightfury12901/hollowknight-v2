extends Node
## The voice at the thresholds. It speaks once at each crossing, in Kael's own words, and answers nothing.

const LINES := {
	"vey.1": [Vector3(-131.0, 0, -12.0), 9.0, ["“I'll walk the road as it is.”", "That was mine. I said that. I was alone when I said it."]],
	"vey.2": [Vector3(108.0, 0, -4.0), 9.0, ["“Somebody has to hold it.”", "Still my voice. A little ahead of me now.", "“You held it well. You could hold more.”"]],
	"vey.3": [Vector3(512.0, 0, -10.0), 12.0, ["“It isn't broken. It is only waiting to be worn.”", "I never said that."]]}

var game
var _queue: Array = []
var _t := 0.0

func _process(delta: float) -> void:
	if game == null or not is_instance_valid(game.player) or game.ui_open():
		return
	_t -= delta
	if not _queue.is_empty():
		if _t <= 0.0:
			var s: String = _queue.pop_front()
			game.show_toast(s, Color("#b79be0") if s.begins_with("“") else Color("#a9c8ff"), 5.0)
			_t = 4.6
		return
	if _t > 0.0:
		return
	_t = 0.4
	var p: Vector3 = game.player.global_position
	for id in LINES:
		var e: Array = LINES[id]
		if not GameState.has_flag(id) and Vector2(p.x - e[0].x, p.z - e[0].z).length() < float(e[1]) and game.can_travel():
			GameState.set_flag(id)
			_queue = (e[2] as Array).duplicate()
			return
