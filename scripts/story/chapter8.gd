extends "res://scripts/story/late_chapter.gd"
## Chapter 8: The Unreachable Island (docs/story/CHAPTER_8_THE_ISLAND.md). It is seen from every kingdom and is never on the map. Nobody
## ever says that he can go there.

const SCENES := ["there_he_is", "washing_line"]
const TOP := Vector3(-136, 152.0, 150)

func places() -> Array:
	return [
		{"id": "c8.vareth", "at": Vector3(-300, 0, 0), "r": 190.0, "dy": 90.0, "need": ["boss.monarch.defeated"], "wait": 3.0, "say": [[K, "That rock in the sky. The light on it's gone out."]]},
		{"id": "c8.ashen", "at": Vector3(0, 40, 790), "r": 40.0, "dy": 30.0, "wait": 9.0, "say": [[K, "There's smoke on that island. A little one. Like somebody's supper."]]},
		{"id": "c8.drowned", "at": Vector3(0, 16, 1600), "r": 45.0, "dy": 24.0, "wait": 9.0, "say": [[K, "That island's in the water."], [K, "It isn't in the sky."]]},
		{"id": "c8.foot", "at": w(-136, 41, 150), "r": 5.5, "dy": 4.0, "need": ["powers.back"], "wait": 1.2, "say": [[K, "Seven rings. One each."]]},
		{"id": "c8.up", "at": w(-128, 107, 153), "r": 4.0, "dy": 5.0, "wait": 1.0, "say": [["", "There is nothing up here but the wind."]]},
	]

func flag(id: String) -> void:
	match id:
		"island.bout":
			s.after(0.6, _bout)
		"island.won":
			s.after(0.5, func(): s.scene("there_he_is", func(): g.start_dialogue("first_kael")))
		"island.boots":
			s.talk("c8.fit", [[K, "They fit."]], 1.4)
		"npc.sunna.met": s.talk("c8.sunna", [[K, "Who lives on that rock? The one with the light."], ["SUNNA", "That's the first one. He keeps himself to himself."]], 5.0)

func _bout() -> void:
	if g.ui_open() or not g.can_travel():
		s.after(0.4, _bout)
		return
	if here() and g.current_encounter == "": g.start_encounter("first_kael")

var _glass := false
func tick(p: Vector3) -> void:
	if not here(): return
	var l := p - Vector3(0, 0, Z)
	var fk = _him()
	if fk != null:      # he is not sitting by the pot while he is on his feet with a sword
		fk.visible = g.current_encounter != "first_kael" and not has("island.gone")
	if has("island.boots") and not has("island.gone") and l.y > 140.0:
		var d := Vector2(l.x - TOP.x, l.z - TOP.z)
		if d.length() > 7.0:      # if he looks back
			GameState.set_flag("island.gone")
			var i = g.far.location("Island")
			if i != null: i.refresh()
			s.after(1.2, func(): s.talk("c8.back", [["", "The washing is still on the line. There is no one there. The pot is still hot."]], 0.6))

func _him() -> Node3D:
	var i = g.far.location("Island")
	return i.folk.people[0]["node"] if i != null and i.folk != null and not i.folk.people.is_empty() else null

func shots(id: String) -> Array:
	if not here(): return []
	match id:
		"there_he_is": return _there()
		"washing_line": return _washing()
	return []

func _there() -> Array:
	var o: Vector3 = s.floor_(w(TOP.x + 1.5, TOP.y + 0.6, TOP.z - 3.5), 2.0)
	var d := Vector3(0, 0, 1)
	var k0 := o - d * 1.5 + Vector3(0.9, 0, 0)
	var st := {}
	_return_to(k0 + UP * 0.95, toward(k0, o))
	return [
		{"dur": 5.6, "fade": [0.6, 0.0], "fov": [46.0, 40.0], "hand": 0.5,
			"start": func():
				c.put_kael(k0, toward(k0, o))
				c.kael("Idle_Loop", true, 1.2, 0.0, "cut")
				st["fk"] = _who("first_kael", o, 0.6, "Idle")
				if st["fk"] != null: st["fk"].hold("Death01", 0.98),
			"cues": [[0.3, func(): c.sound("oath_breath", o, 2.0, 1.1)], [2.2, func(): c.sound("oath_breath", o, 2.0, 1.15)], [4.0, func(): c.sound("oath_breath", o, 2.0, 1.1)]],
			"from": [o + Vector3(-3.2, 2.0, 3.6), o + UP * 0.8], "to": [o + Vector3(-2.7, 1.7, 3.1), o + UP * 0.8]},
		{"dur": 5.0, "fade": [0.0, 0.6], "fov": [30.0, 27.0], "hand": 0.4, "blur": [2.2, 0.07],
			"start": func(): if st["fk"] != null: st["fk"].feel({"smile": 0.9}),
			"lines": [[1.2, "FIRST KAEL", "There he is.", 2.2]],
			"look": func(_t: float, k: float) -> Array:
				var q: Vector3 = st["fk"].bone_at("head") if st["fk"] != null else o
				return [q + Vector3(-0.8, lerpf(1.25, 1.05, k), 0.7), q]},
	]

## After the credits, and only after the last of the three.
func _washing() -> Array:
	var o := w(TOP.x, TOP.y, TOP.z)
	var i = g.far.location("Island")
	if i != null:
		for x in i._wash: x.visible = false
	c.after.append(func(): if i != null: i.refresh())
	return [{"dur": 9.0, "fade": [2.0, 2.6], "fov": [44.0, 40.0], "hand": 0.3,
			"start": func():
				c.put_kael(o + Vector3(0, -30, 0), 0.0)
				g.player.visible = false
				g._update_zone(4.0),
			"cues": [[0.2, func(): c.sound("wind", o, 2.0, 1.1)]],
			"from": [o + Vector3(1.0, 1.7, -3.4), o + Vector3(5.6, 1.9, 5.6)], "to": [o + Vector3(1.6, 1.7, -2.4), o + Vector3(5.8, 1.9, 5.6)]}]
