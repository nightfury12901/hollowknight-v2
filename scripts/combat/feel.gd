extends RefCounted
## How the boss fights feel: every number of it, in one place. Tune here.
## ROLLED lists the fights that use it. A fight not in the list plays as it did before. `--old-feel` turns it off.

const ROLLED := ["sentinel", "gatebreaker", "oathbroken", "ilyra", "warden", "monarch", "tyrant", "sovereign", "memory_warden", "aera", "hollow_king", "first_kael"]

# --- weight -----------------------------------------------------------------------------------------
const STOP := {"light": 0.05, "heavy": 0.10, "last": 0.13, "parry": 0.13, "finisher": 0.20}      # seconds the blow holds
const SHAKE := {"light": 0.06, "heavy": 0.34, "last": 0.46, "parry": 0.26, "stagger": 0.45, "finisher": 0.7}
const PUSH_IN := {"light": 0.0, "heavy": -5.0, "last": -8.0, "parry": -6.0, "stagger": -7.0, "finisher": -4.0}      # degrees off the lens
const JOLT := {"light": 0.9, "heavy": 2.2}      # how hard his body is thrown by it
const SHOVE := {"light": 0.05, "heavy": 0.32}   # metres
## Everything that is not one of those fights: what the edge meets -> how much of the attack's own hold, how long it
## drags on its way out (seconds), how much the lens shakes.
const MEETS := {"flesh": [1.25, 0.07, 0.03], "wood": [1.45, 0.08, 0.05], "metal": [1.55, 0.03, 0.08], "stone": [1.7, 0.0, 0.11], "spirit": [0.6, 0.10, 0.0], "turned": [1.1, 0.0, 0.10]}
static func old_weight() -> bool: return OS.get_cmdline_user_args().has("--old-weight")
const REEL_AGAIN := 1.6                          # seconds before another heavy blow can stop him in his tracks

# --- contact ----------------------------------------------------------------------------------------
const TOUCH := 0.28          # the blade is this near his body when the hit counts (metres)
const TOUCH_LATE := 0.9      # and at the very end of the swing this will do
const LUNGE_GAP := 1.55      # a swing carries Kael to this far from the middle of him

# --- Kael's own hands and feet ------------------------------------------------------------------------
const BUFFER := 0.15                             # a press this long before he is free is kept; one made during a swing waits for its end
const LAST_BLOW := {"l4": 0.7, "h2": 0.6}        # the closing blow of each string, and how much further it reaches (metres)
const TAP := {"time": 0.22, "fast": 13.0, "slow": 6.0, "safe": 0.32}      # a dodge: one short step
const ROLL := {"time": 0.44, "fast": 13.5, "slow": 7.0, "safe": 0.48, "dur": 0.56, "again": 0.75, "tech": 1.2}
const TWICE := [0.05, 0.30]                      # a second press this soon after the first makes it a roll
const COMBO_UMBRA := 10.0                        # what the closing blow of a string is worth, on top of the blow

# --- openings ---------------------------------------------------------------------------------------
const PARRY_OPEN := 0.8
## A blow turned at the right moment throws whoever struck it open, in the middle of a string too, long enough for a full
## answer, every boss and every enemy. On Hard it is as it was built: only the last blow of a string, and PARRY_OPEN. `--old-parry` is that for all.
static func parry_breaks() -> bool:
	return int(round(preload("res://scripts/ui/user_settings.gd").boss("parry") * 10.0)) > 0 and not OS.get_cmdline_user_args().has("--old-parry")
static func parry_open() -> float:
	return preload("res://scripts/ui/user_settings.gd").boss("parry") if parry_breaks() else PARRY_OPEN
const PARRY_SLOW := [0.32, 0.35]                 # seconds, speed
const STAGGER := 3.5
const GET_UP_AFTER := 0.5                        # on the ground this long, a dodge puts him on his feet
const PRESS_AGAIN := 6.0                         # seconds between two attacks on a fallen Kael

# --- warnings ---------------------------------------------------------------------------------------
const PARRY_COL := Color(1.0, 0.68, 0.18)
const DODGE_COL := Color(1.0, 0.13, 0.06)
const HELD := 0.42                               # seconds the first blow of a string is held at the top (bosses on boss_base.gd)
const HELD_NEXT := 0.20                          # and each that follows it
const CARRY := 0.30                              # seconds the weight of the last blow keeps it where it finished
const CUE := 0.62                                # the weapon starts to glow this long before it falls
const CLOSE_IN := 0.55                           # in the last of the wind-up it steps to where its weapon will meet him
const CLOSE_FAST := 7.5                          # and no faster than this (m/s)
const KAEL_THICK := 0.34                         # his body, from its middle
const COCK := [0.42, 0.62, 0.86]                 # by this share of the wind-up the weapon is back; how far through the move that is; held until this

# --- camera -----------------------------------------------------------------------------------------
const KEEP_OUT := {"sentinel": 1.35, "gatebreaker": 1.4, "oathbroken": 1.05, "ilyra": 1.05, "monarch": 1.9, "tyrant": 1.1, "sovereign": 1.1, "memory_warden": 1.45, "hollow_king": 1.35}             # no lens nearer than this to the line from his feet to his helm
const LEAST_SHARE := 0.25                        # never so far that he is less of the picture than this

# --- trails, light, screen --------------------------------------------------------------------------
const TRAIL_LIFE := 0.15
const FLASH := 0.35                              # of what the flashes and light bursts used to be
const HOLD_SHOT := 2.0
const LIGHT_BACK := 2.0

static func off() -> bool: return OS.get_cmdline_user_args().has("--old-feel")
static func on(g) -> bool:
	return g != null and String(g.current_encounter) in ROLLED and not off()

## Numbers over heads are off unless they are asked for (Settings > Combat). In these fights words are too.
static func mute(g, text: String) -> bool:
	if off() or text.begins_with("+"):
		return false
	if text.is_valid_int():
		return not bool(preload("res://scripts/ui/user_settings.gd").get_("damage_numbers"))
	return on(g)

static func buses() -> void:
	if AudioServer.get_bus_index("Music") >= 0:
		return
	for n in ["SFX", "Music"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, n)
		AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), -21.0)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), -10.0)
	AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())
