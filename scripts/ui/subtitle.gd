extends Control
## What is said, at the foot of the picture: a line and who says it. One at a time, in the order asked.
## The voice in the sword has no name over it; its words lean.
##   say(who, text, secs := 0)   secs 0 = as long as it takes to read
##   clear()                     and nothing more

const Style := preload("res://scripts/ui/ui_style.gd")
const Settings := preload("res://scripts/ui/user_settings.gd")
const HudScript := preload("res://scripts/ui/hud.gd")
const VOICE := "VOICE"
const COLOURS := {"KAEL": Color("#c9d8f4"), "ILYRA": Color("#ffd27a"), "JORIC": Color("#e0b48a"), "SEFA": Color("#e69a84"), "IONE": Color("#a6bdf0"), "VOICE": Color("#c9c4d6"), "RAVENYTH": Color("#f0b070")}

var game
var _q: Array = []
var _t := 0.0
var _dur := 0.0
var _who: Label
var _line: RichTextLabel
var lift := 0.0                 # a scene's black bar pushes it into the bar
var said: Array = []            # everything shown, for the tests

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_index = 60
	_who = Style.label("", 14, Style.GOLD)
	_who.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_who)
	_line = Style.rich(22)
	_line.fit_content = true
	_line.scroll_active = false
	_line.bbcode_enabled = true
	_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.92))
	_line.add_theme_constant_override("outline_size", 7)
	_who.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.92))
	_who.add_theme_constant_override("outline_size", 6)
	add_child(_line)
	modulate.a = 0.0

static func length(text: String) -> float:
	return clampf(1.1 + text.length() * 0.052, 1.7, 7.0) / clampf(float(Settings.get_("text_speed")), 0.6, 1.6)

func say(who: String, text: String, secs := 0.0) -> void:
	_q.append([who, text, secs if secs > 0.0 else length(text)])

func now(who: String, text: String, secs := 0.0) -> void:
	_q.clear()
	_dur = 0.0
	say(who, text, secs)

func clear() -> void:
	_q.clear()
	_t = maxf(_t, _dur - 0.15)

func speaking(who: String) -> bool: return _t < _dur - 0.35 and _who.text == who
func busy() -> bool: return _t < _dur or not _q.is_empty()

func _show(e: Array) -> void:
	var who := String(e[0])
	_t = 0.0
	_dur = float(e[2])
	said.append([who, e[1]])
	var v := who == VOICE
	_who.text = "" if v else who
	var col: Color = COLOURS.get(who, Color("#efe6d4"))
	_who.add_theme_color_override("font_color", col.lerp(Color("#ffd27a"), 0.25))
	_line.add_theme_color_override("default_color", col if v or who == "KAEL" else Color("#efe6d4"))
	var px := roundi(22.0 * float(Settings.get_("text_size")))
	for n in ["normal_font_size", "italics_font_size"]:
		_line.add_theme_font_size_override(n, px)
	_line.add_theme_font_override("italics_font", Style.italic())
	_line.text = "[center]" + ("[i]%s[/i]" % e[1] if v else String(e[1])) + "[/center]"

func _process(delta: float) -> void:
	if game != null and game.is_paused:
		modulate.a = 0.0
		return
	_t += minf(delta, 0.1)
	if _t >= _dur + 0.12 and not _q.is_empty():
		_show(_q.pop_front())
	modulate.a = clampf(_t / 0.18, 0.0, 1.0) * clampf((_dur - _t) / 0.3, 0.0, 1.0)
	if modulate.a <= 0.0:
		return
	var w := size.x * 0.68
	_line.size.x = w
	_line.position = Vector2((size.x - w) * 0.5, size.y - lerpf(176.0, 66.0, lift) - _line.get_content_height() * 0.5)
	_who.size = Vector2(w, 20.0)
	_who.position = _line.position - Vector2(0, 23.0)
