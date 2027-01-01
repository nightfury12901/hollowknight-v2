extends Node
## The music. One piece at a time, chosen from where Kael is and what is happening; a change fades across.
##   a scene that has its own piece > silence it asks for > a boss > a fight > the land he is in.
## Pieces: assets/audio/music, by Kevin MacLeod, CC BY 4.0 (CREDITS.md). `--no-music` turns it off; so do the tests, which
## have no cutscenes either, unless `--music` asks for it.
## The boss drums (scripts/combat/boss_music.gd) go on under it.

const DIR := "res://assets/audio/music/"
const FADE := 2.6            # seconds, from one piece to the next
const FIGHT_HOLD := 6.0      # a fight's music stays this long after the last blow, so it does not come and go

const LANDS := {"sanctuary": "night_vigil", "vareth": "ascending_the_vale", "aetherion": "heart_of_nowhere", "ashen": "crusade_heavy_industry",
	"drowned": "mermaid", "frost": "lost_frontier", "depths": "oppressive_gloom"}
const FIGHT := "clash_defiant"
const EARLY := "five_armies"          # the Gate-Breaker, the Sentinel, the Oath-Broken, Ilyra
const RULER := "corruption"           # those who hold a land
const BOSSES := {"gatebreaker": EARLY, "sentinel": EARLY, "oathbroken": EARLY, "oath_broken": EARLY, "ilyra": EARLY,
	"monarch": RULER, "warden": RULER, "tyrant": RULER, "sovereign": RULER, "memory_warden": RULER,
	"hollow_king": "final_count", "first_kael": EARLY, "aera": "lost_time"}
## Scenes with a piece of their own. "" = nothing at all.
const SCENES := {"aera_lake": "lost_time", "her_name": "lost_time", "seven_lights": "virtutes_instrumenti", "empty_seat": "",
	"end_guardian": "rites", "end_broken": "at_rest", "end_stair_empty": "at_rest", "end_hollow": "the_parting", "end_daylight": "the_parting",
	"end_last": "the_parting", "washing_line": ""}
## Every piece is brought to one loudness by tools/audio/prepare_music.py. These stand back a little more, or less (dB).
const TRIM := {"clash_defiant": -1.0, "corruption": 1.0, "final_count": 2.0, "five_armies": 1.0}

var g                                  # the game, or null at the title
var only := ""                         # held to this piece: the title, the credits
var now := ""
var mute_for := 0.0                    # seconds of silence somebody has asked for
var _a: Array[AudioStreamPlayer] = []
var _i := 0
var _fight_t := 0.0
var _tick := 0.0
var _where := {}                       # piece -> where it was left, so a land's music goes on instead of starting over
var _missing := {}

static func on() -> bool:
	var a := OS.get_cmdline_user_args()
	return not a.has("--no-music")

static func make(parent: Node, game = null, piece := "") -> Node:
	var n = (load("res://scripts/audio/score.gd") as GDScript).new()
	n.name = "Score"
	n.g = game
	n.only = piece
	parent.add_child(n)
	return n

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	preload("res://scripts/combat/feel.gd").buses()
	if AudioServer.get_bus_index("Score") < 0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, "Score")
		AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	preload("res://scripts/ui/user_settings.gd").get_("Score")
	preload("res://scripts/ui/user_settings.gd").levels()
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.bus = "Score"
		p.volume_db = -80.0
		add_child(p)
		_a.append(p)

## What ought to be playing. "" = nothing.
func wanted() -> String:
	if only != "": return only
	if g == null or mute_for > 0.0 or not is_instance_valid(g.player): return ""
	if g.cinematic != null and g.cinematic.active and SCENES.has(String(g.cinematic.cine_id)):
		return SCENES[String(g.cinematic.cine_id)]
	var enc := String(g.current_encounter)
	if enc != "" and not g.enemy_dead:
		var kind := String(g.encounters[enc].get("kind", "")) if g.encounters.has(enc) else ""
		# He is only a man at the end, and there is no music for that.
		if kind == "hollow_king" and g.boss_ctl != null and "shape" in g.boss_ctl and g.boss_ctl.shape == "man": return ""
		if BOSSES.has(enc): return BOSSES[enc]
		if BOSSES.has(kind): return BOSSES[kind]
	if _fight_t > 0.0: return FIGHT
	return LANDS.get(land(), "")

func land() -> String: return g.land_of(g.player.global_position)

func _process(delta: float) -> void:
	mute_for = maxf(0.0, mute_for - delta)
	_fight_t = maxf(0.0, _fight_t - delta)
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.25
		if g != null and only == "" and g.combat_dir != null and is_instance_valid(g.player) and g.current_encounter == "" and g.combat_dir.fighting(20.0):
			_fight_t = FIGHT_HOLD
		var w := wanted()
		if w != now: _go(w)
	var quiet := 0.0
	if g != null and only == "":      # under speech and behind a menu it steps back
		quiet = -5.0 if (g.subs != null and is_instance_valid(g.subs) and g.subs.busy()) else 0.0
		if g.is_paused: quiet = -9.0
	for i in 2:
		var p := _a[i]
		if not p.playing: continue
		var goal := db_to_linear(quiet + float(TRIM.get(p.get_meta("piece", ""), 0.0))) if i == _i and now != "" else 0.0
		var v := move_toward(db_to_linear(p.volume_db), goal, delta / FADE)
		p.volume_db = linear_to_db(maxf(v, 0.0001))
		if goal == 0.0 and v <= 0.0002:
			_where[p.get_meta("piece")] = p.get_playback_position()
			p.stop()

func _go(piece: String) -> void:
	now = piece
	if piece == "": return
	if _a[1 - _i].playing and _a[1 - _i].get_meta("piece", "") == piece:      # it had only begun to leave
		_i = 1 - _i
		return
	if _a[_i].playing and _a[_i].get_meta("piece", "") == piece: return
	var path := DIR + piece + ".ogg"
	if not ResourceLoader.exists(path):
		if not _missing.has(piece): push_warning("no music: " + piece)
		_missing[piece] = true
		return
	if _a[_i].playing: _i = 1 - _i
	var p := _a[_i]
	if p.playing: _where[p.get_meta("piece")] = p.get_playback_position()
	var s := load(path) as AudioStreamOggVorbis
	s.loop = piece != "long_road_ahead"
	p.stream = s
	p.set_meta("piece", piece)
	p.volume_db = -80.0
	p.play(float(_where.get(piece, 0.0)) if piece in LANDS.values() else 0.0)
