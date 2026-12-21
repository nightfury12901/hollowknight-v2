extends RefCounted
## Kael's melee: heavy, cinematic third-person sword combat (God of War Ragnarok as the primary
## feel reference, Sekiro for the blade-on-blade parry). Layered on the existing rig: every attack
## is data (arm keys + body keys + a timed hit sweep), played through kael_action "atk".
##
## Every attack has four stages: anticipation -> active (hit window) -> impact (hit-stop, FX,
## sound, reaction) -> recovery (cancellable into the next link or a dodge only after the active
## window). Lights chain L1-L2-L3-finisher; RMB is the heavy (overhead, or the wide sweep when
## it follows a light or another heavy); holding RMB charges a leaping slam.
##
## Controls (keyboard + mouse):
##   LMB light / RMB heavy (hold to charge) / Shift-run + LMB running cleave / C Shadow Step, LMB
##   right after it = dodge counter / Q hold guard, Q tap at the last moment = parry (LMB after a
##   parry = riposte) / Q+LMB Void Slash / Q+RMB Shadow Burst / V Severance (meter full) /
##   F execute a staggered foe / MMB lock-on, wheel switches target while locked.

const CombatAudio := preload("res://scripts/combat/combat_audio.gd")
const ImpactFX := preload("res://scripts/combat/impact_fx.gd")

const PARRY_WINDOW := 0.2
const GUARD_FRONT_DOT := 0.15
const LOCK_RANGE := 24.0
const SOFT_RANGE := 4.8
const SOFT_ANGLE := 75.0
const SEVERANCE_TIME := 12.0
## Progression is techniques, not percentages: each level teaches one; the Severance is the
## fragment's own and needs only a full meter. A save at any level has every technique
## up to it. A flag tech.<id> grants one outright.
const TECH := {"riposte": 2, "charged": 3, "void_slash": 4, "finisher": 5, "burst": 6}
const TECH_NAME := {"riposte": "Riposte (strike right after a parry)", "charged": "Charged Heavy (hold RMB)", "void_slash": "Void Slash (Q + LMB)",
	"finisher": "Fourth-strike Finisher (light chain)", "burst": "Shadow Burst (Q + RMB)", "severance": "Severance (V at a full meter)"}
const ECHO_WINDOW := 0.22

# Arm keys: [progress, raise, sweep, pitch up, elbow, wrist dev, ease] (ease 0 smooth, 1 accelerate
# into the key = the strike, 2 decelerate into it = anticipation / follow-through).
# Body keys: [progress, rx (- leans in), ry (twist), rz, rise, squash].
const REST_ARM := [0.10, 0.0, 0.12, 0.60, 0.0]

const ATTACKS := {
	"l1": {"dur": 0.46, "act": [0.12, 0.2], "chain_at": 0.24, "dmg": 20.0, "poise": 10.0, "reach": 2.8, "sweep": [-75.0, 80.0], "lunge": 3.2,
		"str": "light", "stop": 0.045, "two": false, "sfx": "swing_light", "kick": 0.05,
		"arm": [[0.0, 0.10, 0.0, 0.12, 0.6, 0.0, 0], [0.24, 0.9, 1.8, 0.2, 0.5, -0.3, 2], [0.35, 1.2, 0.7, 0.3, 0.6, -0.2, 1], [0.46, 1.0, -0.2, 1.5, 1.0, 0.4, 1], [0.66, 0.9, -0.3, 1.6, 1.0, 0.4, 2], [1.0, 0.10, 0.0, 0.12, 0.6, 0.0, 0]],
		"body": [[0.0, 0.0, 0.0, 0.0, 0.0, 0.0], [0.24, 0.08, 0.5, 0.0, 0.0, -0.04], [0.42, -0.24, -0.58, -0.14, 0.05, 0.04], [0.7, -0.12, -0.3, -0.06, 0.0, 0.0], [1.0, 0.0, 0.0, 0.0, 0.0, 0.0]]},
	"l2": {"dur": 0.46, "act": [0.12, 0.2], "chain_at": 0.24, "dmg": 22.0, "poise": 11.0, "reach": 2.8, "sweep": [75.0, -80.0], "lunge": 3.0,
		"str": "light", "stop": 0.045, "two": false, "sfx": "swing_light", "kick": 0.05,
		"arm": [[0.0, 0.10, 0.0, 0.12, 0.6, 0.0, 0], [0.24, 1.0, -0.2, 1.8, 1.1, 0.4, 2], [0.35, 1.2, 0.9, 0.3, 0.6, -0.4, 1], [0.46, 0.9, 1.8, 0.2, 0.3, -0.4, 1], [0.66, 0.8, 2.0, 0.1, 0.35, -0.4, 2], [1.0, 0.10, 0.0, 0.12, 0.6, 0.0, 0]],
		"body": [[0.0, 0.0, 0.0, 0.0, 0.0, 0.0], [0.24, 0.06, -0.5, 0.0, 0.0, -0.04], [0.42, -0.24, 0.6, 0.14, 0.05, 0.04], [0.7, -0.12, 0.3, 0.06, 0.0, 0.0], [1.0, 0.0, 0.0, 0.0, 0.0, 0.0]]},
	"l3": {"dur": 0.56, "act": [0.17, 0.27], "chain_at": 0.32, "dmg": 26.0, "poise": 16.0, "reach": 3.0, "sweep": [-105.0, 105.0], "lunge": 3.6,
		"str": "light", "stop": 0.06, "two": false, "sfx": "swing_light", "kick": 0.07,
		"arm": [[0.0, 0.10, 0.0, 0.12, 0.6, 0.0, 0], [0.28, 1.1, 1.95, 0.8, 0.85, 0.3, 2], [0.4, 1.2, 0.6, 0.85, 0.35, 0.0, 1], [0.5, 1.15, -0.95, 0.8, 0.2, -0.35, 1], [0.72, 1.0, -1.05, 0.7, 0.3, -0.35, 2], [1.0, 0.10, 0.0, 0.12, 0.6, 0.0, 0]],
		"body": [[0.0, 0.0, 0.0, 0.0, 0.0, 0.0], [0.28, 0.1, 0.75, 0.04, -0.02, -0.06], [0.48, -0.22, -0.85, -0.1, 0.04, 0.05], [0.75, -0.1, -0.5, -0.04, 0.0, 0.0], [1.0, 0.0, 0.0, 0.0, 0.0, 0.0]]},
	"l4": {"dur": 0.92, "act": [0.5, 0.6], "chain_at": 0.78, "dmg": 48.0, "poise": 42.0, "reach": 3.0, "sweep": [0.0, 0.0], "width": 32.0, "lunge": 4.5,
		"str": "heavy", "stop": 0.11, "two": true, "sfx": "swing_heavy", "kick": 0.16, "ground": 2.6, "knock": 6.0,
		"arm": [[0.0, 0.10, 0.0, 0.12, 0.6, 0.0, 0], [0.16, 0.5, -0.25, 0.85, 0.95, 0.2, 2], [0.42, 0.9, -0.5, 1.5, 1.7, 0.5, 2], [0.54, 0.9, -0.5, 1.55, 1.7, 0.5, 0], [0.62, 0.2, 0.25, 0.7, 0.4, -0.5, 1], [0.78, 0.15, 0.3, 0.45, 0.3, -0.5, 2], [1.0, 0.10, 0.0, 0.12, 0.6, 0.0, 0]],
		"body": [[0.0, 0.0, 0.0, 0.0, 0.0, 0.0], [0.42, 0.22, 0.65, 0.0, 0.02, -0.1], [0.54, 0.24, 0.7, 0.0, 0.06, -0.1], [0.64, -0.36, -0.5, 0.0, 0.1, 0.08], [0.82, -0.3, -0.4, 0.0, -0.04, -0.06], [1.0, 0.0, 0.0, 0.0, 0.0, 0.0]]},
	"h1": {"dur": 0.86, "act": [0.42, 0.52], "chain_at": 0.66, "dmg": 40.0, "poise": 34.0, "reach": 3.0, "sweep": [0.0, 0.0], "width": 30.0, "lunge": 3.8,
		"str": "heavy", "stop": 0.1, "two": true, "sfx": "swing_heavy", "kick": 0.14, "ground": 2.2, "knock": 4.5,
		"arm": [[0.0, 0.10, 0.0, 0.12, 0.6, 0.0, 0], [0.18, 0.5, -0.25, 0.9, 1.0, 0.2, 2], [0.44, 0.92, -0.5, 1.55, 1.7, 0.5, 2], [0.5, 0.92, -0.5, 1.58, 1.72, 0.5, 0], [0.6, 0.2, 0.25, 0.7, 0.4, -0.5, 1], [0.76, 0.15, 0.3, 0.45, 0.3, -0.5, 2], [1.0, 0.10, 0.0, 0.12, 0.6, 0.0, 0]],
		"body": [[0.0, 0.0, 0.0, 0.0, 0.0, 0.0], [0.44, 0.24, 0.55, 0.0, 0.03, -0.1], [0.5, 0.26, 0.6, 0.0, 0.05, -0.1], [0.6, -0.38, -0.4, 0.0, 0.08, 0.08], [0.8, -0.28, -0.3, 0.0, -0.05, -0.05], [1.0, 0.0, 0.0, 0.0, 0.0, 0.0]]},
	"h2": {"dur": 0.9, "act": [0.36, 0.52], "chain_at": 0.68, "dmg": 36.0, "poise": 30.0, "reach": 3.3, "sweep": [-140.0, 140.0], "lunge": 3.0,
		"str": "heavy", "stop": 0.09, "two": true, "sfx": "swing_heavy", "kick": 0.12, "knock": 5.0,
		"arm": [[0.0, 0.10, 0.0, 0.12, 0.6, 0.0, 0], [0.38, 1.0, 2.1, 0.7, 1.2, 0.3, 2], [0.48, 1.2, 0.5, 0.6, 0.3, -0.3, 1], [0.58, 1.0, -1.15, 0.7, 0.35, -0.4, 1], [0.78, 0.9, -1.2, 0.65, 0.4, -0.4, 2], [1.0, 0.10, 0.0, 0.12, 0.6, 0.0, 0]],
		"body": [[0.0, 0.0, 0.0, 0.0, 0.0, 0.0], [0.38, 0.12, 0.95, 0.05, -0.04, -0.08], [0.58, -0.24, -1.05, -0.12, 0.03, 0.05], [0.8, -0.14, -0.7, -0.05, 0.0, 0.0], [1.0, 0.0, 0.0, 0.0, 0.0, 0.0]]},
	"hc": {"dur": 0.72, "act": [0.22, 0.32], "chain_at": 0.56, "dmg": 40.0, "poise": 45.0, "reach": 3.4, "sweep": [0.0, 0.0], "width": 40.0, "lunge": 6.5,
		"str": "heavy", "stop": 0.13, "two": true, "sfx": "swing_heavy", "kick": 0.2, "ground": 3.4, "knock": 8.0, "leap": 0.9,
		"arm": [[0.0, 0.95, -0.5, 1.7, 1.8, 0.6, 0], [0.18, 0.95, -0.5, 1.75, 1.8, 0.6, 0], [0.3, 0.15, 0.3, 0.35, 0.3, -0.6, 1], [0.6, 0.15, 0.3, 0.35, 0.3, -0.6, 2], [1.0, 0.10, 0.0, 0.12, 0.6, 0.0, 0]],
		"body": [[0.0, 0.28, 0.55, 0.0, -0.06, -0.12], [0.18, 0.2, 0.4, 0.0, 0.25, 0.0], [0.3, -0.45, -0.3, 0.0, 0.0, 0.12], [0.62, -0.35, -0.25, 0.0, -0.08, -0.08], [1.0, 0.0, 0.0, 0.0, 0.0, 0.0]]},
	"run": {"dur": 0.62, "act": [0.16, 0.28], "chain_at": 0.42, "dmg": 28.0, "poise": 20.0, "reach": 3.6, "sweep": [-30.0, 55.0], "lunge": 7.5,
		"str": "light", "stop": 0.06, "two": false, "sfx": "swing_light", "kick": 0.08,
		"arm": [[0.0, 0.3, 0.5, 0.6, 1.3, 0.3, 0], [0.24, 0.55, 0.9, 1.0, 1.2, 0.3, 2], [0.38, 0.6, 0.2, 1.3, 0.1, -0.2, 1], [0.6, 0.55, -0.2, 1.25, 0.15, -0.2, 2], [1.0, 0.10, 0.0, 0.12, 0.6, 0.0, 0]],
		"body": [[0.0, -0.2, 0.3, 0.0, 0.0, 0.0], [0.26, -0.1, 0.45, 0.0, -0.04, -0.06], [0.42, -0.4, -0.35, 0.0, 0.0, 0.06], [0.7, -0.2, -0.15, 0.0, 0.0, 0.0], [1.0, 0.0, 0.0, 0.0, 0.0, 0.0]]},
	"dodge": {"dur": 0.6, "act": [0.15, 0.3], "chain_at": 0.4, "dmg": 26.0, "poise": 18.0, "reach": 3.0, "sweep": [-170.0, 170.0], "lunge": 2.5,
		"str": "light", "stop": 0.06, "two": false, "sfx": "swing_light", "kick": 0.07,
		"arm": [[0.0, 0.9, 1.8, 0.7, 0.8, 0.2, 0], [0.22, 1.15, 1.2, 0.8, 0.4, 0.0, 1], [0.5, 1.15, -0.9, 0.8, 0.2, -0.35, 1], [0.75, 1.0, -1.0, 0.7, 0.3, -0.35, 2], [1.0, 0.10, 0.0, 0.12, 0.6, 0.0, 0]],
		"body": [[0.0, -0.1, 1.2, 0.0, -0.08, -0.08], [0.5, -0.25, -1.2, -0.12, 0.04, 0.04], [0.8, -0.1, -0.5, 0.0, 0.0, 0.0], [1.0, 0.0, 0.0, 0.0, 0.0, 0.0]]},
	"riposte": {"dur": 0.6, "act": [0.12, 0.24], "chain_at": 0.38, "dmg": 34.0, "poise": 45.0, "reach": 3.0, "sweep": [70.0, -90.0], "lunge": 4.0,
		"str": "heavy", "stop": 0.12, "two": false, "sfx": "swing_heavy", "kick": 0.12,
		"arm": [[0.0, 1.0, -0.2, 1.8, 1.1, 0.4, 0], [0.2, 1.2, 0.9, 0.3, 0.6, -0.4, 1], [0.32, 0.9, 1.8, 0.2, 0.3, -0.4, 1], [0.62, 0.8, 2.0, 0.1, 0.35, -0.4, 2], [1.0, 0.10, 0.0, 0.12, 0.6, 0.0, 0]],
		"body": [[0.0, 0.06, -0.5, 0.0, 0.0, 0.0], [0.3, -0.3, 0.7, 0.16, 0.05, 0.05], [0.7, -0.12, 0.3, 0.06, 0.0, 0.0], [1.0, 0.0, 0.0, 0.0, 0.0, 0.0]]},
	"void_slash": {"dur": 0.6, "act": [0.18, 0.26], "chain_at": 0.42, "dmg": 0.0, "poise": 0.0, "reach": 0.0, "sweep": [0.0, 0.0], "lunge": 1.0,
		"str": "special", "stop": 0.0, "two": false, "sfx": "void", "kick": 0.06, "special": "void_slash",
		"arm": [[0.0, 0.10, 0.0, 0.12, 0.6, 0.0, 0], [0.26, 0.9, 1.9, 0.3, 0.6, -0.3, 2], [0.4, 1.1, -0.6, 1.1, 0.15, 0.3, 1], [0.7, 1.0, -0.7, 1.1, 0.2, 0.3, 2], [1.0, 0.10, 0.0, 0.12, 0.6, 0.0, 0]],
		"body": [[0.0, 0.0, 0.0, 0.0, 0.0, 0.0], [0.26, 0.1, 0.6, 0.0, -0.03, -0.05], [0.42, -0.3, -0.7, -0.1, 0.04, 0.05], [1.0, 0.0, 0.0, 0.0, 0.0, 0.0]]},
	"burst": {"dur": 0.7, "act": [0.26, 0.32], "chain_at": 0.5, "dmg": 0.0, "poise": 0.0, "reach": 0.0, "sweep": [0.0, 0.0], "lunge": 0.0,
		"str": "special", "stop": 0.08, "two": true, "sfx": "void", "kick": 0.15, "special": "burst",
		"arm": [[0.0, 0.10, 0.0, 0.12, 0.6, 0.0, 0], [0.3, 0.6, 0.3, 1.9, 1.5, 0.5, 2], [0.38, 0.3, 0.2, 0.3, 0.3, -0.5, 1], [0.7, 0.25, 0.2, 0.3, 0.35, -0.5, 2], [1.0, 0.10, 0.0, 0.12, 0.6, 0.0, 0]],
		"body": [[0.0, 0.0, 0.0, 0.0, 0.0, 0.0], [0.3, 0.2, 0.0, 0.0, 0.18, 0.0], [0.38, -0.5, 0.0, 0.0, -0.1, 0.16], [0.75, -0.3, 0.0, 0.0, -0.06, -0.06], [1.0, 0.0, 0.0, 0.0, 0.0, 0.0]]},
	"exec": {"dur": 1.25, "act": [0.62, 0.7], "chain_at": 1.1, "dmg": 0.0, "poise": 0.0, "reach": 0.0, "sweep": [0.0, 0.0], "lunge": 0.0,
		"str": "special", "stop": 0.16, "two": true, "sfx": "swing_heavy", "kick": 0.22, "special": "exec",
		"arm": [[0.0, 0.10, 0.0, 0.12, 0.6, 0.0, 0], [0.3, 0.95, -0.5, 1.75, 1.8, 0.6, 2], [0.48, 0.95, -0.5, 1.8, 1.85, 0.65, 0], [0.56, 0.1, 0.2, 0.6, 0.15, -0.8, 1], [0.85, 0.1, 0.2, 0.55, 0.2, -0.8, 0], [1.0, 0.10, 0.0, 0.12, 0.6, 0.0, 0]],
		"body": [[0.0, 0.0, 0.0, 0.0, 0.0, 0.0], [0.3, 0.25, 0.3, 0.0, 0.1, -0.1], [0.48, 0.15, 0.2, 0.0, 0.45, 0.0], [0.56, -0.55, -0.1, 0.0, 0.05, 0.14], [0.85, -0.5, 0.0, 0.0, -0.12, -0.1], [1.0, 0.0, 0.0, 0.0, 0.0, 0.0]]},
}
const GUARD_ARM := [0.55, 1.25, 1.35, 1.45, 0.55]
const GUARD_BODY := [0.06, 0.25, 0.0, -0.05, -0.05]
const CHARGE_ARM := [0.95, -0.5, 1.7, 1.8, 0.6]

var g                      # the game (sanctuary_game.gd)
var fx: ImpactFX
var trail: ImpactFX.SwordTrail
var _players: Array[AudioStreamPlayer3D] = []
var _pi := 0

var atk := ""
var atk_t := 0.0
var atk_def: Dictionary = {}
var atk_hits: Dictionary = {}
var atk_dmg_mul := 1.0
var atk_face := Vector3.FORWARD
var _impact_done := false
var buffered := ""
var buffer_t := 0.0
var chain := 0
var chain_t := 0.0
var last_heavy_t := 9.0
var rmb_down := false
var rmb_t := 0.0
var charging := false
var guard := false
var guard_t := 0.0
var guard_break_t := 0.0
var counter_t := 0.0
var since_dodge := 9.0
var echo_t := 0.0
var echo_cd := 0.0
var lock_target = null
var severance := 0.0
var sev_t := 0.0
var cds := {"void_slash": 0.0, "burst": 0.0}
var cam_kick := Vector3.ZERO
var framing := 0.0
var _hitstop_end := 0
var _slow_end := 0
var _slow_scale := 1.0
var _legacy: LegacyTarget
var _sev_told := false
var stats := {"hits": 0, "parries": 0, "blocks": 0, "perfect_dodges": 0, "executions": 0, "attacks": 0}
var projectiles: Array[Dictionary] = []

func setup(game) -> void:
	g = game
	fx = ImpactFX.new()
	g.world_root.add_child(fx)
	trail = ImpactFX.SwordTrail.new()
	g.world_root.add_child(trail)
	for i in range(6):
		var ap := AudioStreamPlayer3D.new()
		ap.max_distance = 40.0
		ap.unit_size = 6.0
		g.world_root.add_child(ap)
		_players.append(ap)
	_legacy = LegacyTarget.new(game)

# ------------------------------------------------------------------------------------------------
# Sound, hit-stop, slow motion
# ------------------------------------------------------------------------------------------------
func sfx(name: String, pos: Vector3, vol_db: float = 0.0, pitch: float = 1.0) -> void:
	if _players.is_empty():
		return
	var ap := _players[_pi]
	_pi = (_pi + 1) % _players.size()
	ap.stream = CombatAudio.get_sound(name)
	ap.volume_db = vol_db
	ap.pitch_scale = pitch * randf_range(0.94, 1.06)
	ap.global_position = pos
	ap.play()

func hitstop(seconds: float) -> void:
	if seconds <= 0.0 or OS.get_cmdline_user_args().has("--no-hitstop"):
		return
	_hitstop_end = maxi(_hitstop_end, Time.get_ticks_msec() + int(seconds * 1000.0))
	Engine.time_scale = 0.06

func slow_motion(seconds: float, scale: float) -> void:
	if OS.get_cmdline_user_args().has("--no-hitstop"):
		return
	_slow_end = maxi(_slow_end, Time.get_ticks_msec() + int(seconds * 1000.0))
	_slow_scale = scale

func _update_time_scale() -> void:
	var now := Time.get_ticks_msec()
	if now < _hitstop_end:
		Engine.time_scale = 0.06
	elif now < _slow_end:
		Engine.time_scale = _slow_scale
	elif Engine.time_scale != 1.0:
		Engine.time_scale = 1.0

func release_time() -> void:
	_hitstop_end = 0
	_slow_end = 0
	Engine.time_scale = 1.0

# ------------------------------------------------------------------------------------------------
# Targets
# ------------------------------------------------------------------------------------------------
func targets() -> Array:
	var out: Array = []
	if _legacy.alive():
		out.append(_legacy)
	if g.combat_dir != null:
		for f in g.combat_dir.foes:
			if f.alive():
				out.append(f)
	return out

func _kpos() -> Vector3:
	return g.player.global_position

func _fwd() -> Vector3:
	var f: Vector3 = -g.player.global_transform.basis.z
	f.y = 0.0
	return f.normalized() if f.length_squared() > 0.0001 else Vector3.FORWARD

func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)

func _los(a: Vector3, b: Vector3, exclude: Array) -> Dictionary:
	var space: PhysicsDirectSpaceState3D = g._get_direct_space_state()
	if space == null:
		return {}
	var ex: Array[RID] = []
	ex.assign(exclude)
	var q := PhysicsRayQueryParameters3D.create(a, b, 1 | 2, ex)
	return space.intersect_ray(q)

func _input_dir() -> Vector3:
	var v := Vector2.ZERO
	if Input.is_key_pressed(KEY_A):
		v.x -= 1.0
	if Input.is_key_pressed(KEY_D):
		v.x += 1.0
	if Input.is_key_pressed(KEY_W):
		v.y -= 1.0
	if Input.is_key_pressed(KEY_S):
		v.y += 1.0
	if v.length_squared() < 0.01:
		return Vector3.ZERO
	var r: Vector3 = g.camera.global_transform.basis.x
	var f: Vector3 = -g.camera.global_transform.basis.z
	return _flat(r * v.x + f * -v.y).normalized()

func _cam_fwd() -> Vector3:
	return _flat(-g.camera.global_transform.basis.z).normalized()

## Lock target if any, else the best target in front of where Kael means to strike.
func _pick_target(max_range: float):
	if lock_target != null and lock_target.alive():
		return lock_target
	var want := _input_dir()
	if want == Vector3.ZERO:
		want = _cam_fwd()
	var best = null
	var best_score := 1.0e9
	for t in targets():
		var rel := _flat(t.node().global_position - _kpos())
		var d := rel.length() - float(t.radius())
		if d > max_range:
			continue
		var ang := rad_to_deg(want.angle_to(rel.normalized())) if rel.length() > 0.05 else 0.0
		if ang > SOFT_ANGLE:
			continue
		var score := d + ang * 0.04
		if score < best_score:
			best_score = score
			best = t
	return best

# ------------------------------------------------------------------------------------------------
# Input
# ------------------------------------------------------------------------------------------------
func busy() -> bool:
	return atk != "" or charging or guard_break_t > 0.0

func on_light() -> void:
	if g.player_dead:
		return
	if guard and guard_t > PARRY_WINDOW:
		_try_special("void_slash")
		return
	if atk != "" or charging:
		buffered = "light"
		buffer_t = 0.45
		return
	if counter_t > 0.0 and has_tech("riposte"):
		counter_t = 0.0
		_start("riposte")
		return
	if since_dodge < 0.4:
		_start("dodge")
		return
	if _running():
		_start("run")
		return
	_start_light()

func _running() -> bool:
	return Input.is_key_pressed(KEY_SHIFT) and _flat(g.player.velocity).length() > 6.0 * 1.15

func _start_light() -> void:
	var n := chain + 1 if chain_t > 0.0 else 1
	if n > (4 if has_tech("finisher") else 3):
		n = 1
	chain = n
	_start("l" + str(n))

func on_heavy_press() -> void:
	if g.player_dead:
		return
	if guard and guard_t > PARRY_WINDOW:
		_try_special("burst")
		return
	rmb_down = true
	rmb_t = 0.0
	if atk != "":
		buffered = "heavy"
		buffer_t = 0.45

func on_heavy_release() -> void:
	if not rmb_down:
		return
	rmb_down = false
	if charging:
		var k := clampf((rmb_t - 0.35) / 0.85, 0.0, 1.0)
		charging = false
		atk_dmg_mul = 1.0 + 0.7 * k
		_start("hc")
		if k >= 0.95 and GameState.corruption >= 25.0:
			atk_def["void"] = true
		return
	if atk != "":
		return
	_start_heavy()

func _start_heavy() -> void:
	# A heavy after a light (or right after another heavy) becomes the wide sweep.
	var sweep := (chain_t > 0.0 and chain > 0) or last_heavy_t < 0.5
	chain = 0
	chain_t = 0.0
	_start("h2" if sweep else "h1")

func on_guard(pressed: bool) -> void:
	if pressed:
		if guard_break_t > 0.0 or g.player_dead:
			return
		guard = true
		guard_t = 0.0
		if atk != "" and atk_t >= float(atk_def["act"][1]):
			_end_attack()   # guard cancels recovery (Sekiro-style deflect from a follow-through)
	else:
		guard = false

func on_dodge() -> void:
	since_dodge = 0.0
	chain = 0
	chain_t = 0.0
	if atk != "":
		_end_attack()
	charging = false

## The base _dodge runs unless this says the current attack is still committed.
func dodge_blocked() -> bool:
	if guard_break_t > 0.0:
		return true
	if atk == "":
		return false
	# Anticipation of a heavy is a commitment; light anticipation and every recovery can be cancelled.
	var act0 := float(atk_def["act"][0])
	return String(atk_def["str"]) != "light" and atk_t < act0

func toggle_lock() -> void:
	if lock_target != null:
		lock_target = null
		return
	var best = null
	var best_score := 1.0e9
	var cf := _cam_fwd()
	for t in targets():
		var rel := _flat(t.node().global_position - _kpos())
		var d := rel.length()
		if d > LOCK_RANGE:
			continue
		var ang := rad_to_deg(cf.angle_to(rel.normalized())) if d > 0.05 else 0.0
		if ang > 70.0:
			continue
		var score := ang + d * 1.5
		if score < best_score:
			best_score = score
			best = t
	lock_target = best

func switch_target(dirn: int) -> void:
	if lock_target == null:
		return
	var cam: Camera3D = g.camera
	var cur_x := cam.unproject_position(lock_target.node().global_position).x
	var best = null
	var best_dx := 1.0e9
	for t in targets():
		if t == lock_target:
			continue
		var p: Vector3 = t.node().global_position
		if cam.is_position_behind(p) or _flat(p - _kpos()).length() > LOCK_RANGE:
			continue
		var dx := (cam.unproject_position(p).x - cur_x) * float(dirn)
		if dx > 0.0 and dx < best_dx:
			best_dx = dx
			best = t
	if best != null:
		lock_target = best

func can_execute():
	for t in targets():
		if t.executable() and _flat(t.node().global_position - _kpos()).length() - float(t.radius()) < 2.2:
			return t
	return null

func try_execute() -> bool:
	if atk != "" or g.player_dead:
		return false
	var t = can_execute()
	if t == null:
		return false
	lock_target = t
	_start("exec")
	atk_hits[t] = true
	t.begin_execution(g.player.global_position)
	stats["executions"] += 1
	slow_motion(1.0, 0.7)
	return true

func has_tech(id: String) -> bool:
	if GameState.has_flag("tech." + id):
		return true
	if id == "severance":
		return true   # the fragment's own power: the meter is its only gate
	return int(g.level) >= int(TECH.get(id, 99))

## Techniques first learned at `lv` (for the level-up message).
func techs_at(lv: int) -> Array:
	var out: Array = []
	for id in TECH:
		if int(TECH[id]) == lv:
			out.append(String(TECH_NAME[id]))
	return out

func try_severance() -> bool:
	if not has_tech("severance"):
		g.show_toast("The fragment is silent. The Severance is not yet yours.", Color("#d8b4ff"), 3.0)
		return true
	if severance < 100.0 or sev_t > 0.0 or g.player_dead:
		return false
	sev_t = SEVERANCE_TIME
	severance = 0.0
	GameState.add_corruption(4.0)
	sfx("severance", _kpos(), 2.0)
	fx.ring(_kpos(), 6.0, Color(0.7, 0.3, 1.0, 0.9), 0.6)
	fx.burst("void", _kpos() + Vector3.UP, Vector3.UP, 2.0)
	fx.flash(_kpos() + Vector3.UP * 1.5, Color("#a050ff"), 6.0, 9.0)
	slow_motion(0.35, 0.3)
	g._show_message("SEVERANCE")
	if not _sev_told:
		_sev_told = true
		g.show_toast("The fragment answers through Varynth. It always answers.", Color("#d8b4ff"), 4.0)
	# Severance knocks back and staggers everything close when it ignites.
	for t in targets():
		var rel := _flat(t.node().global_position - _kpos())
		if rel.length() < 4.5:
			t.hit({"dmg": 18.0, "poise": 50.0, "dir": rel.normalized(), "str": "heavy", "msg": "SEVERANCE", "pos": t.node().global_position + Vector3.UP, "knock": 7.0})
	return true

func _try_special(id: String) -> void:
	if not has_tech(id):
		g._show_message(("VOID SLASH" if id == "void_slash" else "SHADOW BURST") + " not yet learned (level " + str(TECH[id]) + ")")
		return
	if atk != "" or float(cds[id]) > 0.0:
		if float(cds[id]) > 0.0:
			g._show_message(("VOID SLASH" if id == "void_slash" else "SHADOW BURST") + " recovering  " + str(snappedf(float(cds[id]), 0.1)) + "s")
		return
	cds[id] = 5.0 if id == "void_slash" else 9.0
	if id == "void_slash":
		GameState.add_corruption(0.5)
	else:
		GameState.add_corruption(1.0)
	_start(id)

# ------------------------------------------------------------------------------------------------
# Attack state
# ------------------------------------------------------------------------------------------------
func _start(id: String) -> void:
	atk = id
	atk_t = 0.0
	atk_def = (ATTACKS[id] as Dictionary).duplicate()
	if id != "hc":
		atk_dmg_mul = 1.0
	atk_hits.clear()
	_impact_done = false
	buffered = ""
	stats["attacks"] += 1
	if not id.begins_with("l"):
		chain = 0 if id != "run" and id != "dodge" else chain
	if id == "h1" or id == "h2" or id == "hc":
		last_heavy_t = 0.0
	# Face the target (or where Kael means to strike). Snap most of the way now, the rest eases in
	# during the anticipation so a fast foe stepping aside is still tracked a little.
	var t = _pick_target(SOFT_RANGE + float(atk_def["lunge"]) * 0.4) if id != "exec" else lock_target
	var face := _input_dir()
	if t != null:
		face = _flat(t.node().global_position - _kpos()).normalized()
	elif face == Vector3.ZERO:
		face = _cam_fwd() if lock_target == null else _fwd()
	atk_face = face
	g._face_direction(face, 0.0, true)
	var dur := float(atk_def["dur"])
	g.atk_arm_keys = atk_def["arm"]
	g.atk_body_keys = atk_def["body"]
	g.atk_two_hand = bool(atk_def["two"])
	g._trigger_kael_action("atk", dur)
	g.attack_cooldown = 0.0
	trail.active = String(atk_def["str"]) != "special" or id == "void_slash" or id == "exec"
	trail.color = Color(0.72, 0.4, 1.0, 0.7) if sev_t > 0.0 or bool(atk_def.get("void", false)) else Color(0.95, 0.93, 0.86, 0.5)
	if id == "hc" or id == "exec":
		trail.color = Color(1.0, 0.85, 0.6, 0.65) if sev_t <= 0.0 else trail.color

func _end_attack() -> void:
	atk = ""
	trail.active = false
	if g.kael_action == "atk":
		g.kael_action_t = g.kael_action_dur   # let the body ease back to the guard stance

func physics_update(delta: float) -> void:
	_update_time_scale()
	since_dodge += delta
	last_heavy_t += delta
	chain_t = maxf(0.0, chain_t - delta)
	buffer_t = maxf(0.0, buffer_t - delta)
	counter_t = maxf(0.0, counter_t - delta)
	echo_cd = maxf(0.0, echo_cd - delta)
	echo_t = maxf(0.0, echo_t - delta)
	guard_break_t = maxf(0.0, guard_break_t - delta)
	for k in cds.keys():
		cds[k] = maxf(0.0, float(cds[k]) - delta)
	if sev_t > 0.0:
		sev_t = maxf(0.0, sev_t - delta)
		if sev_t <= 0.0:
			g._show_message("The fragment quiets.")
	if lock_target != null and (not lock_target.alive() or _flat(lock_target.node().global_position - _kpos()).length() > LOCK_RANGE + 6.0):
		lock_target = null
		toggle_lock()   # GoW: the lock passes to the next foe when the target falls
		if lock_target == null:
			pass
	if g.player_dead:
		atk = ""
		charging = false
		guard = false
		trail.active = false
		return
	if guard:
		guard_t += delta
		if not Input.is_key_pressed(KEY_Q) and not OS.get_cmdline_user_args().has("--bot-guard"):
			guard = false
	# Charging the heavy: after 0.35 s held the windup becomes a charge; hold up to 1.2 s.
	if rmb_down:
		rmb_t += delta
		if not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and not g.has_meta("bot_rmb"):
			on_heavy_release()
		elif atk == "" and not charging and rmb_t >= 0.35 and has_tech("charged"):
			charging = true
			sfx("void" if GameState.corruption >= 25.0 else "swing_heavy", _kpos(), -10.0, 0.6)
	if charging:
		var k := clampf((rmb_t - 0.35) / 0.85, 0.0, 1.0)
		g.atk_arm_keys = [[0.0] + CHARGE_ARM + [0], [1.0] + CHARGE_ARM + [0]]
		g.atk_body_keys = [[0.0, 0.28, 0.55, 0.0, -0.06 - 0.05 * k, -0.12], [1.0, 0.28, 0.55, 0.0, -0.06 - 0.05 * k, -0.12]]
		g.atk_two_hand = true
		g._trigger_kael_action("atk", 0.3)
		if k >= 1.0 and fmod(rmb_t, 0.25) < delta:
			fx.burst("void" if GameState.corruption >= 25.0 else "amber", _tip(), Vector3.UP, 0.5)
	elif guard and atk == "":
		g.atk_arm_keys = [[0.0] + GUARD_ARM + [0], [1.0] + GUARD_ARM + [0]]
		g.atk_body_keys = [[0.0] + GUARD_BODY, [1.0] + GUARD_BODY]
		g.atk_two_hand = true
		g._trigger_kael_action("atk", 0.25)
	if atk == "":
		trail.tick(delta)
		if buffered != "" and buffer_t > 0.0:
			_consume_buffer()
		return
	atk_t += delta
	var act0 := float(atk_def["act"][0])
	var act1 := float(atk_def["act"][1])
	var dur := float(atk_def["dur"])
	# Ease the last of the facing in during anticipation (tracks a sidestepping target a little).
	if atk_t < act0 and atk != "exec":
		var t = _pick_target(SOFT_RANGE)
		if t != null:
			var want := _flat(t.node().global_position - _kpos()).normalized()
			g._face_direction(want, delta * 0.6)
	# Lunge: the step into the strike happens at the start of the active window.
	if atk_t - delta < act0 and atk_t >= act0:
		var lunge := float(atk_def["lunge"])
		var tgt = _pick_target(SOFT_RANGE + lunge * 0.3)
		if tgt != null:
			# Never lunge through the target: stop at striking distance.
			var gap := _flat(tgt.node().global_position - _kpos()).length() - float(tgt.radius()) - 1.3
			lunge = clampf(gap * 3.0, 0.0, lunge)
		g.push_vel += _fwd() * lunge * (1.4 if atk_def.has("leap") else 1.0)
		var vol := -4.0 if String(atk_def["str"]) == "light" else 0.0
		sfx(String(atk_def["sfx"]), _kpos() + Vector3.UP, vol, 1.0 + randf_range(-0.05, 0.05))
		if atk_def.has("special"):
			_special(String(atk_def["special"]))
	trail.push(_hilt(), _tip())
	trail.tick(delta)
	if atk_t >= act0 and atk_t <= act1 + delta and float(atk_def["dmg"]) > 0.0:
		_sweep_hits(atk_t, delta, act0, act1)
	if atk_t >= act1 and not _impact_done:
		_impact_done = true
		if atk_def.has("ground"):
			_ground_impact()
	if atk_t >= act1:
		trail.active = false
	# Chain window: the next buffered input may start once the strike is through.
	if atk_t >= float(atk_def["chain_at"]) and buffered != "" and buffer_t > 0.0:
		if atk.begins_with("l"):
			chain_t = 0.6
		_end_attack()
		_consume_buffer()
		return
	if atk_t >= dur:
		if atk.begins_with("l"):
			chain_t = 0.55
			if atk == "l4":
				chain = 0
				chain_t = 0.0
		elif atk == "run" or atk == "dodge" or atk == "riposte":
			chain = 1
			chain_t = 0.5
		_end_attack()

func _consume_buffer() -> void:
	var b := buffered
	buffered = ""
	if b == "light":
		if counter_t > 0.0:
			counter_t = 0.0
			_start("riposte")
		elif since_dodge < 0.4:
			_start("dodge")
		else:
			_start_light()
	elif b == "heavy":
		if rmb_down and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
			return   # still held: it becomes a charge
		_start_heavy()

func move_scale() -> float:
	if guard_break_t > 0.0:
		return 0.0
	if charging:
		return 0.15
	if atk != "":
		var act1 := float(atk_def["act"][1])
		if atk == "exec":
			return 0.0
		return 0.0 if atk_t < act1 else (0.35 if String(atk_def["str"]) == "light" else 0.1)
	if guard:
		return 0.45
	return 1.0

## True while the combat layer owns Kael's facing (attacks, guard, charge, lock-on).
func owns_facing() -> bool:
	return atk != "" or charging or guard or lock_target != null

func face_update(delta: float, move_dir: Vector3) -> void:
	if atk != "" or charging:
		return
	if lock_target != null and lock_target.alive():
		var want := _flat(lock_target.node().global_position - _kpos()).normalized()
		g._face_direction(want, delta)
	elif guard:
		g._face_direction(_cam_fwd() if move_dir == Vector3.ZERO else _cam_fwd(), delta)

# ------------------------------------------------------------------------------------------------
# Hit detection: the strike sweeps an arc in Kael's frame (from the attack's start angle to its end
# angle over the active window, matching the arm keys) and the real blade segment is tested too.
# Each foe is struck once per swing; a wall between Kael and the foe stops the blade.
# ------------------------------------------------------------------------------------------------
func _hilt() -> Vector3:
	var grip = g.get("sword_grip")
	if grip != null and is_instance_valid(grip):
		return (grip as Node3D).global_position
	return _kpos() + Vector3.UP * 1.2

func _tip() -> Vector3:
	var grip = g.get("sword_grip")
	if grip != null and is_instance_valid(grip):
		var gn := grip as Node3D
		return gn.global_position + (-gn.global_transform.basis.z).normalized() * 1.22
	return _kpos() + Vector3.UP * 1.2 + _fwd() * 1.4

func _sweep_hits(t: float, delta: float, act0: float, act1: float) -> void:
	var sw: Array = atk_def["sweep"]
	var a0 := float(sw[0])
	var a1 := float(sw[1])
	var u0 := clampf((t - delta - act0) / maxf(act1 - act0, 0.001), 0.0, 1.0)
	var u1 := clampf((t - act0) / maxf(act1 - act0, 0.001), 0.0, 1.0)
	var lo := minf(lerpf(a0, a1, u0), lerpf(a0, a1, u1))
	var hi := maxf(lerpf(a0, a1, u0), lerpf(a0, a1, u1))
	var vertical := absf(a1 - a0) < 1.0
	var width := float(atk_def.get("width", 14.0))
	var reach := float(atk_def["reach"]) * (1.15 if sev_t > 0.0 else 1.0)
	var f := _fwd()
	var right := Vector3(-f.z, 0.0, f.x)   # Kael's right in the ground plane
	var tip := _tip()
	var hilt := _hilt()
	for tg in targets():
		if atk_hits.has(tg):
			continue
		var body: Node3D = tg.node()
		var rel := _flat(body.global_position - _kpos())
		var d := rel.length()
		var rad := float(tg.radius())
		if d - rad > reach:
			continue
		if absf(body.global_position.y - _kpos().y) > 2.6 + float(tg.height()) * 0.5:
			continue
		var ang := 0.0
		if d > 0.05:
			ang = rad_to_deg(atan2(rel.dot(right), rel.dot(f)))
		var pad := width + rad_to_deg(atan2(rad, maxf(d, 0.3)))
		var in_arc := false
		if vertical:
			in_arc = u1 >= 0.45 and absf(ang) <= pad
		else:
			in_arc = ang >= lo - pad and ang <= hi + pad
		# The real blade passing through the foe's capsule counts as well.
		if not in_arc:
			var axis_a := body.global_position + Vector3.UP * 0.2
			var axis_b := body.global_position + Vector3.UP * maxf(1.0, float(tg.height()) - 0.4)
			var dd := _seg_seg(hilt, tip, axis_a, axis_b)
			in_arc = dd < rad + 0.15
		if not in_arc:
			continue
		atk_hits[tg] = true
		var chest := body.global_position + Vector3.UP * minf(1.2, float(tg.height()) * 0.55)
		# Bosses keep their own reach rules (the Monarch's growth node sits on the trunk itself).
		var block := {} if tg.boss() else _los(_kpos() + Vector3.UP * 1.2, chest, [g.player.get_rid(), (body as CollisionObject3D).get_rid()] if body is CollisionObject3D else [g.player.get_rid()])
		if not block.is_empty():
			# The blade meets stone first: sparks on the wall, no damage through it.
			fx.burst("metal", block["position"], block["normal"], 0.8)
			sfx("hit_stone", block["position"], -6.0, 1.3)
			hitstop(0.03)
			continue
		_apply_hit(tg, rel.normalized() if d > 0.05 else f)

func _seg_seg(p1: Vector3, q1: Vector3, p2: Vector3, q2: Vector3) -> float:
	var best := 1.0e9
	for i in range(6):
		var a := p1.lerp(q1, float(i) / 5.0)
		var ab := q2 - p2
		var k := clampf((a - p2).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
		best = minf(best, a.distance_to(p2 + ab * k))
	return best

func _str_mul() -> float:
	var m := atk_dmg_mul
	if sev_t > 0.0:
		m *= 1.35
	if echo_t > 0.0:
		m *= 1.5
	return m

func _apply_hit(tg, dir: Vector3) -> void:
	var body: Node3D = tg.node()
	var strength := String(atk_def["str"])
	var dmg := float(atk_def["dmg"]) * _str_mul()
	var poise := float(atk_def["poise"]) * (1.8 if sev_t > 0.0 else 1.0) * (1.5 if echo_t > 0.0 else 1.0)
	if tg.staggered():
		dmg *= 1.25   # stagger punish
	echo_t = 0.0
	var pos := body.global_position + Vector3.UP * minf(1.25, float(tg.height()) * 0.55) - dir * float(tg.radius()) * 0.8
	var info := {"dmg": dmg, "poise": poise, "dir": dir, "str": strength, "attack": atk, "msg": _msg(), "pos": pos, "knock": float(atk_def.get("knock", 1.6 if strength == "light" else 3.5))}
	tg.hit(info)
	stats["hits"] += 1
	var mat := String(tg.material())
	var heavy := strength == "heavy"
	fx.burst(mat, pos, -dir + Vector3.UP * 0.4, 1.6 if heavy else 1.0)
	if mat == "metal" or mat == "stone":
		fx.burst("metal", pos, -dir + Vector3.UP * 0.6, 0.6)
	if sev_t > 0.0 or bool(atk_def.get("void", false)):
		fx.burst("void", pos, dir + Vector3.UP * 0.3, 1.0)
	fx.flash(pos, Color("#ffd9a0") if mat == "metal" else Color("#ffe8c8"), 3.0 if heavy else 1.8, 4.0)
	sfx(CombatAudio.hit_sound_for(mat), pos, 0.0 if heavy else -3.0, 0.85 if heavy else 1.0)
	hitstop(float(atk_def["stop"]) * (1.2 if tg.boss() else 1.0))
	cam_kick += dir * float(atk_def["kick"]) + Vector3.DOWN * float(atk_def["kick"]) * (0.6 if heavy else 0.2)
	severance = minf(100.0, severance + (6.0 if heavy else 3.0)) if sev_t <= 0.0 else severance

func _msg() -> String:
	match atk:
		"l1", "l2", "l3":
			return "SWORD HIT"
		"l4":
			return "VARYNTH FINISHER"
		"h1":
			return "OVERHEAD CLEAVE"
		"h2":
			return "SWEEPING CLEAVE"
		"hc":
			return "SUNDERING LEAP" if not bool(atk_def.get("void", false)) else "HOLLOW SUNDERING"
		"run":
			return "RUNNING CLEAVE"
		"dodge":
			return "SHADOW COUNTER"
		"riposte":
			return "RIPOSTE"
	return "SWORD HIT"

## Heavy strikes that meet the ground: shock ring, debris, and an area hit around the blade's point.
func _ground_impact() -> void:
	var center := _kpos() + _fwd() * 2.0
	var r := float(atk_def["ground"]) * (1.2 if sev_t > 0.0 else 1.0)
	var hy := center.y
	if g.hf != null:
		hy = g.hf.height_at(center.x, center.z)
	var gp := Vector3(center.x, minf(hy, _kpos().y - 0.8) if absf(hy - _kpos().y) > 3.0 else hy, center.z)
	fx.ring(gp, r, Color(1.0, 0.8, 0.5, 0.8) if sev_t <= 0.0 else Color(0.7, 0.35, 1.0, 0.9), 0.35)
	fx.burst("dust", gp, Vector3.UP, 1.2)
	fx.burst("stone", gp, Vector3.UP, 1.0)
	sfx("slam", gp, 0.0 if atk == "hc" else -4.0)
	var void_hit := sev_t > 0.0 or bool(atk_def.get("void", false))
	if void_hit:
		fx.burst("void", gp, Vector3.UP, 1.6)
		fx.ring(gp, r * 1.3, Color(0.55, 0.2, 0.9, 0.7), 0.5)
	for tg in targets():
		var rel := _flat(tg.node().global_position - gp)
		if rel.length() - float(tg.radius()) > r * (1.3 if void_hit else 1.0):
			continue
		if atk_hits.has(tg):
			if void_hit:
				tg.hit({"dmg": 14.0, "poise": 15.0, "dir": rel.normalized(), "str": "light", "msg": "HOLLOW ERUPTION", "pos": tg.node().global_position + Vector3.UP, "knock": 2.0})
			continue
		atk_hits[tg] = true
		_apply_hit(tg, rel.normalized() if rel.length() > 0.05 else _fwd())

func _special(id: String) -> void:
	match id:
		"void_slash":
			var origin := _kpos() + Vector3.UP * 1.1 + _fwd() * 0.8
			var mesh := MeshInstance3D.new()
			mesh.mesh = g.fx3d._arc_sheet(1.0, 1.7, -0.9, 0.9, 20)
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.albedo_color = Color(0.75, 0.35, 1.0, 0.85)
			mesh.material_override = m
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			g.world_root.add_child(mesh)
			mesh.global_position = origin
			mesh.global_rotation = Vector3(0.0, atan2(-_fwd().x, -_fwd().z) + PI * 0.5, deg_to_rad(18.0))
			projectiles.append({"node": mesh, "pos": origin, "dir": _fwd(), "speed": 24.0, "life": 0.5, "hit": {}, "dmg": 34.0 * (1.35 if sev_t > 0.0 else 1.0)})
			fx.flash(origin, Color("#a050ff"), 3.0, 5.0)
		"burst":
			var c := _kpos()
			fx.ring(c, 4.6, Color(0.6, 0.25, 1.0, 0.9), 0.45)
			fx.burst("void", c + Vector3.UP * 0.6, Vector3.UP, 2.0)
			fx.flash(c + Vector3.UP, Color("#9040ff"), 5.0, 7.0)
			sfx("slam", c, 0.0, 0.7)
			for tg in targets():
				var rel := _flat(tg.node().global_position - c)
				if rel.length() - float(tg.radius()) <= 4.6:
					tg.hit({"dmg": 30.0 * (1.35 if sev_t > 0.0 else 1.0), "poise": 38.0, "dir": rel.normalized() if rel.length() > 0.05 else _fwd(), "str": "heavy", "msg": "SHADOW BURST", "pos": tg.node().global_position + Vector3.UP, "knock": 9.0})
					fx.burst("void", tg.node().global_position + Vector3.UP, rel.normalized(), 1.0)
			hitstop(0.08)
		"exec":
			pass

func update_projectiles(delta: float) -> void:
	for i in range(projectiles.size() - 1, -1, -1):
		var p: Dictionary = projectiles[i]
		var node: MeshInstance3D = p["node"]
		p["life"] = float(p["life"]) - delta
		var step: Vector3 = (p["dir"] as Vector3) * float(p["speed"]) * delta
		var from: Vector3 = p["pos"]
		var to: Vector3 = from + step
		var wall := _los(from, to, [g.player.get_rid()])
		if not wall.is_empty() or float(p["life"]) <= 0.0:
			if not wall.is_empty():
				fx.burst("void", wall["position"], wall["normal"], 1.0)
			if is_instance_valid(node):
				node.queue_free()
			projectiles.remove_at(i)
			continue
		p["pos"] = to
		if is_instance_valid(node):
			node.global_position = to
			(node.material_override as StandardMaterial3D).albedo_color.a = clampf(float(p["life"]) / 0.2, 0.0, 0.85)
		var hit: Dictionary = p["hit"]
		for tg in targets():
			if hit.has(tg):
				continue
			var rel := _flat(tg.node().global_position - to)
			if rel.length() - float(tg.radius()) < 1.4 and absf(tg.node().global_position.y + 1.0 - to.y) < 2.4:
				hit[tg] = true
				tg.hit({"dmg": float(p["dmg"]), "poise": 24.0, "dir": p["dir"], "str": "light", "msg": "VOID SLASH", "pos": to, "knock": 3.0})
				fx.burst("void", to, p["dir"], 1.2)
				sfx("hit_spirit", to, -2.0, 0.7)
				severance = minf(100.0, severance + 2.0) if sev_t <= 0.0 else severance

# ------------------------------------------------------------------------------------------------
# Incoming attacks: dodge (perfect dodge = Shadow Echo), parry, guard, or a hit.
# info: {"unblockable": bool, "heavy": bool, "name": String, "ranged": bool}
# Returns "dodged" | "parried" | "blocked" | "hit" | "none".
# ------------------------------------------------------------------------------------------------
func receive_attack(source_pos: Vector3, dmg: float, info: Dictionary = {}) -> String:
	if g.player_dead:
		return "none"
	var to_src := _flat(source_pos - _kpos())
	var dir_from_src := -to_src.normalized() if to_src.length() > 0.05 else -_fwd()
	if g.dodge_time > 0.0 or (g.player_iframes > 0.0 and since_dodge < 0.5):
		if since_dodge < ECHO_WINDOW and echo_cd <= 0.0:
			echo_cd = 2.0
			echo_t = 1.5
			stats["perfect_dodges"] += 1
			slow_motion(0.4, 0.35)
			fx.burst("void", _kpos() + Vector3.UP, Vector3.UP, 1.0)
			g._show_message("SHADOW ECHO")
		return "dodged"
	if g.player_iframes > 0.0:
		return "none"
	var frontal := to_src.length() < 0.05 or _fwd().dot(to_src.normalized()) > GUARD_FRONT_DOT
	var unblockable := bool(info.get("unblockable", false))
	if guard and frontal and not unblockable:
		var spark := _hilt().lerp(_tip(), 0.55)
		if guard_t <= PARRY_WINDOW:
			stats["parries"] += 1
			counter_t = 0.9
			severance = minf(100.0, severance + 12.0) if sev_t <= 0.0 else severance
			fx.burst("metal", spark, to_src.normalized() + Vector3.UP * 0.5, 2.0)
			fx.flash(spark, Color("#fff0c0"), 5.0, 5.0)
			sfx("parry", spark, 3.0)
			hitstop(0.09)
			slow_motion(0.25, 0.4)
			cam_kick += -to_src.normalized() * 0.06
			g._show_message("PARRY")
			return "parried"
		stats["blocks"] += 1
		fx.burst("metal", spark, to_src.normalized() + Vector3.UP * 0.4, 1.0)
		sfx("guard", spark, 0.0)
		if bool(info.get("heavy", false)):
			guard = false
			guard_break_t = 0.7
			g._trigger_kael_action("hurt", 0.5)
			g.push_vel += dir_from_src * 7.0
			g.player_health = maxf(1.0, g.player_health - dmg * 0.4)
			g._show_message("GUARD BROKEN")
		else:
			g.push_vel += dir_from_src * 4.0
			g.player_health = maxf(1.0, g.player_health - dmg * 0.12)
		g.hurt_flash = 0.08
		return "blocked"
	if sev_t > 0.0:
		dmg *= 0.6
	g._damage_player(dmg, dir_from_src)
	if g.player_iframes > 0.0:
		severance = minf(100.0, severance + dmg * 0.5) if sev_t <= 0.0 else severance
		# Getting hit interrupts Kael unless the fragment is driving him.
		if atk != "" and sev_t <= 0.0 and atk != "exec":
			_end_attack()
		charging = false
		rmb_down = false
		g.hurt_flash = 0.25
	return "hit"

# ------------------------------------------------------------------------------------------------
# Camera assistance: lock-on yaw, wider framing in a crowd, and impact kicks.
# ------------------------------------------------------------------------------------------------
func camera_assist(delta: float) -> void:
	var near := 0
	for t in targets():
		if _flat(t.node().global_position - _kpos()).length() < 9.0:
			near += 1
	framing = lerpf(framing, clampf(float(near - 1) / 3.0, 0.0, 1.0), 1.0 - exp(-delta * 2.0))
	if lock_target != null and lock_target.alive():
		var tp: Vector3 = lock_target.node().global_position
		var rel := _flat(tp - _kpos())
		if rel.length() > 1.2:
			var want_yaw := atan2(-rel.x, -rel.z)
			g.camera_yaw = lerp_angle(g.camera_yaw, want_yaw, 1.0 - exp(-delta * 5.0))
			var h := clampf((tp.y - _kpos().y) / maxf(rel.length(), 1.0), -0.6, 0.6)
			var want_pitch := clampf(0.2 - h * 0.6 + (0.08 if rel.length() < 3.0 else 0.0), -0.55, 0.6)
			g.camera_pitch = lerpf(g.camera_pitch, want_pitch, 1.0 - exp(-delta * 3.0))

func camera_offset(delta: float) -> Vector3:
	var o := cam_kick
	cam_kick = cam_kick.lerp(Vector3.ZERO, 1.0 - exp(-delta * 14.0))
	return o

func extra_distance() -> float:
	return framing * 1.1 + (0.4 if charging else 0.0) - (0.6 if atk == "exec" else 0.0)

func extra_fov() -> float:
	return framing * 5.0 + (4.0 if sev_t > 0.0 else 0.0)

func process(delta: float) -> void:
	update_projectiles(delta)

# ------------------------------------------------------------------------------------------------
class LegacyTarget:
	## The single-enemy encounters (bosses, Vareth foes, shades) as a strike target. Damage goes
	## through the game's own _damage_enemy so every boss rule (blocks, phases, yields) still holds.
	var g
	func _init(game) -> void:
		g = game
	func alive() -> bool:
		return not g.enemy_dead and is_instance_valid(g.enemy) and not g.current_encounter.is_empty()
	func node() -> Node3D:
		return g.enemy
	func _kind() -> String:
		return String(g.encounters[g.current_encounter]["kind"]) if not g.current_encounter.is_empty() else ""
	func radius() -> float:
		match _kind():
			"monarch":
				return 1.3
			"sentinel", "briar_stag":
				return 0.8
		return 0.55
	func height() -> float:
		return 3.6 if _kind() == "monarch" else 2.3
	func material() -> String:
		match _kind():
			"sentinel", "ilyra", "oathbroken":
				return "metal"
			"monarch", "root_husk", "briar_stag":
				return "wood"
			"spore_moth", "shade":
				return "spirit"
		return "flesh"
	func staggered() -> bool:
		return g.monarch != null and String(g.monarch.state) == "stagger"
	func executable() -> bool:
		return false
	func boss() -> bool:
		return true
	func hit(info: Dictionary) -> void:
		g._damage_enemy(float(info["dmg"]), String(info.get("msg", "SWORD HIT")))
	func begin_execution(_from: Vector3) -> void:
		pass
