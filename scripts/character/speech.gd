extends RefCounted
## Who is speaking this moment, and how far open a mouth is on this letter of the line. There are no voices yet, so the
## words themselves are the clock: vowels open it, m, b and p close it, and it rests at a comma.
##   Speech.tick(game)      once a frame, by whoever asks first
##   Speech.who             "kael", "bexa", ... in small letters, "" when nobody is
##   Speech.open            0..1

const WIDE := {"a": 1.0, "o": 0.9, "e": 0.62, "i": 0.5, "u": 0.55, "y": 0.45, "m": 0.0, "b": 0.0, "p": 0.0, "f": 0.12, "v": 0.12, "w": 0.3, " ": 0.16, ",": 0.0, ".": 0.0, "?": 0.0, "!": 0.0}
const PACE := 15.0              # letters a second, an easy voice
static var who := ""
static var main := false        # the one the player walked up to, whatever they are called
static var open := 0.0
static var at := Vector3.INF    # where the speaker's face is, when they have one
static var _frame := -1
static var _line := ""
static var _t := 0.0

static func at_letter(text: String, t: float, pace := PACE) -> float:
	var x := t * pace
	if x < 0.0 or x >= text.length():
		return 0.0
	var i := int(x)
	var a: float = WIDE.get(text[i].to_lower(), 0.32)
	var b: float = WIDE.get(text[mini(i + 1, text.length() - 1)].to_lower(), 0.32)
	return lerpf(a, b, x - i)

static func tick(g) -> void:
	var f := Engine.get_process_frames()
	if f == _frame or g == null or not is_instance_valid(g):
		return
	_frame = f
	var d: float = minf(g.get_process_delta_time(), 0.1)
	var said := ""
	var name_ := ""
	main = false
	var pace := PACE
	var ui = g.get("dialogue_ui")
	var sb = g.get("subs")
	if ui != null and ui.active and ui._text != null:
		said = ui._text.get_parsed_text()
		name_ = String(ui._name.text).to_lower()
		main = String(ui.data.get("speaker", "")).to_lower() == name_ and name_ != "kael"
		name_ = name_.get_slice(" ", 0)
	elif sb != null and sb._t < sb._dur - 0.2 and sb._who.text != "":
		said = sb._line.get_parsed_text()
		name_ = String(sb._who.text).to_lower()
		pace = maxf(PACE * 0.8, said.length() / maxf(0.5, sb._dur - 0.5))
	var key := name_ + said
	if key != _line:
		_line = key
		_t = 0.0
		at = Vector3.INF
	else:
		_t += d
	var on := said != "" and _t * pace < said.length()
	who = name_ if on else ""
	main = main and on
	open = lerpf(open, at_letter(said, _t, pace) if on else 0.0, 1.0 - exp(-d * 26.0))
