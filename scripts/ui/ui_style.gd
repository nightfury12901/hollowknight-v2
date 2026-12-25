extends RefCounted
## One look for every screen: dark vellum, a thin bronze line, serif capitals. No ornament that does nothing.

const IVORY := Color("#efe4cd")
const GOLD := Color("#dcb566")
const MUTED := Color("#a89d89")
const DIM := Color("#756c5e")
const INK := Color(0.043, 0.038, 0.036, 0.96)
const LINE := Color("#7a6238")
const HudScript := preload("res://scripts/ui/hud.gd")

static func panel(alpha := 0.96, margin := 24.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(INK.r, INK.g, INK.b, alpha)
	s.border_color = LINE
	s.border_width_top = 1
	s.border_width_bottom = 1
	s.set_content_margin_all(margin)
	s.shadow_color = Color(0, 0, 0, 0.5)
	s.shadow_size = 18
	return s

static func label(text: String, size := 15, color := IVORY) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", HudScript.font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l

static func rich(size := 16) -> RichTextLabel:
	var t := RichTextLabel.new()
	t.bbcode_enabled = true
	var f := HudScript.font()
	for k in ["normal_font", "bold_font", "italics_font"]:
		t.add_theme_font_override(k, f if k != "italics_font" else italic())
	for k in ["normal_font_size", "bold_font_size", "italics_font_size"]:
		t.add_theme_font_size_override(k, size)
	t.add_theme_color_override("default_color", Color("#ddd2bd"))
	t.add_theme_constant_override("line_separation", 4)
	return t

static var _it: FontVariation
static func italic() -> Font:
	if _it == null:
		_it = FontVariation.new()
		_it.base_font = HudScript.font()
		_it.variation_transform = Transform2D(Vector2(1, 0), Vector2(0.18, 1), Vector2.ZERO)
	return _it

static func button(text: String, cb: Callable, size := 17, width := 0.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(width, size * 2.3)
	b.add_theme_font_override("font", HudScript.font())
	b.add_theme_font_size_override("font_size", size)
	for e in [["font_color", Color("#cfc4ac")], ["font_hover_color", Color("#ffe6b0")], ["font_focus_color", Color("#ffe6b0")], ["font_pressed_color", GOLD], ["font_disabled_color", DIM]]:
		b.add_theme_color_override(e[0], e[1])
	var none := StyleBoxFlat.new()
	none.bg_color = Color(1, 0.9, 0.7, 0.0)
	none.content_margin_left = 14
	none.content_margin_right = 14
	var hot := none.duplicate() as StyleBoxFlat
	hot.bg_color = Color(1, 0.85, 0.55, 0.08)
	hot.border_color = GOLD
	hot.border_width_left = 2
	for k in ["normal", "disabled"]:
		b.add_theme_stylebox_override(k, none)
	for k in ["hover", "pressed", "focus", "hover_pressed"]:
		b.add_theme_stylebox_override(k, hot)
	b.pressed.connect(cb)
	return b

static func rule() -> ColorRect:
	var r := ColorRect.new()
	r.color = Color(LINE, 0.55)
	r.custom_minimum_size = Vector2(0, 1)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r
