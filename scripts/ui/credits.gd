extends Control
## The credits. They roll by themselves; any of the skip keys ends them. The full list, with every licence, is CREDITS.md beside the game.
signal done

const HudScript := preload("res://scripts/ui/hud.gd")
const LINES := [["", "THE HOLLOW CROWN", 54], ["", "", 30],
	["A game by", "Nightfury12901", 28], ["", "", 20],
	["Story, regions, characters, combat and quests", "made for this game", 24],
	["Built with", "Godot Engine 4.8  ·  Blender 5.3", 24], ["", "", 20],
	["", "WITH THANKS TO", 26],
	["Body base, faces, skin and hair cards", "MakeHuman and MPFB  (CC0)", 22],
	["Body animation library", "Quaternius, Universal Animation Library 1 and 2  (CC0)", 22],
	["Further body animation", "Mixamo", 22],
	["Scanned stone, ground, wood and props", "Quixel Megascans, through Fab", 22],
	["Music", "Kevin MacLeod  (incompetech.com)\nVirtutes Vocis  ·  Night Vigil  ·  Ascending the Vale  ·  Heart of Nowhere\nCrusade - Heavy Industry  ·  Tenebrous Brothers Carnival - Mermaid\nLost Frontier  ·  Oppressive Gloom  ·  Clash Defiant  ·  Five Armies\nCorruption  ·  Final Count  ·  Lost Time  ·  Virtutes Instrumenti\nRites  ·  At Rest  ·  The Parting  ·  Long Road Ahead\nLicensed under Creative Commons: By Attribution 4.0\nhttp://creativecommons.org/licenses/by/4.0/", 22],
	["Recorded sound effects", "Sonniss.com GDC 2026 Game Audio Bundle  ·  Kenney  (CC0)", 22],
	["Plants, rocks and surfaces", "Poly Haven  ·  ambientCG  (CC0)", 22],
	["The Astral Warden is based on", "\"European Dragon\" by Nonexistent 101  (CC BY 4.0)", 22],
	["The Rootbound Monarch is based on", "\"Forest Guardian Golem\" by Bram Mishra  (CC BY 4.0)", 22],
	["Ilyra, the Oath-Broken, Queen Maris, Ravenyth and the Guardian statue are based on", "\"ASTRAVYNE\", \"AURENCAST\", \"AELTHIRA\", \"RAVENYTH\" and \"IVORAE\" by 6 (Atahan3D)  (CC BY 4.0)", 22],
	["The Ashen Tyrant, the Hollow King and the Memory Warden are based on", "\"DRAGON NEMESIS\", \"VOID NEMESIS\" and \"AUREVORN\" by 6 (Atahan3D)  (CC BY 4.0)", 22],
	["The Undone are based on", "\"Ghoul\" and \"Zombie\" by DJMaesen  (CC BY 4.0)", 22],
	["The Sentinel's axe", "\"Sylvaxe\" by Wrotzal", 22],
	["Other figures are based on work by", "DJMaesen  ·  Blue Spirit  ·  Chenuka Wijesundara  ·  Yury Misiyuk  ·  Riltariki\nby__Rx  ·  dark_igorek  ·  Persimon  ·  maiacoimbra69  (CC BY 4.0)", 22],
	["Props are based on work by", "Virtual Museums of Małopolska  ·  burnedhrum  ·  Irina.Tuchna\nFlukierJupiter  ·  Valery.Li  ·  llussun7  (CC BY 4.0, CC0)", 22],
	["", "Every author, link, licence and change is listed in CREDITS.md.", 18], ["", "", 60],
	["", "Thank you for coming up the road.", 28], ["", "", 120]]
var box: VBoxContainer
var t := 0.0
var over := false

func _ready() -> void:
	name = "Credits"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_index = 80
	var bg := ColorRect.new()
	bg.color = Color(0.012, 0.012, 0.016)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	add_child(box)
	for l in LINES:
		if l[0] != "": box.add_child(_label(l[0], 15, Color("#9a8f78")))
		var b := _label(l[1], int(l[2]), Color("#e8dcc0"))
		if l[1] == "": b.custom_minimum_size.y = float(l[2])
		box.add_child(b)
		if l[0] != "":
			var gap := Control.new()
			gap.custom_minimum_size.y = 16
			box.add_child(gap)
	modulate.a = 0.0

func _label(text: String, px: int, col: Color) -> Label:
	var b := Label.new()
	b.text = text
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_theme_font_override("font", HudScript.font())
	b.add_theme_font_size_override("font_size", px)
	b.add_theme_color_override("font_color", col)
	return b

func _process(delta: float) -> void:
	t += minf(delta, 0.1)
	box.size.x = size.x
	box.position = Vector2(0, size.y * 0.82 - maxf(0.0, t - 0.8) * 52.0)
	modulate.a = clampf(t / 0.8, 0.0, 1.0) if not over else move_toward(modulate.a, 0.0, delta * 2.0)
	if not over and box.position.y + box.get_combined_minimum_size().y < size.y * 0.5: end()

func _input(e: InputEvent) -> void:
	if t > 1.0 and e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_F, KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]:
		get_viewport().set_input_as_handled()
		end()

func end() -> void:
	if over: return
	over = true
	get_tree().create_timer(0.6).timeout.connect(func():
		done.emit()
		queue_free())
