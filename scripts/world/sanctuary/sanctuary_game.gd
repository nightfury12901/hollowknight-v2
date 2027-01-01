extends "res://scripts/visual_prototype/kael_rigged_game.gd"
## The Last Sanctuary: region gameplay layer on top of the existing rigged combat scene.
##
## Inheritance keeps every existing system (Kael's rig, combat, Shadow Arts, Sentinel AI, camera
## and the full-resolution world SubViewport) owned by the base scripts. This
## layer only overrides what assumed a flat world at y = 0, and adds: gravity + jump, interaction,
## dialogue, journal, quests, inventory effects, save/load, encounters and zone lighting.
##
## Controls added/changed: SPACE jump, C Shadow Step (was SPACE), F interact, J journal,
## H drink Ember Draught, F5 save, F9 load. All other existing bindings are unchanged.

const HeightField := preload("res://scripts/world/sanctuary/height_field.gd")
const Kit := preload("res://scripts/world/sanctuary/kit.gd")
const Region := preload("res://scripts/world/sanctuary/sanctuary_region.gd")
const MegascansDressing := preload("res://scripts/world/sanctuary/megascans_dressing.gd")
const ScanReskin := preload("res://scripts/world/sanctuary/scan_reskin.gd")
const SentinelBoss := preload("res://scripts/world/sanctuary/sentinel_boss.gd")
const DialogueUI := preload("res://scripts/dialogue/dialogue_ui.gd")
const JournalUI := preload("res://scripts/ui/journal_ui.gd")
const SkillUI := preload("res://scripts/ui/skill_ui.gd")
const MapUI := preload("res://scripts/ui/map_ui.gd")
const ToneSynth := preload("res://scripts/world/sanctuary/tone_synth.gd")
const VarethRegion := preload("res://scripts/world/vareth/vareth_region.gd")
const WorldHeight := preload("res://scripts/world/vareth/world_height.gd")
const AetherionRegion := preload("res://scripts/world/aetherion/aetherion_region.gd")
const VarethFoe := preload("res://scripts/world/vareth/vareth_foe.gd")
const MonarchBoss := preload("res://scripts/world/vareth/monarch_boss.gd")
const GoldenLook := preload("res://scripts/visual/golden_look.gd")
const CourtyardArt := preload("res://scripts/world/sanctuary/courtyard_art.gd")
const KaelLook := preload("res://scripts/character/kael_look.gd")
const KaelCombat := preload("res://scripts/combat/kael_combat.gd")
const CombatDirector := preload("res://scripts/combat/combat_director.gd")
const CombatHUD := preload("res://scripts/combat/combat_hud.gd")
var combat = null       # KaelCombat: Kael's moveset, lock-on, guard/parry, Severance
var ahead: Node = null
var combat_dir = null   # CombatDirector: squad encounters of the shared enemy framework
var combat_hud: Control
var _area_q: Dictionary = {}
var vfoe = null      # VarethFoe controller for the current Vareth encounter
var monarch = null   # MonarchBoss controller
var _regen_t := 0.0
var _forest_shadows := false
var _sanct_shadow: Array = []
const VARETH_SHADOW_DISTANCE := 40.0
## Vareth encounters (canon roster). Ground height comes from the world height field unless
## the fight is underground (then center.y / floor_y is the floor).
const VARETH_ENCOUNTERS := {
	"v_husk_gate": {"name": "ROOT HUSK", "kind": "root_husk", "spawn": Vector3(-254.0, 0.0, -1.0), "center": Vector3(-250.0, 0.0, -5.0), "radius": 9.0, "leash": 24.0, "health": 120.0, "flag": "enc.v_husk_gate.defeated", "vareth": true},
	"v_briar_stag": {"name": "THE BRIAR STAG", "kind": "briar_stag", "spawn": Vector3(-236.0, 0.0, -52.0), "center": Vector3(-232.0, 0.0, -47.0), "radius": 12.0, "leash": 32.0, "health": 260.0, "flag": "enc.v_briar_stag.defeated", "vareth": true},
	"v_poacher_canopy": {"name": "DISPLACED POACHER", "kind": "poacher", "spawn": Vector3(-206.0, 0.0, -118.0), "center": Vector3(-210.0, 0.0, -115.0), "radius": 8.0, "leash": 22.0, "health": 95.0, "flag": "enc.v_poacher_canopy.defeated", "vareth": true},
	"v_poacher_river": {"name": "DISPLACED POACHER", "kind": "poacher", "spawn": Vector3(-321.0, 0.0, 168.0), "center": Vector3(-325.0, 0.0, 165.0), "radius": 8.0, "leash": 22.0, "health": 95.0, "flag": "enc.v_poacher_river.defeated", "vareth": true},
	"v_moth_hollow": {"name": "SPORE MOTHS", "kind": "spore_moth", "spawn": Vector3(-279.0, -18.0, -44.0), "center": Vector3(-275.0, -18.0, -44.0), "radius": 7.0, "leash": 18.0, "health": 50.0, "flag": "enc.v_moth_hollow.defeated", "underground": true, "vareth": true},
	"v_husk_sanctum": {"name": "ROOT HUSK", "kind": "root_husk", "spawn": Vector3(-452.0, -4.0, 14.0), "center": Vector3(-452.0, -4.0, 20.0), "radius": 5.0, "leash": 16.0, "health": 140.0, "flag": "enc.v_husk_sanctum.defeated", "underground": true, "vareth": true},
	"v_moth_sanctum": {"name": "SPORE MOTHS", "kind": "spore_moth", "spawn": Vector3(-421.0, -12.0, -3.0), "center": Vector3(-423.0, -12.0, -3.0), "radius": 4.5, "leash": 14.0, "health": 60.0, "flag": "enc.v_moth_sanctum.defeated", "underground": true, "vareth": true},
	"monarch": {"name": "THE ROOTBOUND MONARCH", "kind": "monarch", "spawn": Vector3(-440.0, -24.0, -44.0), "center": Vector3(-440.0, -24.0, -40.0), "radius": 11.0, "leash": 28.0, "health": 900.0, "flag": "boss.monarch.defeated", "underground": true, "vareth": true},
}
## Vareth is built west of this seam in the same world; the Ancient Way tunnel crosses it.
const VARETH_SEAM_X := -131.0
var vareth: Node3D
var vareth_mix := 0.0
var aetherion: Node3D          # east, above the Silverspine lift (--no-aetherion skips it)
var aeth_mix := 0.0
var _sky_am := -1.0
var _vdiag_t := 0
var _vdiag := OS.get_cmdline_user_args().has("--vareth-diag")
var _sky_mat: ProceduralSkyMaterial
var _gold_sky: ShaderMaterial
var _moon_rot := Vector3.ZERO
var _sanctuary_nodes: Array = []

const GRAVITY := 24.0
const JUMP_VELOCITY := 7.4
const COYOTE_TIME := 0.14
const JUMP_BUFFER := 0.15
const MAX_FALL := 38.0
const START_POS := Vector3(1.5, 16.2, -117.0)
const START_YAW := PI
const KAEL_HALF := 0.9
const ENEMY_HALF := 1.15

const CharacterModel := preload("res://scripts/world/sanctuary/character_model.gd")
var dawn_rim: DirectionalLight3D
var _cam_probe: SphereShape3D = _make_cam_probe()
var cam_len := 6.0
var cam_climb := 0.0
var cam_avoid := Vector2.ZERO   # eased extra (pitch, yaw) in degrees while the view is boxed in
var zone_min_pitch := -90.0
var zone_max_pitch := 90.0
var zone_shoulder := CAMERA_SHOULDER
var cam_shoulder := CAMERA_SHOULDER
var cam_low := 0.0           # how far the pivot has come down: in a fight, and when a wall pushes the lens in
var boss_mood = preload("res://scripts/visual/boss_mood.gd").new()      # the light of a boss fight
var mood_ambient := Color("#2e3648")
var mood_energy := -1.0
var mood_fog := Color("#2a3240")
var enemy_model: Node3D
var enemy_model_state := -1
var talking_npc := ""
var hf  # HeightField, then WorldHeight (Sanctuary + Vareth) once Vareth is built
var kit: Kit
var region: Node3D
var moonlight: DirectionalLight3D
var world_env: Environment
var base_ambient := 0.16
var base_moon := 2.2

# Traversal
var vertical_velocity := 0.0
var coyote_t := 0.0
var jump_buffer_t := 0.0
var airborne_t := 0.0
var landing_squash := 0.0
var motion_lock := false
var last_safe_pos := START_POS

# UI
var dialogue_ui: Control
var map_ui: Control
var journal_ui: Control
var skill_ui: Control
var hop_v := 0.0             # an attack asks to leave the ground
var gate_yard = null         # the Gate-Breaker's gate and walls (gate_yard.gd)
var boss_ctl = null          # the running boss_base.gd fight, if any
## Bosses built on scripts/combat/boss_base.gd: encounter kind -> script.
## How much harder each great foe hits than its own table says.
const BITE := {"sentinel": 1.15, "gatebreaker": 1.4, "monarch": 1.3, "oathbroken": 1.2, "tyrant": 1.2, "sovereign": 1.2, "memory_warden": 1.2, "aera": 0.6, "hollow_king": 1.15, "first_kael": 1.5}
const BOSSES := {"gatebreaker": preload("res://scripts/combat/gate_breaker.gd"), "warden": preload("res://scripts/combat/warden_unbound.gd"),
	"oathbroken": preload("res://scripts/combat/oath_broken.gd"), "ilyra": preload("res://scripts/combat/guardian_ilyra.gd"),
	"tyrant": preload("res://scripts/combat/ashen_tyrant.gd"),
	"sovereign": preload("res://scripts/combat/drowned_sovereign.gd"), "memory_warden": preload("res://scripts/combat/memory_warden.gd"), "aera": preload("res://scripts/combat/aera_duel.gd"),
	"hollow_king": preload("res://scripts/combat/last_king.gd"), "first_kael": preload("res://scripts/combat/first_kael.gd")}
var prompt_label: Label
var quest_label: RichTextLabel
var goal_marker: Control
const HudScript := preload("res://scripts/ui/hud.gd")
const GoalMarker := preload("res://scripts/ui/goal_marker.gd")
const Cinematic := preload("res://scripts/ui/cinematic.gd")
const StoryCinematics := preload("res://scripts/world/sanctuary/story_cinematics.gd")
var cinematic: Control
var toast_box: VBoxContainer
var corruption_bar: HudBar
var fade_rect: ColorRect
var focused_interactable: Interactable
var title_card: Label
var title_card_t := 0.0

# Encounters: the base controller drives exactly one enemy. Each encounter re-uses that slot.
var encounters: Dictionary = {}
var current_encounter := ""
var combat_locked := false
var sfx_player: AudioStreamPlayer
var ambience_player: AudioStreamPlayer
var underground_mix := 0.0
var zone_name := ""
var autosave_cooldown := 0.0

# ------------------------------------------------------------------------------------------------
# Setup
# ------------------------------------------------------------------------------------------------
## Conventional 3D look: ACES tonemapping and glow; with Forward+ (the project renderer) also SSAO,
## SSIL, SSR, SDFGI and volumetric fog. Kit paving is swapped for scanned granite tiles.
var _look_applied := false
## SDFGI replaces the ambient term with traced bounce light. Sealed rooms underground have almost
## nothing to bounce (measured 4/255 mean in the Counterweight Hall), so below ground GI is
## switched off, the zone ambient carries the room, and it is lifted by UNDERGROUND_AMBIENT_3D.
var _gi_outdoors := false
const UNDERGROUND_AMBIENT_3D := 2.6

func _apply_3d_look() -> void:
	if _look_applied:
		return
	_look_applied = true
	if world_env != null:
		world_env.tonemap_mode = Environment.TONE_MAPPER_ACES
		world_env.tonemap_exposure = 1.1
		world_env.glow_enabled = true
		world_env.glow_intensity = 0.6
		world_env.glow_bloom = 0.05
		var forward := RenderingServer.get_current_rendering_method() == "forward_plus"
		if GoldenLook.on():
			GoldenLook.grade(world_env)
			_apply_quality()
		elif forward:
			world_env.ssao_enabled = true
			world_env.ssao_radius = 1.6
			world_env.ssao_intensity = 2.2
			world_env.ssil_enabled = true
			world_env.ssr_enabled = true
			world_env.sdfgi_enabled = true
			_gi_outdoors = true
			world_env.sdfgi_use_occlusion = true
			world_env.volumetric_fog_enabled = true
			world_env.volumetric_fog_density = 0.012
			world_env.volumetric_fog_albedo = Color("#9aa8c0")
		print("PRESENT_3D method=", RenderingServer.get_current_rendering_method(), " forward_fx=", forward)
	if kit != null and not OS.get_cmdline_user_args().has("--no-reskin"):
		var env_node := world_root.get_node_or_null("LastSanctuaryEnvironment")
		print("SCAN_RESKIN ", ScanReskin.apply(kit.mats, env_node))
	print("SURFACE_DETAIL ", load("res://scripts/world/surface_detail.gd").apply(world_root))

## Graphics preset (Low / Medium / High), also from the pause menu.
func _apply_quality() -> void:
	if world_env == null or not GoldenLook.on():
		return
	_gi_outdoors = GoldenLook.apply(world_env, moonlight, world_root.get_viewport(), get_tree())
	if _forest_shadows and moonlight != null:
		_sanct_shadow = [moonlight.directional_shadow_mode, moonlight.directional_shadow_max_distance]
		moonlight.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		moonlight.directional_shadow_max_distance = VARETH_SHADOW_DISTANCE
	print("QUALITY ", GoldenLook.LEVELS[GoldenLook.level()])

const UIStyle := preload("res://scripts/ui/ui_style.gd")
const UserSettings := preload("res://scripts/ui/user_settings.gd")
const Codex := preload("res://scripts/ui/codex.gd")
const Route := preload("res://scripts/ui/route.gd")
var _pause_pages: Array[Control] = []

func _build_pause_menu() -> void:
	UserSettings.ready_()
	super._build_pause_menu()
	pause_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	var panel := pause_layer.find_children("*", "PanelContainer", true, false)[0] as PanelContainer
	panel.add_theme_stylebox_override("panel", UIStyle.panel(0.95, 30.0))
	panel.custom_minimum_size = Vector2(860.0, 470.0)
	for c in panel.get_children():
		c.queue_free()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 36)
	panel.add_child(row)
	var menu := VBoxContainer.new()
	menu.custom_minimum_size.x = 230
	row.add_child(menu)
	menu.add_child(UIStyle.label("THE HOLLOW CROWN", 21, UIStyle.GOLD))
	menu.add_child(UIStyle.rule())
	var side := MarginContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(side)
	var controls := VBoxContainer.new()
	controls.add_theme_constant_override("separation", 12)
	controls.add_child(UIStyle.label("CONTROLS", 14, UIStyle.GOLD))
	_add_controls_list(controls)
	_pause_pages = [controls, UserSettings.page(_apply_quality)]
	for p in _pause_pages:
		side.add_child(p)
	_pause_pages[1].visible = false
	var turn := func(i: int) -> void:
		for q in 2:
			_pause_pages[q].visible = q == i
	for e in [["Resume", _resume_game], ["Journal", func(): _from_pause(_open_journal)], ["Map", func(): _from_pause(open_map)], ["Save", func(): _from_pause(func(): save_now("Saved."))],
			["Settings", func(): turn.call(1)], ["Controls", func(): turn.call(0)], ["Return to title", func(): _to_title()]]:
		var b := UIStyle.button(e[0], e[1], 19, 220)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		menu.add_child(b)

func _from_pause(then: Callable) -> void:
	_resume_game()
	then.call()

## Leaving for the title keeps what was done since the last rest, unless a fight is on.
func _to_title() -> void:
	save_now("")
	_return_to_title()

func _add_controls_list(column: VBoxContainer) -> void:
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 3)
	for h in [["WASD", "Move"], ["Space", "Jump"], ["C", "Shadow Step"], ["F", "Interact / execute"], ["LMB", "Light attack"], ["RMB", "Heavy (hold: charge)"],
			["Q", "Guard / parry"], ["Q+LMB", "Severing Wave"], ["Q+RMB", "Shadow Burst"], ["Q+E", "Umbral Grasp"], ["V", "Hollow Release"], ["MMB", "Lock on"], ["K", "Skills"], ["H", "Ember draught"], ["T", "Arcane Missiles"], ["G", "Sword Boomerang"], ["B", "Blink Strike"], ["Y", "Whirlwind"], ["E", "Blade Storm"], ["R", "Energy Wave"], ["X", "Gravity Crush"], ["Z", "Void Orb"], ["Q+R", "Ember Edge"], ["Q+X", "Undertow"], ["Space / C", "In water: up / down"], ["Q+Z", "Echo"], ["Q+V", "Sever"], ["N", "Goal marker"], ["J", "Journal"], ["M", "Map and travel"], ["F5", "Save"], ["Wheel", "Zoom"]]:
		for i in 2:
			var l := Label.new()
			l.text = h[i]
			l.add_theme_font_override("font", HudScript.font())
			l.add_theme_font_size_override("font_size", 15)
			l.add_theme_color_override("font_color", Color("#dcb566") if i == 0 else Color("#cfc5b2"))
			grid.add_child(l)
	column.add_child(grid)

func _ready() -> void:
	preload("res://scripts/character/life.gd").game = self
	RenderingServer.global_shader_parameter_set("overhaul", 1.0 if GoldenLook.on() else 0.0)
	super._ready()
	if GoldenLook.on() and kael_model == null:
		var look := KaelLook.new()
		look.name = "KaelLook"
		add_child(look)
		look.setup(self)
	_dress_varynth.call_deferred()
	_build_region_ui()
	_define_encounters()
	Quests.reward_xp.connect(func(amount, source): grant_xp(amount, source))
	Quests.quest_started.connect(func(qid): _quest_toast(qid, "NEW QUEST"))
	Quests.quest_advanced.connect(func(qid, _i): _quest_toast(qid, "QUEST UPDATED"))
	Quests.quest_completed.connect(func(qid): _quest_toast(qid, "QUEST COMPLETE"))
	GameState.inventory_changed.connect(_on_inventory_changed)
	var loaded := false
	if GameState.continue_requested:
		GameState.continue_requested = false
		loaded = _apply_loaded_state()
	if not loaded:
		var start := kit.seat(START_POS, 1.2)
		_place_player(start, START_YAW)
		if GameState.checkpoint.is_empty():
			GameState.checkpoint = {"pos": [start.x, start.y, start.z], "yaw": START_YAW, "label": "The Broken Approach"}
		_sync_stats_from_state()
	Quests.evaluate()
	_setup_combat()
	open_eyes(0.7)
	if not loaded:
		hud.hints_t = 22.0
	message_label.text = ""   # the base scene's prototype control string
	if HudScript.dev_allowed():
		_show_message("WASD MOVE | SPACE JUMP | C SHADOW STEP | LMB LIGHT | RMB HEAVY (HOLD: CHARGE) | Q GUARD/PARRY | MMB LOCK-ON | V HOLLOW RELEASE | K SKILLS | F INTERACT/EXECUTE | T ARCANE | G BOOMERANG | E STORM | R WAVE | X GRAVITY | Z VOID | F5 SAVE")
	show_title_card("THE BROKEN APPROACH" if not loaded else String(GameState.checkpoint.get("label", "THE LAST SANCTUARY")).to_upper())
	if not loaded:
		_play_opening.call_deferred()

## The first of a place is never seen half made: it comes up out of the dark.
func open_eyes(after: float) -> void:
	if fade_rect == null:
		return
	fade_rect.color.a = 1.0
	var tw := create_tween()
	tw.tween_interval(after)
	tw.tween_property(fade_rect, "color:a", 0.0, 0.8)

func _setup_combat() -> void:
	combat = KaelCombat.new()
	combat.setup(self)
	_build_gate_yard.call_deferred()
	combat_dir = CombatDirector.new()
	combat_dir.setup(self)
	var Ahead := preload("res://scripts/world/ahead.gd")      # whoever waits further on is loaded before he gets there
	if Ahead.on():
		ahead = Ahead.new()
		ahead.setup(self)
		add_child(ahead)
	add_child(combat_dir)
	if far != null:      # a game continued in a far land opened it before there was anybody to tell
		combat_dir.enter_far(far.squads())
	combat_hud = CombatHUD.new()
	combat_hud.setup(self)
	add_child(combat_hud)
	if Story.on(self):
		story = Story.new()
		add_child(story)
		story.setup(self)
	if Score.on() and (cinematics_enabled() or OS.get_cmdline_user_args().has("--music")):
		score = Score.make(self, self)
		if Ear.on():
			ear = Ear.new()
			ear.name = "Ear"
			add_child(ear)
			ear.setup(self)
	if is_instance_valid(player):
		player.collision_mask |= 4   # Kael collides with the squad foes (layer 4)

var story: Node = null           # scripts/story/story.gd, where the story is told
var subs = null                  # scripts/ui/subtitle.gd
const Story := preload("res://scripts/story/story.gd")
const Score := preload("res://scripts/audio/score.gd")
var score: Node = null           # the music
const Ear := preload("res://scripts/audio/ear.gd")
var ear: Node = null             # the air of the place, and his feet
## Which of the seven lands this is.
func land_of(p: Vector3) -> String:
	if far != null and p.z > 600.0:
		return far_of(p)
	var there := region_for(p)
	return "vareth" if there != null and there == vareth else "aetherion" if there != null and there == aetherion else "sanctuary"

func _play_opening() -> void:
	await get_tree().create_timer(0.6).timeout
	if is_instance_valid(player):
		play_story("opening")

## Cold dawn rim (art bible): the moon stays the cold key; a low warm light from the east rakes
## the ruins so faces separate by hue, and a dark teal-to-rose horizon backs the skyline.
## Debug: what the camera probe starts inside of, and what its sweep hits first.
func debug_camera_probe() -> String:
	var space := _get_direct_space_state()
	if space == null:
		return "no-space"
	var focus := player.global_position + Vector3.UP * CAMERA_PIVOT_HEIGHT
	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = _cam_probe
	params.transform = Transform3D(Basis.IDENTITY, focus)
	params.collision_mask = 1 | 2
	params.exclude = [player.get_rid()]
	var inside := []
	for h in space.intersect_shape(params, 8):
		inside.append(String(h["collider"].get_path()).get_slice("/", -1) + "<" + String(h["collider"].get_parent().name) + ">")
	var cb := Basis.from_euler(Vector3(-camera_pitch, camera_yaw, 0.0))
	var q := PhysicsRayQueryParameters3D.create(focus, focus + cb * Vector3(CAMERA_SHOULDER, CAMERA_LIFT, camera_distance), 1 | 2, [player.get_rid()])
	var hit := space.intersect_ray(q)
	var hs := "none" if hit.is_empty() else String(hit["collider"].name) + "<" + String(hit["collider"].get_parent().name) + "> at " + str(hit["position"])
	return "inside=" + str(inside) + " ray=" + hs

## Camera target for a pivot and view angles, terrain-clamped BEFORE the sweep so the clamp can
## never lift the camera into an overhang or a ceiling after collision was checked.
func _cam_extra_distance() -> float:
	return combat.extra_distance() if combat != null else 0.0

var clear_view = preload("res://scripts/combat/clear_view.gd").new()
const CamRig := preload("res://scripts/world/sanctuary/cam_rig.gd")
var rig = null if CamRig.off() else CamRig.new()      # the weight of the lens

func _floater_spot(world: Vector3, text: String) -> Array:
	if combat == null or combat.huge < 0.4 or combat.giant.prof.is_empty() or not is_instance_valid(enemy):
		return [world, 1.0]
	var right := camera.global_basis.x
	if Vector2(world.x - enemy.global_position.x, world.z - enemy.global_position.z).length() < 1.2:      # off its body, beside the shoulder
		var tall: float = combat.giant.head.y - (enemy.global_position.y - 1.15)
		return [Vector3(enemy.global_position.x, enemy.global_position.y - 1.15 + minf(tall * 0.62, 4.0), enemy.global_position.z) + right * (0.7 + tall * 0.26), 0.78]
	if text.is_valid_int() and Vector2(world.x - player.global_position.x, world.z - player.global_position.z).length() < 0.5:
		return [world - right * 0.8 + Vector3.DOWN * 0.7, 0.8]
	return [world, 0.9]

func _cam_target(pivot: Vector3, pitch: float, yaw: float) -> Vector3:
	var b := Basis.from_euler(Vector3(-pitch, yaw, 0.0))
	var d := pivot + b * Vector3(cam_shoulder, CAMERA_LIFT, camera_distance + _cam_extra_distance())
	if combat != null and combat.huge > 0.01 and not combat.giant.prof.is_empty():
		# A boss: the lens keeps the height its framing asks for, whatever way it is tilted; the mouse still carries it over and under.
		var fl := Basis(Vector3.UP, yaw)
		var tilt: float = clampf(pitch - combat.giant.pitch, -1.2, 1.2)
		var l: float = combat.giant.dist + _cam_extra_distance() - (combat.giant.dist - camera_distance) * combat.huge
		var e: Vector3 = player.global_position + fl * Vector3(cam_shoulder, 0.0, cos(tilt) * l) + Vector3.UP * (combat.giant.eye - 0.9 + sin(tilt) * l)
		d = d.lerp(e, combat.huge)
	if hf != null and player.global_position.y > hf.height_at(player.global_position.x, player.global_position.z) - 3.0:
		# Only a small lift over a slope: a big one means a cliff (a gorge wall) is behind, and the
		# sweep against the terrain collider handles that; lifting would put the camera on the cliff top.
		var lift: float = hf.height_at(d.x, d.z) + 0.45 - d.y
		if lift > 0.0 and lift < 1.6:
			d.y += lift
	return d

## How far the camera sphere can travel from `pivot` toward `target` (metres), with a margin.
## Never returns more than the free distance: the old 0.5 m floor pushed the camera through walls
## that were closer than that.
func _cam_sweep(space: PhysicsDirectSpaceState3D, pivot: Vector3, target: Vector3, exclude: Array[RID]) -> float:
	var full := (target - pivot).length()
	if space == null or full < 0.001:
		return full
	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = _cam_shape
	params.transform = Transform3D(Basis.IDENTITY, pivot)
	params.motion = target - pivot
	params.collision_mask = 1 | 2 | 8
	params.exclude = exclude
	var frac := space.cast_motion(params)
	if frac.size() < 2 or frac[0] >= 1.0:
		return full
	return maxf(0.0, full * float(frac[0]) - 0.08)

func _cam_overlaps(space: PhysicsDirectSpaceState3D, p: Vector3, exclude: Array[RID]) -> bool:
	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = _cam_probe
	params.transform = Transform3D(Basis.IDENTITY, p)
	params.collision_mask = 1 | 2 | 8
	params.exclude = exclude
	return not space.intersect_shape(params, 1).is_empty()

## The lens itself, not the room it likes to have about it: inside this it would see through a wall.
func _cam_inside(space: PhysicsDirectSpaceState3D, p: Vector3, exclude: Array[RID]) -> bool:
	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = _cam_lens
	params.transform = Transform3D(Basis.IDENTITY, p)
	params.collision_mask = 1 | 2 | 8
	params.exclude = exclude
	return not space.intersect_shape(params, 1).is_empty()

var _cam_lens := _make_cam_probe(0.14)
var _cam_thread := _make_cam_probe(0.05)
## A sweep takes no notice of what it touches where it begins. With his head against a shelf the lens went straight
## through the shelf: so close to something it feels its way with a smaller ball.
var _cam_shape: SphereShape3D = _cam_probe
func _cam_fit(space: PhysicsDirectSpaceState3D, p: Vector3, exclude: Array[RID]) -> void:
	_cam_shape = _cam_probe
	if space == null or not _cam_overlaps(space, p, exclude):
		return
	_cam_shape = _cam_lens if not _cam_inside(space, p, exclude) else _cam_thread

static func _make_cam_probe(r := 0.3) -> SphereShape3D:
	var sp := SphereShape3D.new()
	sp.radius = r
	return sp

var snowfall: CPUParticles3D

## Wind-driven snow around the camera, outdoors only. Flakes are sized to cover about a glyph
## cell at mid distance so they read as drifting points, and few enough not to fizz the grid.
func _build_snowfall() -> void:
	snowfall = CPUParticles3D.new()
	snowfall.name = "Snowfall"
	snowfall.amount = 220
	snowfall.lifetime = 5.0
	snowfall.preprocess = 5.0
	snowfall.local_coords = false
	snowfall.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	snowfall.emission_box_extents = Vector3(18.0, 1.0, 18.0)
	snowfall.direction = Vector3(0.45, -1.0, 0.15)
	snowfall.spread = 12.0
	snowfall.gravity = Vector3(0.6, -0.4, 0.2)
	snowfall.initial_velocity_min = 1.6
	snowfall.initial_velocity_max = 2.6
	snowfall.scale_amount_min = 0.7
	snowfall.scale_amount_max = 1.3
	var qm := QuadMesh.new()
	qm.size = Vector2(0.13, 0.13)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_color = Color("#e6eef8")
	# Round soft flakes (a bare quad is a white square), faded out right at the lens so a passing
	# flake never fills the screen.
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 1))
	gr.set_color(1, Color(1, 1, 1, 0))      # before add_point: it shifts the indices
	gr.add_point(0.45, Color(1, 1, 1, 0.8))
	var dot := GradientTexture2D.new()
	dot.gradient = gr
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(1.0, 0.5)
	dot.width = 32
	dot.height = 32
	mat.albedo_texture = dot
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	mat.distance_fade_min_distance = 0.8
	mat.distance_fade_max_distance = 2.6
	qm.material = mat
	snowfall.mesh = qm
	world_root.add_child(snowfall)

func _update_snowfall() -> void:
	if snowfall == null or not is_instance_valid(camera):
		return
	snowfall.global_position = camera.global_position + Vector3(0.0, 9.0, 0.0) - camera.global_transform.basis.z * 6.0
	snowfall.emitting = not GameState.has_flag("echo.hers") and underground_mix < 0.5 and vareth_mix < 0.5 and aeth_mix < 0.5 and (not GoldenLook.on() or camera.global_position.z < GoldenLook.SNOW_EDGE - 4.0)
	snowfall.visible = vareth_mix < 0.9

const SKY_FILL_ENERGY := 0.6
var sky_fill: DirectionalLight3D

func _build_sanctuary_sky_and_rim() -> void:
	# Cold sky fill from opposite the moon: faces turned away keep a readable value instead of
	# falling to void. No shadows; it only lifts the dark side.
	sky_fill = DirectionalLight3D.new()
	sky_fill.name = "SkyFill"
	sky_fill.light_color = Color("#8aa0c0")
	sky_fill.light_energy = SKY_FILL_ENERGY
	sky_fill.shadow_enabled = false
	sky_fill.rotation = Vector3(-0.55, (moonlight.rotation.y if moonlight != null else 0.0) + PI, 0.0)
	world_root.add_child(sky_fill)
	if moonlight != null:
		moonlight.light_color = Color("#b8cbe8")
		_moon_rot = moonlight.rotation
		if GoldenLook.on():
			moonlight.light_color = GoldenLook.SUN_COL
			_moon_rot = Vector3(deg_to_rad(GoldenLook.SUN_ROT.x), deg_to_rad(GoldenLook.SUN_ROT.y), 0.0)
			moonlight.rotation = _moon_rot
			base_moon = GoldenLook.SUN_ENERGY
			sky_fill.rotation = Vector3(-0.7, _moon_rot.y + PI, 0.0)
	var rim := DirectionalLight3D.new()
	rim.name = "DawnRim"
	rim.rotation_degrees = Vector3(-12.0, 105.0, 0.0)   # from the east, low
	rim.light_color = Color("#ffd2b0")
	rim.light_energy = 0.4
	rim.shadow_enabled = false
	world_root.add_child(rim)
	dawn_rim = rim
	if world_env != null:
		var sky := Sky.new()
		var sm := ProceduralSkyMaterial.new()
		sm.sky_top_color = Color("#04060b")
		sm.sky_horizon_color = Color("#2a3a48")
		sm.sky_curve = 0.18
		sm.ground_horizon_color = Color("#241c22")
		sm.ground_bottom_color = Color("#030305")
		sm.sun_angle_max = 0.0
		sky.sky_material = sm
		_sky_mat = sm
		if GoldenLook.on():
			_gold_sky = GoldenLook.sky()
			GoldenLook.blend_sky(_gold_sky, 0.0)
			sky.sky_material = _gold_sky
		world_env.sky = sky
		world_env.background_mode = Environment.BG_SKY
		world_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		world_env.ambient_light_color = Color("#2e3648")
		world_env.fog_light_color = Color("#2a3240")
		# Shadowed faces outdoors kept collapsing to blank cells; a higher cold floor keeps form.
		base_ambient = maxf(base_ambient, 0.42)
		world_env.ambient_light_energy = base_ambient

func _build_world() -> void:
	super._build_world()
	for child in world_root.get_children():
		if child is DirectionalLight3D:
			moonlight = child
		elif child is WorldEnvironment:
			world_env = (child as WorldEnvironment).environment
	if moonlight != null:
		base_moon = moonlight.light_energy
	if world_env != null:
		base_ambient = world_env.ambient_light_energy
		world_env.fog_density = 0.006
	_build_sanctuary_sky_and_rim()
	_build_snowfall()
	call_deferred("_apply_3d_look")
	region = Region.new()
	region.name = "LastSanctuaryRegion"
	region.game = self
	region.kit = kit
	world_root.add_child(region)
	# Megascans set dressing (no collision; see megascans_dressing.gd). --no-dressing turns it off.
	var dressing := MegascansDressing.new()
	dressing.name = "MegascansDressing"
	var env_node := world_root.get_node_or_null("LastSanctuaryEnvironment")
	dressing.setup(region, env_node.get("terrain_root") if env_node != null else null, Region.CLEAR_ZONES)
	world_root.add_child(dressing)
	_sanctuary_nodes = [region, dressing, env_node]
	# Vareth: the next region, physically west of the Ancient Way (--no-vareth skips it).
	if not OS.get_cmdline_user_args().has("--no-vareth"):
		var t0 := Time.get_ticks_msec()
		vareth = VarethRegion.new()
		vareth.name = "VarethRegion"
		vareth.prepare(self, Kit)
		world_root.add_child(vareth)
		hf = WorldHeight.new(hf, vareth.terrain)
		print("VARETH_BUILD ms=", Time.get_ticks_msec() - t0)
	if AetherionRegion.wanted():
		var t1 := Time.get_ticks_msec()
		aetherion = AetherionRegion.new()
		aetherion.name = "AetherionRegion"
		aetherion.prepare(self, Kit)
		if not (hf is WorldHeight):
			hf = WorldHeight.new(hf, null)
		hf.aetherion = aetherion.terrain
		world_root.add_child(aetherion)
		print("AETHERION_BUILD ms=", Time.get_ticks_msec() - t1)
	sfx_player = AudioStreamPlayer.new()
	sfx_player.volume_db = -6.0
	add_child(sfx_player)

## The prototype's entrance path was a line of near-black 2 m slabs on dark kerb cubes ("fix this
## blocky road"). Here it is a worn flagstone road in the scanned paving stone: two or three
## irregular stones per course, gaps and missing stones, each seated on the terrain and barely
## proud of it. Same footprint and seed, so the entrance and combat layout are unchanged.
func _build_courtyard_ground_dressing() -> void:
	if kit == null or hf == null:
		super._build_courtyard_ground_dressing()
		return
	if CourtyardArt.on():
		return   # courtyard_art.gd lays the flagstones
	var pave: Material = kit.m("paving")
	var pave_b: Material = kit.m("granite_dark")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var z := 14.0
	while z > -12.5:
		var depth := rng.randf_range(0.7, 1.1)
		var width := rng.randf_range(1.9, 2.4)
		var n := 2 if rng.randf() < 0.5 else 3
		var x0 := _path_x(z) - width * 0.5
		for j in range(n):
			if rng.randf() < 0.12:
				continue   # a missing stone
			var w := width / float(n) - 0.07
			var cx := x0 + (float(j) + 0.5) * width / float(n) + rng.randf_range(-0.04, 0.04)
			var cz := z + rng.randf_range(-0.05, 0.05)
			var size := Vector3(w * rng.randf_range(0.86, 1.0), 0.09, depth * rng.randf_range(0.8, 1.0))
			var gy: float = minf(hf.height_at(cx - w * 0.4, cz), hf.height_at(cx + w * 0.4, cz))
			var mi := _add_box(world_root, size, Vector3(cx, gy + 0.005, cz), pave if rng.randf() < 0.9 else pave_b, false, rng.randf_range(-0.09, 0.09))
			mi.rotation.x = rng.randf_range(-0.03, 0.03)
			mi.rotation.z = rng.randf_range(-0.035, 0.035)
		z -= depth + 0.09
	# The broken kerb ring round the combat circle: worn stones, not dark plates.
	for ring in range(10):
		if ring % 4 == 3:
			continue
		var a := TAU * float(ring) / 10.0
		var p := Vector3(3.0 + cos(a) * 4.6, 0.0, -5.0 + sin(a) * 4.6)
		p.y = hf.height_at(p.x, p.z) + 0.02
		_add_box(world_root, Vector3(0.95, 0.12, 0.42), p, pave_b, false, -a)

## Kerb stones along the path: same layout as the prototype, but seated on the ground in the
## scanned granite instead of dark cubes floating at y = 0.08.
func _build_fireflies() -> void:
	if not CourtyardArt.on():
		super._build_fireflies()   # night motes; the golden courtyard has drifting leaves

func _build_crystals() -> void:
	if not CourtyardArt.on():
		super._build_crystals()

func _build_path_dressing() -> void:
	var first := world_root.get_child_count()
	super._build_path_dressing()
	if CourtyardArt.on():
		for i in range(first, world_root.get_child_count()):
			for n in [world_root.get_child(i)] + world_root.get_child(i).get_children():
				if n is MeshInstance3D:
					(n as MeshInstance3D).material_override = CourtyardArt.mat("hc_plain")
	if kit == null or hf == null:
		return
	var kerbs := world_root.get_node_or_null("PathKerbStones") as MultiMeshInstance3D
	if kerbs == null or kerbs.multimesh == null:
		return
	kerbs.material_override = kit.m("granite")
	kerbs.visible = not CourtyardArt.on()
	var mm := kerbs.multimesh
	for i in mm.instance_count:
		var t := mm.get_instance_transform(i)
		var flat := t.basis.scaled(Vector3(1.0, 0.6, 1.0))
		t.basis = flat
		t.origin.y = hf.height_at(t.origin.x, t.origin.z) + 0.02
		mm.set_instance_transform(i, t)

func _build_sanctuary_environment() -> void:
	var sanctuary := SANCTUARY_ENVIRONMENT_SCRIPT.new() as Node3D
	sanctuary.name = "LastSanctuaryEnvironment"
	sanctuary.set("clear_zones", Region.CLEAR_ZONES)
	sanctuary.set("material_tints", {
		"MAT_Env_Vegetation": {"albedo": Color("#7fa06a")},    # muted pine
		"MAT_Env_Grass": {"albedo": Color("#9aa86a")},
		"MAT_Env_Stone": {"albedo": Color("#c4b8a2")},         # bone granite
		"MAT_Cliff_Rock": {"albedo": Color("#6e7684"), "vertex_lift": true},   # slate (baked colours were near-black on steep faces)
		"MAT_Terrain_Ground": {"albedo": Color("#8a909c"), "rock_floor": Color("#7c8494")},    # sleet-grey ground: never the brightest thing in frame
		"MAT_Ice_Frozen": {"albedo": Color("#8fd0e0")},
	})
	world_root.add_child(sanctuary)
	hf = HeightField.new()
	var terrain_root: Node = sanctuary.get("terrain_root")
	if terrain_root != null:
		hf.build_from_scene(terrain_root)
	kit = Kit.new(hf)

## The base courtyard hall, lanterns and graves, without the old 50 m boundary wall: the courtyard
## now opens onto the whole valley, so the region's own walls and terrain define the edges.
func _build_architecture() -> void:
	var wall := _stone(Color("#3a4250"), 0.42, 0.62, 1.2)
	var wood := _mat(Color("#333138"), 0.9)
	var slate := _roof_material(Color("#2a313a"), Color("#4a5562"))
	var ridge := _mat(Color("#414a56"), 0.72)
	var window_glow := _mat(Color("#ffb060"), 0.5, 0.0, Color("#ff9a4a"), 0.8)
	var hall_z := -18.0
	var plinth_m: Material = CourtyardArt.mat("hc_plain") if CourtyardArt.on() else _stone(Color("#444d60"), 0.35, 0.25)
	var step_m: Material = CourtyardArt.mat("hc_plain") if CourtyardArt.on() else _stone(Color("#566078"), 0.25)
	_add_box(world_root, Vector3(18.0, 0.5, 10.0), Vector3(0.0, 0.25, hall_z), plinth_m)
	_add_box(world_root, Vector3(5.5, 0.22, 1.4), Vector3(0.0, 0.11, -12.4), step_m)
	_add_box(world_root, Vector3(5.0, 0.42, 1.0), Vector3(0.0, 0.21, -13.1), step_m)
	# The old roofed hall blocked the whole courtyard with a black roof. In its place: the roofless
	# Hall of Arrival, a ruined colonnade of Order columns under a standing pointed arch, so the
	# player's first view south runs through it to the monument and the Sentinel's ring.
	var M := preload("res://scripts/world/sanctuary/monuments.gd")
	if CourtyardArt.on():
		for side in [-1.0, 1.0]:
			CourtyardArt.hall_side(kit, world_root, side, hall_z)
		CourtyardArt.repaint(M.place(world_root, "arch", Vector3(0.0, 0.5, hall_z - 4.6), 0.0, 1.05))
		_add_cylinder(world_root, 0.42, 6.5, Vector3(-3.6, 0.9, hall_z + 1.2), CourtyardArt.mat("hc_plain"))
		(world_root.get_child(world_root.get_child_count() - 1) as Node3D).rotation_degrees = Vector3(0.0, 35.0, 90.0)
	elif M.available("column"):
		for side in [-1.0, 1.0]:
			for k_i in range(4):
				var cz := hall_z - 3.6 + k_i * 2.4
				var broken: bool = (side < 0.0 and k_i == 2) or (side > 0.0 and k_i == 0)
				var col: Node3D = M.place(world_root, "column", Vector3(side * 7.0, 0.5, cz), 0.0, 0.62 if not broken else 0.62)
				if broken and col != null:
					col.scale = Vector3(0.62, 0.32, 0.62)   # a snapped drum, top lost
			# Architrave fragments still bridging some pairs.
			_add_box(world_root, Vector3(0.9, 0.7, 5.6), Vector3(side * 7.0, 8.2, hall_z + 2.4), _stone(Color("#8a8478"), 0.3, 0.4))
		var gate: Node3D = M.place(world_root, "arch", Vector3(0.0, 0.5, hall_z - 4.6), 0.0, 1.05)
		if gate == null:
			_add_box(world_root, Vector3(16.0, 3.6, 0.6), Vector3(0.0, 2.3, hall_z - 4.4), wall)
		# A fallen column across the floor and scattered drums.
		_add_cylinder(world_root, 0.42, 6.5, Vector3(-3.6, 0.9, hall_z + 1.2), _stone(Color("#8a8478"), 0.3, 0.4))
		var fallen: Node3D = world_root.get_child(world_root.get_child_count() - 1)
		fallen.rotation_degrees = Vector3(0.0, 35.0, 90.0)
	else:
		_add_box(world_root, Vector3(16.0, 3.6, 0.6), Vector3(0.0, 2.3, hall_z - 4.4), wall)
	var hall_light := OmniLight3D.new()
	hall_light.light_color = Color("#ffb070")
	hall_light.light_energy = 0.6
	hall_light.omni_range = 9.0
	hall_light.position = Vector3(0.0, 3.0, hall_z + 1.0)
	world_root.add_child(hall_light)
	# (The courtyard's blocky lantern posts were removed at the user's request, 2026-12-20.)
	var graves: Array[Vector4] = [
		Vector4(-6.0, 4.0, 0.3, 1.0), Vector4(-7.6, 2.6, -0.2, 0.8), Vector4(-5.3, 1.4, 0.15, 1.15),
		Vector4(-8.4, 5.4, 0.4, 0.7), Vector4(8.0, 6.0, -0.3, 0.95), Vector4(9.4, 4.4, 0.2, 0.75),
		Vector4(-9.5, -9.5, 0.1, 1.0), Vector4(-7.2, -10.4, -0.25, 0.85),
	]
	if CourtyardArt.on():
		graves.clear()   # courtyard_art.gd carves its own
	for g in graves:
		_build_gravestone(Vector3(g.x, 0.0, g.y), g.z, g.w)

## The enemy slot is filled by the encounter director, not at world build.
func _build_enemy() -> void:
	if current_encounter.is_empty():
		enemy = null
		enemy_dead = true
		enemy_respawn_timer = 1.0e9
		return
	var def: Dictionary = encounters[current_encounter]
	match String(def["kind"]):
		"sentinel":
			super._build_enemy()
			_dress_sentinel_samurai()
		_:
			_build_variant_enemy(def)

const SENTINEL_BODY := "res://assets/megascans/characters/death_samurai.glb"

## The Corrupted Sentinel wears the scanned samurai armour (Fab "Death Samurai Character",
## static mesh, no rig): a hollow suit moved by corruption. The fight code only leans
## enemy_visual as a whole (wind-up / strike / recover), so the primitive body is hidden and the
## armour rides the same node. Violet eyes keep the corruption readable at a distance.
var sentinel_boss = null

func _dress_sentinel_samurai() -> void:
	if not ResourceLoader.exists(SENTINEL_BODY) or not is_instance_valid(enemy_visual) or OS.get_cmdline_user_args().has("--no-samurai"):
		return
	for c in enemy_visual.get_children():
		if c is MeshInstance3D:
			(c as MeshInstance3D).visible = false
	# Rigged boss body (tools/blender/rig_samurai.py); the static armour below is the fallback.
	if sentinel_boss != null:
		sentinel_boss.free_fx()
	sentinel_boss = SentinelBoss.new()
	if sentinel_boss.setup(self, enemy_visual):
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--boss-pose="):
				sentinel_boss.debug_pose = a.substr(12)
		return
	sentinel_boss = null
	var body := (load(SENTINEL_BODY) as PackedScene).instantiate() as Node3D
	body.name = "SamuraiArmour"
	var h := 0.0
	for m in body.find_children("*", "MeshInstance3D", true, false):
		h = maxf(h, (m as MeshInstance3D).get_aabb().end.y)
	var sc := 2.35 / maxf(h, 0.1)          # a head taller than Kael
	body.scale = Vector3.ONE * sc
	body.position = Vector3(0.0, -1.15, 0.0)   # capsule bottom
	body.rotation_degrees.y = 180.0             # glTF faces +Z; the Sentinel faces -Z
	enemy_visual.add_child(body)
	var crack := _mat(Color("#c050ff"), 0.2, 0.0, Color("#c050ff"), 3.0)
	for side in [-1.0, 1.0]:
		var eye := _part(enemy_visual, SphereMesh.new(), crack, Vector3(side * 0.06, 1.0, -0.2))
		(eye.mesh as SphereMesh).radius = 0.035
		(eye.mesh as SphereMesh).height = 0.07

func _build_variant_enemy(def: Dictionary) -> void:
	enemy = CharacterBody3D.new()
	enemy.name = String(def["name"]).capitalize()
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.5
	capsule.height = 2.3
	collision.shape = capsule
	enemy.add_child(collision)
	enemy_visual = Node3D.new()
	enemy.add_child(enemy_visual)
	var kind := String(def["kind"])
	enemy_model = null
	enemy_model_state = -1
	if BOSSES.has(kind):
		world_root.add_child(enemy)
		boss_ctl = BOSSES[kind].new()
		if not boss_ctl.setup(self, enemy_visual):
			boss_ctl = null
		return
	if VarethFoe.handles(kind) or kind == "monarch":
		_build_vareth_enemy(def, kind)
		return
	# Blender-built rigged models (tools/blender); the primitive figures below are the fallback.
	if kind in ["ilyra", "oathbroken", "shade"]:
		enemy_stone_mat = _mat(Color("#8a7a5a"), 0.5, 0.6, Color("#c9a24f"), 0.3) if kind == "ilyra" else _mat(Color("#20182c"), 0.7, 0.1, Color("#6a2cb0"), 0.35)
		enemy_model = CharacterModel.spawn(enemy_visual, kind, Vector3(0.0, -1.15, 0.0), 1.0)
	if enemy_model != null:
		pass
	elif kind == "ilyra":
		enemy_stone_mat = _mat(Color("#8a7a5a"), 0.5, 0.6, Color("#c9a24f"), 0.3)
		var bronze := _mat(Color("#b08a48"), 0.4, 0.8)
		var torso := _part(enemy_visual, CylinderMesh.new(), enemy_stone_mat, Vector3(0.0, 0.1, 0.0))
		(torso.mesh as CylinderMesh).top_radius = 0.42
		(torso.mesh as CylinderMesh).bottom_radius = 0.7
		(torso.mesh as CylinderMesh).height = 2.0
		var head := _part(enemy_visual, SphereMesh.new(), bronze, Vector3(0.0, 1.35, 0.0))
		(head.mesh as SphereMesh).radius = 0.26
		(head.mesh as SphereMesh).height = 0.6
		var halo := _part(enemy_visual, TorusMesh.new(), _mat(Color("#ffd27a"), 0.3, 0.0, Color("#ffc65a"), 1.8), Vector3(0.0, 1.4, 0.35))
		(halo.mesh as TorusMesh).inner_radius = 0.55
		(halo.mesh as TorusMesh).outer_radius = 0.68
		halo.rotation_degrees.x = 90.0
		for side in [-1.0, 1.0]:
			var arm := _part(enemy_visual, CylinderMesh.new(), bronze, Vector3(side * 0.62, 0.35, -0.15))
			(arm.mesh as CylinderMesh).top_radius = 0.13
			(arm.mesh as CylinderMesh).bottom_radius = 0.16
			(arm.mesh as CylinderMesh).height = 1.2
		var staff := _part(enemy_visual, BoxMesh.new(), bronze, Vector3(0.62, 0.3, -0.55))
		(staff.mesh as BoxMesh).size = Vector3(0.12, 2.6, 0.12)
	else:
		# Scavenger shade / Oath-Broken: a hooded, hunched spectre with a visible blade arm.
		var big := kind == "oathbroken"
		enemy_stone_mat = _mat(Color("#20182c"), 0.7, 0.1, Color("#6a2cb0"), 0.35)
		var cloth := _mat(Color("#141019"), 0.95)
		var eye := _mat(Color("#d070ff"), 0.2, 0.0, Color("#d070ff"), 3.0)
		var blade := _mat(Color("#b8c0d0"), 0.3, 0.8, Color("#8a60c0"), 0.4)
		var s := 1.25 if big else 1.0
		var robe := _part(enemy_visual, CylinderMesh.new(), cloth, Vector3(0.0, -0.1 * s, 0.0))
		(robe.mesh as CylinderMesh).top_radius = 0.28 * s
		(robe.mesh as CylinderMesh).bottom_radius = 0.75 * s
		(robe.mesh as CylinderMesh).height = 1.7 * s
		var chest := _part(enemy_visual, SphereMesh.new(), enemy_stone_mat, Vector3(0.0, 0.7 * s, -0.05))
		(chest.mesh as SphereMesh).radius = 0.42 * s
		(chest.mesh as SphereMesh).height = 0.7 * s
		var hood := _part(enemy_visual, PrismMesh.new(), cloth, Vector3(0.0, 1.2 * s, -0.12))
		(hood.mesh as PrismMesh).size = Vector3(0.62 * s, 0.75 * s, 0.6 * s)
		for side in [-1.0, 1.0]:
			var e := _part(enemy_visual, SphereMesh.new(), eye, Vector3(side * 0.1 * s, 1.08 * s, -0.38 * s))
			(e.mesh as SphereMesh).radius = 0.05 * s
			(e.mesh as SphereMesh).height = 0.1 * s
		var arm_blade := _part(enemy_visual, BoxMesh.new(), blade, Vector3(0.55 * s, 0.35 * s, -0.45 * s))
		(arm_blade.mesh as BoxMesh).size = Vector3(0.1, 0.12, 1.5 * s)
		arm_blade.rotation_degrees.x = -25.0
		if big:
			for side in [-1.0, 1.0]:
				var horn := _part(enemy_visual, PrismMesh.new(), _mat(Color("#8f8aa0"), 0.7), Vector3(side * 0.3, 1.75, -0.1))
				(horn.mesh as PrismMesh).size = Vector3(0.14, 0.6, 0.14)
				horn.rotation_degrees.z = -side * 28.0
	var glow := OmniLight3D.new()
	glow.light_color = Color("#ffcf7a") if kind == "ilyra" else Color("#8a5cc0")
	glow.light_energy = 0.5
	glow.omni_range = 3.5
	glow.position = Vector3(0.0, 1.0, -0.4)
	enemy.add_child(glow)
	world_root.add_child(enemy)

# ------------------------------------------------------------------------------------------------
# UI
# ------------------------------------------------------------------------------------------------
## The prototype readouts stay built (tools read them) but only developers see them.
var hud
func _show_dev_hud(on: bool) -> void:
	for c in get_children():
		if c is ColorRect and (c as ColorRect).size == Vector2(300.0, 116.0):
			c.visible = on
	for c in [hud_label, health_bar, enemy_health_bar, xp_bar, corruption_bar, cooldown_label]:
		if is_instance_valid(c):
			(c as CanvasItem).visible = on
			(c as CanvasItem).modulate.a = 1.0 if on else 0.0
	prompt_label.visible = false
	quest_label.visible = false
	title_card.visible = false

## Action names and damage numbers were test output; the fight itself shows them now.
## The first prototype's level-up column and hit flash are replaced by the combat system's own light.
func _fx_spawn(key: String, origin: Vector3, target: Vector3 = Vector3.INF, options: Dictionary = {}) -> Dictionary:
	if combat != null and key == "levelup":
		combat.fx.ring(origin, 2.4, Color(1.0, 0.82, 0.45, 0.8), 0.7)
		if preload("res://scripts/combat/feel.gd").off():      # gold ribbons round him belong to the old look
			combat.fx.ribbons(origin + Vector3.UP, Color("#ffcf7a"), 1.2, 0.9)
		combat.aura(Color("#ffcf7a"), 1.2, 0.8)
		return {}
	if combat != null and key == "hitflash":
		return {}
	if _aim_foe != null and key in ["arcane", "boomerang", "wave", "storm", "gravity", "void"]:
		options = options.duplicate()
		options["foe"] = _aim_foe
		options["homing"] = false      # _fx_logic keeps it on him
		if key in ["wave", "void"] and not preload("res://scripts/combat/ranged_art.gd").off():
			options["t"] = 0.3         # the old wind-up was half a second of nothing
	return super._fx_spawn(key, origin, target, options)

## Whom the power now being cast is for (kael_combat.aim_foe). It follows him until it lands.
var _aim_foe = null
func _cast_at(what: Callable) -> void:
	_aim_foe = combat.aim_foe() if combat != null else null
	var before := fx_instances.size()
	what.call()
	var body := {"boomerang": "cast_throw", "wave": "cast_rend", "storm": "cast_call", "gravity": "cast_call", "arcane": "cast_hand", "void": "cast_hand"}
	if combat != null and fx_instances.size() > before and body.has(fx_instances[-1]["key"]) and not preload("res://scripts/combat/ranged_art.gd").off():
		combat._start(body[fx_instances[-1]["key"]])      # he throws it with his whole body, at the one it is for
		if _aim_foe != null:
			combat.atk_face = combat._flat(_aim_foe.node().global_position - player.global_position).normalized()
			_face_direction(combat.atk_face, 0.0, true)
	_aim_foe = null

func _fx_logic(inst: Dictionary, frame: int, delta: float) -> void:
	var t = inst.get("foe")
	if t != null and t.alive() and not bool(inst["hit"]):
		var n: Node3D = t.node()
		var foot := _feet(n) if n == enemy else n.global_position + Vector3.DOWN * 0.85
		foot.y = lerpf(foot.y, _ground_y(), 1.0 if inst["kind"] == "wave" and absf(foot.y - _ground_y()) < 1.5 else 0.0)
		inst["target"] = (inst["target"] as Vector3).lerp(foot, 1.0 - exp(-delta * 14.0))
		if inst["kind"] in ["storm", "gravity"]:
			inst["origin"] = inst["target"]
	super._fx_logic(inst, frame, delta)

## A thrown power reaches the one it is for unless a wall is truly between them.
func _clip_projectile(from: Vector3, dir: Vector3, range_m: float) -> Dictionary:
	if _aim_foe == null:
		return super._clip_projectile(from, dir, range_m)
	var at: Vector3 = combat.aim_point(_aim_foe)
	var end := Vector3(at.x, from.y, at.z)
	var ex: Array = [player.get_rid()]
	if _aim_foe.node() is CollisionObject3D:
		ex.append((_aim_foe.node() as CollisionObject3D).get_rid())
	var wall: Dictionary = combat._los(player.global_position + Vector3.UP * 0.7, at, ex)
	if wall.is_empty() or (wall["position"] as Vector3).distance_to(at) < 2.6:
		return {"end": end, "normal": Vector3.ZERO, "point": end}
	return super._clip_projectile(from, dir, range_m)

func _show_message(value: String) -> void:
	if hud != null and not HudScript.dev_allowed():
		if value.contains(" HP") or value.contains("  -") or value.ends_with(" STRIKES") or SKILL_NAME.values().any(func(n) -> bool: return value.to_upper() == String(n).to_upper()) or value in ["COMBO FINISHER", "WHIRLWIND", "BLINK STRIKE", "ARCANE MISSILES", "BLADE STORM", "GRAVITY CRUSH", "VOID ORB", "SWORD BOOMERANG", "ENERGY WAVE", "SHADOW STEP"]:
			return
	super._show_message(value)

func _build_region_ui() -> void:
	corruption_bar = _make_hud_bar(Vector2(22.0, 118.0), Vector2(276.0, 4.0), Color("#9a4ad8"))
	corruption_bar.max_value = 100.0
	add_child(corruption_bar)
	prompt_label = Label.new()
	prompt_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	prompt_label.offset_left = -300.0
	prompt_label.offset_right = 300.0
	prompt_label.offset_top = -104.0
	prompt_label.offset_bottom = -78.0
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.add_theme_font_size_override("font_size", 15)
	prompt_label.add_theme_color_override("font_color", Color("#ffe2a8"))
	prompt_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	prompt_label.add_theme_constant_override("outline_size", 6)
	prompt_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(prompt_label)
	quest_label = RichTextLabel.new()
	quest_label.bbcode_enabled = true
	quest_label.fit_content = true
	quest_label.scroll_active = false
	quest_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	quest_label.offset_left = -390.0
	quest_label.offset_right = -18.0
	quest_label.offset_top = 16.0
	quest_label.offset_bottom = 140.0
	quest_label.add_theme_font_size_override("normal_font_size", 12)
	quest_label.add_theme_color_override("default_color", Color("#d9d0e2"))
	quest_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	quest_label.add_theme_constant_override("outline_size", 5)
	quest_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(quest_label)
	goal_marker = GoalMarker.new()
	goal_marker.name = "GoalMarker"
	goal_marker.game = self
	add_child(goal_marker)
	cinematic = Cinematic.new()
	cinematic.name = "Cinematic"
	cinematic.game = self
	add_child(cinematic)
	toast_box = VBoxContainer.new()
	# Notifications live in the bottom-right corner (they used to sit across the middle of the frame).
	toast_box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	toast_box.offset_left = -400.0
	toast_box.offset_right = -18.0
	toast_box.offset_top = -290.0
	toast_box.offset_bottom = -104.0
	toast_box.alignment = BoxContainer.ALIGNMENT_END
	toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(toast_box)
	title_card = Label.new()
	title_card.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	title_card.offset_left = -400.0
	title_card.offset_right = 400.0
	title_card.offset_top = 58.0
	title_card.offset_bottom = 96.0
	title_card.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_card.add_theme_font_size_override("font_size", 24)
	title_card.add_theme_color_override("font_color", Color("#e8dcc8"))
	title_card.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	title_card.add_theme_constant_override("outline_size", 8)
	title_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_card.modulate.a = 0.0
	add_child(title_card)
	hud = HudScript.new()
	hud.game = self
	add_child(hud)
	_show_dev_hud(HudScript.dev_allowed())
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.offset_top = -140.0      # above Kael's posture and Umbra (combat_hud.gd)
	message_label.offset_bottom = -112.0
	message_label.add_theme_font_override("font", HudScript.font())
	message_label.add_theme_font_size_override("font_size", 15)
	message_label.add_theme_color_override("font_color", Color("#e6dcc6"))
	message_label.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.04, 0.85))
	message_label.add_theme_constant_override("outline_size", 5)
	fade_rect = ColorRect.new()
	fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade_rect.color = Color(0.0, 0.0, 0.02, 0.0)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fade_rect)
	dialogue_ui = DialogueUI.new()
	dialogue_ui.game = self
	add_child(dialogue_ui)
	dialogue_ui.finished.connect(_on_dialogue_finished)
	journal_ui = JournalUI.new()
	journal_ui.game = self
	add_child(journal_ui)
	journal_ui.closed.connect(_on_ui_closed)
	skill_ui = SkillUI.new()
	skill_ui.game = self
	add_child(skill_ui)
	skill_ui.closed.connect(_on_ui_closed)
	map_ui = MapUI.new()
	map_ui.game = self
	add_child(map_ui)
	map_ui.closed.connect(_on_ui_closed)
	var vey := preload("res://scripts/world/vey.gd").new()
	vey.game = self
	if Story.on(self):      # the voice in the sword has these crossings now
		vey.free()
	else:
		add_child(vey)
	# Keep the pause menu on top of the new UI.
	move_child(pause_layer, get_child_count() - 1)

func ui_open() -> bool:
	if cinematic != null and cinematic.active and not cinematic.live:
		return true
	return (dialogue_ui != null and dialogue_ui.active) or (journal_ui != null and journal_ui.active) or (map_ui != null and map_ui.active) or (skill_ui != null and skill_ui.active)

func show_toast(text: String, color: Color = Color("#e8dcc8"), seconds: float = 4.0) -> void:
	if toast_box == null:
		return
	if story != null:
		var said: Array = story.recast(text)
		if said != [text]:
			for l in said:
				if not story.quote(l):
					show_toast(l, color, seconds)
			return
		if not current_encounter.is_empty() and story.quote(text):
			return
	for old in toast_box.get_children():
		if (old as Label).text == text and not old.is_queued_for_deletion():
			return   # already on screen
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(380.0, 0.0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.add_theme_font_override("font", HudScript.font())
	l.add_theme_font_size_override("font_size", 15)
	color = color.lerp(Color("#efe4cd"), 0.45)
	l.modulate.a = 0.95
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	l.add_theme_constant_override("outline_size", 6)
	toast_box.add_child(l)
	while toast_box.get_child_count() > 3:
		toast_box.get_child(0).queue_free()
		toast_box.remove_child(toast_box.get_child(0))
	var tw := create_tween()
	tw.tween_interval(seconds)
	tw.tween_property(l, "modulate:a", 0.0, 0.8)
	tw.tween_callback(l.queue_free)

## Takes a line off the screen early: a key that no longer does anything. (Its own timer still frees it.)
func drop_toast(text: String) -> void:
	if toast_box == null: return
	for l in toast_box.get_children():
		if l is Label and l.text == text:
			l.text = ""
			l.visible = false

func show_title_card(text: String, secs: float = 4.2) -> void:
	if title_card == null:
		return
	if not current_encounter.is_empty():      # no place-names across a fight
		return
	title_card.text = text
	title_card_t = 3.2
	# A boss's name is on its health bar; its arrival needs no second banner.
	if not current_encounter.is_empty() and String(encounters[current_encounter]["name"]) == text:
		return
	hud.title(text, secs)

func _quest_toast(qid: String, prefix: String) -> void:
	if prefix != "QUEST COMPLETE":
		hud.quest_news(qid, "New objective" if prefix == "NEW QUEST" else "Objective updated")
		play_chime(0.35)
		return
	prefix = "Quest complete"
	var def: Dictionary = ContentDB.quests.get(qid, {})
	var col := Color("#ffd27a") if String(def.get("type", "")) == "main" else Color("#b8d8ff")
	var t := prefix + ": " + String(def.get("title", qid))
	show_toast(t, col, 4.0)
	play_chime(0.55)

func announce_item(item_id: String, count: int = 1) -> void:
	show_toast("Acquired: " + ContentDB.item_name(item_id) + ("  x" + str(count) if count > 1 else ""), Color("#ffe9a8"))

func _on_inventory_changed(item_id: String, count: int) -> void:
	# Permanent effects apply once, when the item first arrives.
	var def := ContentDB.item(item_id)
	if count <= 0 or not def.has("effect"):
		return
	var applied_flag := "effect.applied." + item_id
	if GameState.has_flag(applied_flag):
		return
	GameState.set_flag(applied_flag)
	var effect: Dictionary = def["effect"]
	if effect.has("damage_mult"):
		damage_mult += float(effect["damage_mult"])
	if effect.has("cooldown_mult"):
		cooldown_mult = maxf(0.5, cooldown_mult * float(effect["cooldown_mult"]))
	if effect.has("max_health"):
		player_max_health += float(effect["max_health"])
		player_health = minf(player_max_health, player_health + float(effect["max_health"]))
	show_toast(String(def.get("name", item_id)) + " takes hold.", Color("#d0b0ff"))
	_sync_stats_to_state()

func _update_hud() -> void:
	super._update_hud()
	if not is_instance_valid(hud_label):
		return
	var t := "KAEL  LV " + str(level) + "   " + str(roundi(player_health)) + " / " + str(roundi(player_max_health)) + " HP"
	t += "   DRAUGHTS " + str(GameState.item_count("consumable.ember_draught"))
	if not current_encounter.is_empty() and not enemy_dead:
		t += "\n" + String(encounters[current_encounter]["name"]) + "  " + str(roundi(enemy_health)) + " / " + str(roundi(enemy_max_health))
	else:
		t += "\nFRAGMENT  " + str(roundi(GameState.corruption)) + "%"
	hud_label.text = t
	if is_instance_valid(enemy_health_bar):
		enemy_health_bar.visible = HudScript.dev_allowed() and not current_encounter.is_empty() and not enemy_dead
	if is_instance_valid(corruption_bar):
		corruption_bar.value = GameState.corruption
	if quest_label != null:
		var q := ""
		for qid in Quests.active_quests():
			var def: Dictionary = ContentDB.quests[qid]
			var main := String(def.get("type", "")) == "main"
			if main:
				q = "[color=#ffd27a]◆ " + String(def.get("title", "")) + "[/color]\n" + Quests.current_stage_text(qid) + "\n" + q
			else:
				q += "[color=#b8d8ff]◇ " + String(def.get("title", "")) + "[/color]\n[color=#a8b0c0]" + Quests.current_stage_text(qid) + "[/color]\n"
		quest_label.text = q

# ------------------------------------------------------------------------------------------------
# Input
# ------------------------------------------------------------------------------------------------
func _input(event: InputEvent) -> void:
	if cinematic != null and cinematic.active:
		if not (event is InputEventMouseMotion):
			cinematic.handle_input(event)
		get_viewport().set_input_as_handled()
		return
	if dialogue_ui != null and dialogue_ui.active:
		# His answers are buttons, so the mouse goes on to them; but not the click that only brought them up.
		var asked: bool = dialogue_ui.choosing()
		dialogue_ui.handle_input(event)
		if not (event is InputEventMouse and (asked or not event is InputEventMouseButton)):
			get_viewport().set_input_as_handled()
		return
	if journal_ui != null and journal_ui.active:
		journal_ui.handle_input(event)
		if not (event is InputEventMouse and journal_ui.active):      # the page has buttons and a list: the mouse goes on to them
			get_viewport().set_input_as_handled()
		return
	if skill_ui != null and skill_ui.active:
		skill_ui.handle_input(event)
		get_viewport().set_input_as_handled()
		return
	if map_ui != null and map_ui.active:
		map_ui.handle_input(event)
		get_viewport().set_input_as_handled()
		return
	if is_paused:
		super._input(event)
		return
	if combat != null and _combat_input(event):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE:
				jump_buffer_t = JUMP_BUFFER
				return
			KEY_C:
				if not motion_lock and not swimming():
					_dodge()
				return
			KEY_F:
				if combat != null and not combat_locked and combat.try_execute():
					return
				if boss_ctl != null and boss_ctl.has_method("use_key") and not motion_lock and boss_ctl.use_key():
					return
				if monarch != null and not motion_lock and monarch.use_key():
					return
				try_interact()
				return
			KEY_J:
				_open_journal()
				return
			KEY_M:
				open_map()
				return
			KEY_H:
				drink_draught()
				return
			KEY_F5:
				save_now("Saved.")
				return
			KEY_F9:
				_quickload()
				return
			KEY_Q, KEY_E, KEY_R, KEY_X, KEY_Z:
				if combat_locked or motion_lock:
					show_toast("Varynth is sheathed." if combat_locked else "Not now.")
					return
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		if combat_locked:
			show_toast("Varynth is sheathed. The Guardian is watching.")
			return
		if motion_lock:
			return
	if combat != null and event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_E, KEY_R, KEY_X, KEY_Z]:
		_cast_at(func(): super._input(event))
		return
	super._input(event)

## Kael's melee and the remapped skills. Returns true when the event was used.
## LMB light / RMB heavy (hold: charge) / Q guard + parry / MMB lock / wheel switch while locked /
## Q+LMB, Q+RMB, Q+E shadow arts / V Hollow Release / K skill tree / T arcane, G boomerang, B blink, Y whirlwind (moved off LMB, RMB, Q and Shift+LMB).
func _combat_input(event: InputEvent) -> bool:
	if has_meta("as_aera"):      # she has a sword of her own, and does not draw it (story/as_aera.gd)
		return event is InputEventMouseButton or event is InputEventKey and event.keycode in [KEY_Q, KEY_E, KEY_R, KEY_X, KEY_Z, KEY_V, KEY_T, KEY_G, KEY_B, KEY_Y, KEY_K, KEY_C]
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				if combat.clash.press():
					pass
				elif combat_locked:
					show_toast("Varynth is sheathed. The Guardian is watching.")
				elif not motion_lock:
					combat.on_light()
			return true
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			if combat_locked or motion_lock:
				if mb.pressed and combat_locked:
					show_toast("Varynth is sheathed. The Guardian is watching.")
				return true
			if mb.pressed:
				combat.on_heavy_press()
			else:
				combat.on_heavy_release()
			return true
		if mb.button_index == MOUSE_BUTTON_MIDDLE and mb.pressed:
			combat.toggle_lock()
			return true
		if mb.pressed and combat.lock_target != null and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			combat.switch_target(1 if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1)
			return true
		return false
	if event is InputEventKey and not event.echo:
		var k := event as InputEventKey
		if k.keycode == KEY_Q:
			if not combat_locked and not motion_lock:
				combat.on_guard(k.pressed)
			elif not k.pressed:
				combat.on_guard(false)
			return true
		if not k.pressed:
			return false
		var remap := {KEY_T: "_cast_arcane", KEY_G: "_cast_boomerang", KEY_B: "_cast_blink", KEY_Y: "_cast_whirlwind"}
		if k.keycode == KEY_V and combat.guard and combat.powers.has("sever"):
			if not motion_lock:
				combat.powers.cast("sever")
			return true
		if k.keycode == KEY_V:
			if not combat_locked and not motion_lock and not combat.try_severance():
				show_toast("The fragment is quiet. Strike, parry and endure to wake it.")
			return true
		if remap.has(k.keycode):
			if combat_locked or motion_lock:
				show_toast("Varynth is sheathed." if combat_locked else "Not now.")
			elif not combat.busy():
				_cast_at(Callable(self, String(remap[k.keycode])))
			return true
		if k.keycode == KEY_E and combat.guard:
			if not combat_locked and not motion_lock:
				combat.arts.cast("grasp")
			return true
		var given: String = {KEY_R: "ember", KEY_X: "undertow", KEY_Z: "echo"}.get(k.keycode, "")
		if given != "" and combat.guard and combat.powers.has(given):
			if (not combat_locked or given == "echo") and not motion_lock:
				combat.powers.cast(given)
			return true
		if k.keycode == KEY_K:
			open_skills()
			return true
		if k.keycode in [KEY_E, KEY_R, KEY_X, KEY_Z] and combat.busy():
			return true
	return false

## A level is a point for the skill tree (K). Skills change what Kael can do, not his numbers.
func _level_up() -> void:
	super._level_up()
	if combat != null:
		show_toast("SKILL POINT EARNED   [K]", Color("#ffd27a"), 4.5)

## Shadow Step: directional, with its own timing (kael_combat.gd STEP).
func _dodge() -> void:
	if combat == null:
		super._dodge()
	else:
		combat.step()

## The combat layer's part of Kael's skin: leg poses, which way he strides, the fragment's light.
func _push_kael_skin(bob_now: float) -> void:
	if combat == null:
		super._push_kael_skin(bob_now)
		return
	super._push_kael_skin(bob_now - float(combat.hip_drop))
	var l: PackedFloat32Array = combat.legs
	var a: Color = combat.aura_now()
	for m in kael_skin_mats:
		m.set_shader_parameter("leg_pose_a", Vector3(l[0], l[1], l[2]))
		m.set_shader_parameter("leg_pose_b", Vector3(l[3], l[4], l[5]))
		m.set_shader_parameter("gait_dir", combat.gait)
		m.set_shader_parameter("aura", Vector4(a.r, a.g, a.b, a.a))

func _animate_kael(delta: float, speed_ratio: float) -> void:
	# A spin ends at a full turn: take the turns off before anything eases back to zero.
	if is_instance_valid(kael_body) and not (kael_action == "atk" and atk_free and kael_action_t + delta < kael_action_dur):
		kael_body.rotation.y = wrapf(kael_body.rotation.y, -PI, PI)
	super._animate_kael(delta, speed_ratio)
	if kael_model != null:
		kael_model.pose(delta)

## The older area skills (storm, gravity, void orb, wave, whirlwind, boomerang, blink) ask
## "_enemy_within" before "_damage_enemy". Answer for the squad foes too, then deal the same
## damage to every foe in that area, so every existing skill works in a group fight.
func _enemy_within(point: Vector3, radius: float) -> bool:
	var legacy := super._enemy_within(point, radius)
	var hit_foes: Array = []
	if combat_dir != null:
		for f in combat_dir.foes:
			if f.alive() and Vector2(f.body.global_position.x - point.x, f.body.global_position.z - point.z).length() <= radius + f.radius():
				hit_foes.append(f)
	_area_q = {"legacy": legacy, "foes": hit_foes, "frame": Engine.get_physics_frames(), "point": point}
	return legacy or not hit_foes.is_empty()

func open_map() -> void:
	map_ui.open_map()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true

func open_skills() -> void:
	skill_ui.open_skills()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true

func _open_journal() -> void:
	journal_ui.open_journal()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true

## Story cinematic tied to a record: it plays the first time the record is read, then the
## record opens.
const RECORD_CINEMATICS := {"courtyard_inscription": "monument", "threshold_record": "threshold"}

## Plays a story cinematic once (see story_cinematics.gd). `after` runs when it ends or is
## skipped, or at once if it was already seen or is switched off (--no-cinematics).
## Story cinematics run in real play (the game is the current scene, launched from the menu) and
## not under the test and capture tools, which host the game scene as a child; --cinematics
## forces them on, --no-cinematics off.
func cinematics_enabled() -> bool:
	var args := OS.get_cmdline_user_args()
	if args.has("--no-cinematics"):
		return false
	return args.has("--cinematics") or get_tree().current_scene == self

func play_story(id: String, after: Callable = Callable()) -> void:
	if cinematic == null or Cinematic.seen(id) or not cinematics_enabled():
		if after.is_valid():
			after.call()
		return
	if story != null:
		story.scene(id, after)
		return
	var shots: Array = StoryCinematics.shots(id, self, cinematic)
	if shots.is_empty():
		if after.is_valid():
			after.call()
		return
	cinematic.play(id, shots, false, func(_skipped: bool):
		if after.is_valid():
			after.call())

func show_record(lore_id: String) -> void:
	if story == null and RECORD_CINEMATICS.has(lore_id) and cinematics_enabled() and not Cinematic.seen(RECORD_CINEMATICS[lore_id]) and cinematic != null and not cinematic.active:
		play_story(RECORD_CINEMATICS[lore_id], func(): show_record(lore_id))
		return
	if GameState.add_journal("lore:" + lore_id):
		show_toast("RECORD ADDED: " + String(ContentDB.lore_entry(lore_id).get("title", lore_id)), Color("#d8c8a8"))
	GameState.set_flag("lore." + lore_id)
	journal_ui.show_record(lore_id)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true

func _on_ui_closed() -> void:
	get_tree().paused = false
	if not is_paused:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func start_dialogue(npc_id: String) -> void:
	if npc_id == "ilyra" and cinematics_enabled() and not Cinematic.seen("ilyra") and not GameState.has_flag("npc.ilyra.trial_passed") and cinematic != null and not cinematic.active:
		play_story("ilyra", func(): start_dialogue(npc_id))
		return
	if dialogue_ui.start(npc_id):
		talking_npc = npc_id
		region_for(player.global_position).set_npc_talking(npc_id, true)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		player.velocity = Vector3.ZERO
		lmb_down = false
		if combat != null:      # no cut is left hanging in the air while they speak
			combat.trail.points.clear()
			combat.trail.tick(0.0)

func _on_dialogue_finished(_npc_id: String) -> void:
	if not talking_npc.is_empty():
		region_for(player.global_position).set_npc_talking(talking_npc, false)
		talking_npc = ""
	if not is_paused:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Quests.evaluate()

## Something solid beside him, not just ground underfoot.
func _at_wall() -> bool:
	for i in range(player.get_slide_collision_count()):
		if player.get_slide_collision(i).get_normal().y < 0.6:
			return true
	return false

## Now and then the physics engine catches the capsule on a seam in flat terrain: full speed, no wall,
## and not a millimetre of travel. After two such steps Kael takes the step from a finger's width higher.
var snag_n := 0
var snags_freed := 0
func _free_from_seam(before: Vector3, step: Vector2) -> void:
	var want := step.length()
	var went := Vector2(player.global_position.x - before.x, player.global_position.z - before.z).length()
	if want < 0.01 or went > want * 0.02 or not player.is_on_floor() or _at_wall():
		snag_n = 0
		return
	snag_n += 1
	if snag_n >= 2 and not player.test_move(player.global_transform.translated(Vector3.UP * 0.03), Vector3.UP * 0.04):
		player.global_position.y += 0.05
		player.move_and_collide(Vector3(step.x, 0.0, step.y))
		snags_freed += 1

func try_interact() -> void:
	if player_dead or motion_lock:
		return
	if focused_interactable != null and is_instance_valid(focused_interactable):
		if kael_model != null:
			kael_model.gesture_for(focused_interactable)
		focused_interactable.use(self)

func _update_interaction() -> void:
	var best: Interactable = null
	var best_score := INF
	var p := player.global_position
	var fwd := -player.global_transform.basis.z
	fwd.y = 0.0
	# In a boss fight [F] is the finishing blow; levers and notes can wait.
	var busy: bool = boss_ctl != null and not enemy_dead
	for node in get_tree().get_nodes_in_group("interactables"):
		var it := node as Interactable
		if it != null and busy:      # and their markers with them
			it.set_proximity(INF, false)
			continue
		if it == null or not it.is_usable():
			continue
		var to := it.global_position - p
		var vertical := absf(to.y + 0.4)
		to.y = 0.0
		var d := to.length()
		if d > it.radius or vertical > 2.6:
			it.set_proximity(d if vertical < 4.0 else INF, false)
			continue
		if it.is_mute():
			it.set_proximity(INF, false)
			continue
		var facing := fwd.dot(to.normalized()) if d > 0.3 else 1.0
		if facing < -0.4 and d > 1.3:      # a step behind his back is not what he is looking at
			it.set_proximity(d, false)
			continue
		var score := d - facing * 0.8 + (1.5 if it.is_blocked() else 0.0)      # what can be done comes before what cannot
		if it.interact_id.begins_with("lore:") and GameState.has_flag("lore." + it.interact_id.substr(5)):
			score += 4.0      # read already: it gives way to whatever stands beside it
		if score < best_score:
			best_score = score
			best = it
		it.set_proximity(d, false)
	# F is also the finisher: with a foe upon him, a press a moment late must not open a book in the fight.
	if best != null and combat_dir != null and combat_dir.fighting(9.0):
		best = null
	if best != null:
		best.set_proximity(0.0, true)
	focused_interactable = best
	if prompt_label != null:
		hud.prompt = best.prompt_text() if best != null and not ui_open() and not motion_lock and (current_encounter == "" or enemy_dead) else ""
		prompt_label.text = ("[F]  " + best.prompt_text()) if best != null and not ui_open() and not motion_lock and (current_encounter == "" or enemy_dead) else ""

# ------------------------------------------------------------------------------------------------
# Movement: gravity, jump, safe ground and scripted traversal (ladders, lifts, mantles)
# ------------------------------------------------------------------------------------------------
var _fell_at := -99999
var _firm_pos := Vector3.INF
## Ground he can be put back on: something under him a step away on every side, so he does not land on a lip and slide off again.
func _firm(p: Vector3) -> bool:
	var space := player.get_world_3d().direct_space_state
	for d in [Vector3(0.75, 0, 0), Vector3(-0.75, 0, 0), Vector3(0, 0, 0.75), Vector3(0, 0, -0.75)]:
		if space.intersect_ray(PhysicsRayQueryParameters3D.create(p + d + Vector3.UP * 0.6, p + d + Vector3.DOWN * 2.2, 1, [player.get_rid()])).is_empty():
			return false
	return true

## Falling, already lower than any step, and no floor of any kind under him: he has gone through the world.
## Every real drop has something at the bottom of it.
func _over_nothing() -> bool:
	if player.velocity.y > -6.0 or player.global_position.y > last_safe_pos.y - 5.0 or player.global_position.y > hf.height_at(player.global_position.x, player.global_position.z) - 3.0:
		return false
	var p := player.global_position
	return player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p, p + Vector3.DOWN * 80.0, 1, [player.get_rid()])).is_empty()

func _move_player(delta: float) -> void:
	if player_dead:
		player.velocity = Vector3.ZERO
		return
	if motion_lock or ui_open():
		player.velocity = Vector3.ZERO
		_animate_kael(delta, 0.0)
		return
	if combat != null and combat.travel.on:      # in the dark under the ground
		combat.travel.move(delta)
		_animate_kael(delta, 0.0)
		return
	if far != null and far.has_method("swimming") and far.water.move(delta):      # the Drowned Kingdom (scripts/world/drowned/water.gd)
		return
	var input_vector := Vector2.ZERO
	if Input.is_key_pressed(KEY_A):
		input_vector.x -= 1.0
	if Input.is_key_pressed(KEY_D):
		input_vector.x += 1.0
	if Input.is_key_pressed(KEY_W):
		input_vector.y -= 1.0
	if Input.is_key_pressed(KEY_S):
		input_vector.y += 1.0
	input_vector = input_vector.normalized()
	var camera_right := camera.global_transform.basis.x
	camera_right.y = 0.0
	camera_right = camera_right.normalized()
	var camera_forward := -camera.global_transform.basis.z
	camera_forward.y = 0.0
	camera_forward = camera_forward.normalized()
	var move_direction := (camera_right * input_vector.x) + (camera_forward * -input_vector.y)
	if move_direction.length_squared() > 1.0:
		move_direction = move_direction.normalized()
	if combat != null:
		move_direction = move_direction.rotated(Vector3.UP, -combat.view_off)   # forward is toward the locked foe
	var speed := PLAYER_SPEED
	if Input.is_key_pressed(KEY_SHIFT):
		speed *= 1.45
	if dodge_time > 0.0:
		speed *= 2.4
	elif combat != null:
		speed *= combat.move_scale()
	if far != null and far.has_method("swimming"):
		speed *= 1.0 - 0.32 * float(far.water.wade)      # water to the thighs
	# Quick off the mark and quicker to stop: he plants his feet, he does not slide.
	var turning := move_direction.dot(Vector3(player.velocity.x, 0.0, player.velocity.z)) < 0.0
	var accel := (52.0 if move_direction == Vector3.ZERO or turning else 38.0) if player.is_on_floor() else 9.0
	player.velocity.x = move_toward(player.velocity.x, move_direction.x * speed, accel * delta)
	player.velocity.z = move_toward(player.velocity.z, move_direction.z * speed, accel * delta)
	if dodge_time > 0.0 and combat != null:
		var sv: Vector3 = combat.dodge_dir * combat.step_speed()
		player.velocity.x = sv.x
		player.velocity.z = sv.z

	# Vertical: grounded stick, coyote time and buffered jump.
	jump_buffer_t = maxf(0.0, jump_buffer_t - delta)
	if player.is_on_floor():
		coyote_t = COYOTE_TIME
		if airborne_t > 0.35:
			landing_squash = clampf(airborne_t * 0.6, 0.15, 0.45)
			if airborne_t > 0.7:
				_fx_spawn("hitflash", _feet(player), _feet(player), {"size": 0.55})
		airborne_t = 0.0
		vertical_velocity = -1.5
	else:
		coyote_t = maxf(0.0, coyote_t - delta)
		airborne_t += delta
		vertical_velocity = maxf(-MAX_FALL, vertical_velocity - GRAVITY * delta)
	if jump_buffer_t > 0.0 and coyote_t > 0.0 and not combat_locked_jump():
		vertical_velocity = JUMP_VELOCITY
		jump_buffer_t = 0.0
		coyote_t = 0.0
		airborne_t = 0.01
		_trigger_kael_action("dodge", 0.22)
	if hop_v > 0.0:
		vertical_velocity = hop_v
		hop_v = 0.0
		coyote_t = 0.0
		airborne_t = 0.01
	player.floor_snap_length = 0.0 if vertical_velocity > 0.0 else 0.45
	player.velocity.y = vertical_velocity
	var walk_velocity := player.velocity
	player.velocity += push_vel
	var before := player.global_position
	var asked := Vector2(player.velocity.x, player.velocity.z)
	player.move_and_slide()
	_free_from_seam(before, asked * delta)
	if player.is_on_ceiling() and vertical_velocity > 0.0:
		vertical_velocity = 0.0
	player.velocity = walk_velocity
	push_vel = push_vel.move_toward(Vector3.ZERO, 32.0 * delta)
	var aiming := attack_cooldown > 0.0 or magic_cooldown > 0.55 or lmb_down
	if combat != null and combat.owns_facing() and dodge_time <= 0.0:
		combat.face_update(delta, move_direction)
	elif aiming or move_direction.length_squared() <= 0.01:
		_face_direction(_aim_direction(), delta)
	else:
		_face_direction(move_direction, delta)
	_animate_kael(delta, Vector2(walk_velocity.x, walk_velocity.z).length() / PLAYER_SPEED)
	# Airborne tuck and landing squash on the visual only (collision is untouched).
	if kael_model != null:
		landing_squash = 0.0
	elif is_instance_valid(kael_visual):
		landing_squash = maxf(0.0, landing_squash - delta * 2.4)
		var air := clampf(airborne_t * 4.0, 0.0, 1.0) if not player.is_on_floor() else 0.0
		kael_visual.scale = Vector3(1.0 + landing_squash * 0.25, 1.0 - landing_squash * 0.3 + air * 0.04, 1.0 + landing_squash * 0.25)
	if player.is_on_floor() and player.global_position.y > -60.0:
		last_safe_pos = player.global_position
		if (_firm_pos == Vector3.INF or last_safe_pos.distance_squared_to(_firm_pos) > 1.0) and _firm(last_safe_pos):
			_firm_pos = last_safe_pos
	# Safety: out of bounds or stuck under the terrain returns Kael to the last safe ground.
	# (or 45 m below the last ground Kael stood on: no route drops that far).
	if player.global_position.y < -70.0 or (not player.is_on_floor() and (player.global_position.y < last_safe_pos.y - 45.0 or _over_nothing())):
		var ground := last_safe_pos
		var now := Time.get_ticks_msec()
		if now - _fell_at < 6000:      # that ground did not hold him: ground that will, or the middle of the fight
			if current_encounter != "" and encounters.has(current_encounter):
				var mid: Vector3 = encounters[current_encounter]["center"]
				ground = Vector3(mid.x, _enc_ground(encounters[current_encounter]) + 1.0, mid.z)
			elif _firm_pos != Vector3.INF and _firm_pos.distance_to(ground) < 60.0:
				ground = _firm_pos
		_fell_at = now
		_place_player(ground + Vector3.UP * 0.5, player.rotation.y)
		last_safe_pos = ground      # or every fall would put him back half a metre higher
		show_toast("The fall would have ended you. You find your footing again.")

# Dialogue "call" actions land here and are forwarded to the Sanctum.
func begin_trial() -> void:
	_sanctum_call("begin_trial")

func start_ilyra_duel() -> void:
	_sanctum_call("start_duel")

func complete_trial() -> void:
	_sanctum_call("complete_trial")

func _sanctum_call(method: String) -> void:
	var s: Node = region.location("Sanctum") if region != null else null
	if s != null and s.has_method(method):
		s.call(method)

var cam_swim := 0.0
func swimming() -> bool:
	return far != null and far.has_method("swimming") and far.swimming()

func combat_locked_jump() -> bool:
	return false

func _place_player(pos: Vector3, yaw: float) -> void:
	player.global_position = pos
	player.velocity = Vector3.ZERO
	vertical_velocity = 0.0
	player.rotation.y = yaw
	camera_yaw = yaw
	camera_pitch = CAMERA_PITCH + 0.08
	last_safe_pos = pos
	_update_camera(1.0)

## Moves Kael through a list of points over `duration` seconds with input locked (ladders, lifts,
## mantles). `carry` nodes move by the same offset (lift platforms).
func play_motion(points: Array, duration: float, done: Callable = Callable(), carry: Array = [], face: Vector3 = Vector3.ZERO) -> void:
	if points.is_empty():
		return
	motion_lock = true
	player.velocity = Vector3.ZERO
	vertical_velocity = 0.0
	if face != Vector3.ZERO:
		_face_direction(face, 0.0, true)
	var tw := create_tween()
	var per := duration / float(points.size())
	var start := player.global_position
	var carry_start: Array = []
	for c in carry:
		carry_start.append((c as Node3D).global_position)
	var prev := start
	var seg := 0.0
	var rise := 0.0
	for p in points:
		rise = maxf(rise, absf((p as Vector3).y - start.y))
	for p in points:
		var target: Vector3 = p
		var seg_i := seg
		seg += 1.0
		var from := prev
		tw.tween_method(func(t: float):
			var pos := from.lerp(target, t)
			player.global_position = pos
			for i in range(carry.size()):
				(carry[i] as Node3D).global_position = carry_start[i] + (pos - start)
			if kael_model != null:      # _move_player poses him while the motion lock is on
				kael_model.travel(from, target, (seg_i + t) / points.size(), rise, not carry.is_empty())
			else:
				_animate_kael(get_physics_process_delta_time(), 0.55), 0.0, 1.0, per)
		prev = target
	tw.tween_callback(func():
		motion_lock = false
		last_safe_pos = player.global_position
		if done.is_valid():
			done.call())

func fade_transition(callback: Callable, hold: float = 0.25) -> void:
	var tw := create_tween()
	tw.tween_property(fade_rect, "color:a", 1.0, 0.35)
	tw.tween_callback(callback)
	tw.tween_interval(hold)
	tw.tween_property(fade_rect, "color:a", 0.0, 0.5)

# ------------------------------------------------------------------------------------------------
# Height-aware combat helpers (the base assumed a flat floor at y = 0)
# ------------------------------------------------------------------------------------------------
func _feet(node: Node3D) -> Vector3:
	var half := KAEL_HALF if node == player else ENEMY_HALF
	return Vector3(node.global_position.x, node.global_position.y - half + 0.05, node.global_position.z)

func _ground_y() -> float:
	return player.global_position.y - KAEL_HALF if is_instance_valid(player) else 0.0

func _mouse_ray_ground() -> Vector3:
	var mouse := _mouse_viewport_position()
	var origin := camera.project_ray_origin(mouse)
	var direction := camera.project_ray_normal(mouse)
	if direction.y > -0.001:
		return Vector3.INF
	var t := (_ground_y() - origin.y) / direction.y
	return origin + direction * t

func _mouse_ground_point() -> Vector3:
	if not is_instance_valid(camera) or not is_instance_valid(player):
		return Vector3.INF
	var gy := _ground_y()
	if _aim_foe != null and _aim_foe.alive():
		var him: Vector3 = _aim_foe.node().global_position
		return Vector3(him.x, gy, him.z)
	if _enemy_aim_assisted():
		return Vector3(enemy.global_position.x, gy, enemy.global_position.z)
	var point := _mouse_ray_ground()
	if point == Vector3.INF:
		var forward := -camera.global_transform.basis.z
		forward.y = 0.0
		if forward.length_squared() < 0.0001:
			forward = -player.global_transform.basis.z
			forward.y = 0.0
		var far := player.global_position + forward.normalized() * AIM_MAX_RANGE
		far.y = gy
		return far
	var flat := Vector3(point.x - player.global_position.x, 0.0, point.z - player.global_position.z)
	if flat.length() > AIM_MAX_RANGE:
		point = player.global_position + flat.normalized() * AIM_MAX_RANGE
	point.y = gy
	return point

func _aim_target(min_range: float, max_range: float) -> Vector3:
	var point := super._aim_target(min_range, max_range)
	if point != Vector3.INF:
		point.y = _ground_y() + 0.05
	return point

func _set_telegraph(active: bool, direction: Vector3 = Vector3.FORWARD, ramp: float = 0.0) -> void:
	if not is_instance_valid(telegraph):
		return
	if not active or not is_instance_valid(enemy):
		telegraph.visible = false
		return
	var centre := Vector3(enemy.global_position.x, enemy.global_position.y - ENEMY_HALF + 0.02, enemy.global_position.z) + direction * (ENEMY_STRIKE_START + ENEMY_STRIKE_LENGTH * 0.5)
	telegraph.global_position = centre
	telegraph.rotation = Vector3(0.0, atan2(-direction.x, -direction.z), 0.0)
	fx3d.set_telegraph(telegraph, true, ramp)

## The render SubViewport uses own_world_3d, so `world_3d` is null and the base lookup always
## returned null: camera collision, blink wall-stops and projectile wall hits silently never ran.
## find_world_3d() returns the viewport's own world, which is where every body actually lives.
func _get_direct_space_state() -> PhysicsDirectSpaceState3D:
	if not is_instance_valid(render_viewport):
		return null
	var world: World3D = render_viewport.find_world_3d()
	return world.direct_space_state if world != null else null

func _update_camera(delta: float) -> void:
	if not is_instance_valid(player) or not is_instance_valid(camera):
		return
	if cinematic != null and cinematic.active:
		return   # the cinematic drives the camera
	if combat != null and delta < 0.5:
		combat.camera_assist(delta)
	view_yaw = camera_yaw
	# Zone moods can hold the camera higher (narrow gorges, tall halls) or closer in.
	if zone_min_pitch > -90.0 and camera_pitch < deg_to_rad(zone_min_pitch):
		camera_pitch = lerpf(camera_pitch, deg_to_rad(zone_min_pitch), 1.0 - exp(-delta * 4.0)) if delta < 0.5 else deg_to_rad(zone_min_pitch)
	if zone_max_pitch < 90.0 and camera_pitch > deg_to_rad(zone_max_pitch):
		camera_pitch = lerpf(camera_pitch, deg_to_rad(zone_max_pitch), 1.0 - exp(-delta * 3.0)) if delta < 0.5 else deg_to_rad(zone_max_pitch)
	view_pitch = camera_pitch
	# Close in, a pivot over his head drops Kael out of the bottom of the picture: bring it down to him.
	var low: float = combat.fight * (0.2 + 0.7 * clampf((2.9 - cam_len) / 1.7, 0.0, 1.0)) if combat != null else 0.0
	cam_low = low if delta >= 0.5 else lerpf(cam_low, low, 1.0 - exp(-delta * (6.0 if low > cam_low else 2.0)))
	cam_swim = move_toward(cam_swim, 1.0 if swimming() else 0.0, delta * 1.6)      # lying in the water he is not where his head was
	var focus: Vector3 = player.global_position + Vector3.UP * (CAMERA_PIVOT_HEIGHT - 0.95 * cam_swim - cam_low * (1.0 - (combat.huge if combat != null else 0.0)))
	if combat != null and combat.travel.eye_on() and delta < 0.5:
		cam_focus = combat.travel.eye(focus)
		view_yaw = camera_yaw
	elif delta >= 0.5:
		cam_focus = focus
	else:
		cam_focus = cam_focus.lerp(focus, 1.0 - exp(-delta * 30.0))
	var shoulder: float = combat.shoulder(zone_shoulder) if combat != null else zone_shoulder
	cam_shoulder = shoulder if delta >= 0.5 else lerpf(cam_shoulder, shoulder, 1.0 - exp(-delta * 2.6))
	var space := _get_direct_space_state()
	var exclude: Array[RID] = [player.get_rid()]
	if is_instance_valid(enemy):
		exclude.append(enemy.get_rid())
	exclude.append_array(clear_view.update(self, current_encounter))
	# Pivot: the head, unless the head itself is already touching geometry (Kael pressed against a
	# wall or under a low lintel); then pull the pivot back toward his body until it is clear.
	var pivot := cam_focus
	if space != null and _cam_overlaps(space, pivot, exclude):
		var body := player.global_position + Vector3.UP * 0.6
		for t in [0.66, 0.33, 0.0]:
			var cand := body.lerp(cam_focus, t)
			if not _cam_overlaps(space, cand, exclude):
				pivot = cand
				break
		if pivot == cam_focus and combat != null and combat.huge > 0.5 and is_instance_valid(enemy):      # all of him is against the wall: off it, toward his foe
			var off_wall := ((enemy.global_position - player.global_position) * Vector3(1, 0, 1)).normalized()
			for d: float in [0.35, 0.7, 1.05, 1.4]:
				if not _cam_overlaps(space, body + off_wall * d, exclude):
					pivot = body + off_wall * d
					break
	if rig != null:
		pivot = rig.pivot(pivot, cam_focus, delta)
		if not rig.old_look:
			_cam_fit(space, pivot, exclude)
	_dbg_pivot = pivot
	# Desired camera for the player's chosen view, plus the current avoidance offset (eased).
	var best_extra := Vector2.ZERO
	var free_len := _cam_sweep(space, pivot, _cam_target(pivot, view_pitch, view_yaw), exclude)
	var full := (_cam_target(pivot, view_pitch, view_yaw) - pivot).length()
	# A short straight view is fine (corridors, tunnels); only search when it gets really cramped.
	var feels: bool = combat != null and combat.huge > 0.5 and is_instance_valid(enemy) and not enemy_dead and combat.giant.feels()
	if space != null and not feels and free_len < minf(full * 0.6, 2.2):
		# Boxed in: look for a clearer view, first higher over the obstacle, then swung to the side.
		var best_len := free_len
		for cand in [Vector2(12, 0), Vector2(24, 0), Vector2(36, 0), Vector2(14, 35), Vector2(14, -35), Vector2(20, 70), Vector2(20, -70)]:
			var l := _cam_sweep(space, pivot, _cam_target(pivot, view_pitch + deg_to_rad(cand.x), view_yaw + deg_to_rad(cand.y)), exclude)
			if l > best_len + 0.8:
				best_len = l
				best_extra = cand
			if l >= full * 0.85:
				break
		if rig != null and not rig.old_look and _avoid_to != Vector2.ZERO and best_extra != _avoid_to:      # it keeps to the way round it chose, while that is nearly as good
			if _cam_sweep(space, pivot, _cam_target(pivot, view_pitch + deg_to_rad(_avoid_to.x), view_yaw + deg_to_rad(_avoid_to.y)), exclude) > best_len - 0.8:
				best_extra = _avoid_to
	_avoid_to = best_extra
	# Ease the avoidance in quickly and out slowly, so the view never pops.
	if delta >= 0.5:
		cam_avoid = best_extra
	else:
		var rate := 6.0 if best_extra.length() > cam_avoid.length() else 1.6
		var step := (best_extra - cam_avoid) * (1.0 - exp(-delta * rate))
		cam_avoid += step if rig == null or rig.old_look else step.limit_length(130.0 * delta)      # degrees a second
	var pitch_v := view_pitch + deg_to_rad(cam_avoid.x)
	var yaw_v := view_yaw + deg_to_rad(cam_avoid.y)
	var cam_basis := Basis.from_euler(Vector3(-pitch_v, yaw_v, 0.0))
	var desired := _cam_target(pivot, pitch_v, yaw_v)
	if rig != null and not feels:
		desired = rig.slide(self, space, pivot, desired, yaw_v, cam_shoulder, exclude, delta)
	full = (desired - pivot).length()
	var allowed := _cam_sweep(space, pivot, desired, exclude)
	# Snap in when blocked; ease back out when the obstruction clears.
	if rig != null and not feels:
		cam_len = rig.arm(self, space, pivot, desired, yaw_v, exclude, delta)
		allowed = cam_len
	elif delta >= 0.5 or allowed < cam_len:
		cam_len = allowed
		if rig != null:
			rig.reset(cam_len)
	else:
		cam_len = move_toward(cam_len, allowed, delta * (9.0 if feels and cam_len < 2.2 else 3.5))
	if full > 0.001:
		desired = pivot + (desired - pivot) / full * minf(cam_len, allowed)
	# Thrown against a wall in a boss fight there is no room behind him: the lens goes up the wall and looks down over him.
	var tight := 0.0
	if combat != null and current_encounter != "":
		tight = combat.fight * (1.0 - combat.huge) * smoothstep(0.0, 1.0, (2.5 - minf(cam_len, allowed)) / 1.3) if not feels else 0.0
	if feels and combat.giant.lying():      # and when he is down there with no room behind him, over him
		tight = smoothstep(0.0, 1.0, (2.6 - minf(cam_len, allowed)) / 1.3)
	cam_climb = 0.0 if delta >= 0.5 else lerpf(cam_climb, tight, 1.0 - exp(-delta * (7.0 if tight > cam_climb else 2.2)))
	if cam_climb > 0.01:
		var top := desired + Vector3.UP * 1.45 * cam_climb
		desired += (top - desired).normalized() * _cam_sweep(space, desired, top, exclude)
		if not feels:
			cam_basis = Basis.from_euler(Vector3(-pitch_v - deg_to_rad(27.0) * cam_climb, yaw_v, 0.0))
	var shake_offset := Vector3.ZERO
	if cam_shake > 0.001:
		cam_shake = maxf(0.0, cam_shake - delta * 1.8)
		if rig != null:
			shake_offset = cam_basis * rig.shake(cam_shake * 0.35 * KaelCombat.calm(), delta)
		else:
			shake_offset = Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * cam_shake * 0.35 * KaelCombat.calm()
	if combat != null:
		shake_offset += combat.camera_offset(delta)
		camera.fov = lerpf(camera.fov, CAMERA_FOV + combat.extra_fov(), 1.0 - exp(-delta * 3.0)) if delta < 0.5 else CAMERA_FOV
	if combat != null and delta < 0.5:
		cam_basis = cam_basis * Basis(Vector3.BACK, combat.cam_roll * KaelCombat.calm())
	if combat != null and combat.huge > 0.3:
		var kept: Vector3 = combat.giant.clear_of(desired)
		if feels and kept.distance_to(desired) > 0.01:      # pushed off him, but not through a wall
			kept = desired + (kept - desired).normalized() * _cam_sweep(space, desired, kept, exclude)
		desired = kept
	if feels and delta < 0.5:
		cam_basis = combat.giant.hold_both(delta, cam_basis, desired)
	if combat != null and delta < 0.5 and combat._exec_view > 0.0:      # the man who gives the finishing blow is never off the side of it
		var kb: Vector3 = (player.global_position - desired - shake_offset) * cam_basis
		var vs: Vector2 = Vector2(render_viewport.size)
		var ak := atan2(kb.x, -kb.z)
		var lim := atan(tan(deg_to_rad(camera.fov) * 0.5) * vs.x / maxf(1.0, vs.y)) * 0.55
		cam_basis = Basis(Vector3.UP, -(ak - clampf(ak, -lim, lim)) * smoothstep(0.0, 0.6, combat._exec_view)) * cam_basis
	var view := Transform3D(cam_basis, desired)
	if combat != null and delta < 0.5:
		view = combat.giant.wall_view(delta, view, exclude)
	camera.global_transform = Transform3D(view.basis, view.origin + shake_offset)
	if combat != null and combat.giant.playing() and delta < 0.5:
		combat.giant.apply(delta)
	_talk_view(delta)

## While someone speaks the view is on their face, from beside Kael's shoulder, on whichever side has room.
var _talk_w := 0.0
var _avoid_to := Vector2.ZERO
var _dbg_pivot := Vector3.ZERO
var _talk_id := ""
var _talk_eye := Vector3.ZERO
var _talk_at := Vector3.ZERO
func _talk_view(delta: float) -> void:
	var on: bool = talking_npc != "" and dialogue_ui != null and dialogue_ui.active
	if on and _talk_id != talking_npc:
		_talk_id = talking_npc
		var m: Node = region_for(player.global_position).npc_here(talking_npc)
		_talk_at = Vector3.ZERO
		if is_instance_valid(m) and (m as Node3D).global_position.distance_to(player.global_position) < (30.0 if talking_npc == "ilyra" else 7.0):      # after the duel she speaks from her own place
			_talk_at = _head_of(m as Node3D)
			var to: Vector3 = (player.global_position - _talk_at) * Vector3(1, 0, 1)
			to = to.normalized() if to.length() > 0.2 else (m as Node3D).global_basis.z
			var space := _get_direct_space_state()
			if talking_npc != "ilyra":
				_square_up(_talk_at)
			var him: Vector3 = player.global_position
			var face: Vector3 = -((m as Node3D).get_parent() as Node3D).global_basis.z * Vector3(1, 0, 1)
			var best := 0.0
			var top := 0.0
			for deg in [30.0, -30.0, 48.0, -48.0, 66.0, -66.0, 12.0, 95.0, -95.0, 125.0, -125.0]:
				var d := (to.rotated(Vector3.UP, deg_to_rad(deg)) + Vector3.UP * 0.04).normalized()
				var room := 1.95
				if space != null:
					var q := PhysicsRayQueryParameters3D.create(_talk_at + d * 0.45, _talk_at + d * 2.2, 1 | 2 | 8, [player.get_rid()])
					var hit := space.intersect_ray(q)
					if not hit.is_empty():
						room = minf(room, _talk_at.distance_to(hit["position"]) - 0.25)
					# And back again: a wall right behind their head is one the first look starts beyond.
					var q2 := PhysicsRayQueryParameters3D.create(_talk_at + d * room, _talk_at + d * 0.12, 1 | 2 | 8, [player.get_rid()])
					q2.hit_from_inside = true
					var hit2 := space.intersect_ray(q2)
					if not hit2.is_empty() and _talk_at.distance_to(hit2["position"]) > 0.16 and not (m as Node3D).get_parent().is_ancestor_of(hit2["collider"]):
						room = 0.0
				var along: float = clampf(((him - _talk_at) * Vector3(1, 0, 1)).dot((d * Vector3(1, 0, 1)).normalized()), 0.0, room)
				var clear: float = ((him - _talk_at - d * along) * Vector3(1, 0, 1)).length()
				if clear < 0.62 and along > 0.05:      # Kael himself would be in the way
					room = minf(room, 0.4)
				var worth: float = room + 0.9 * minf(0.0, face.normalized().dot(d) - 0.1) if room > 0.6 else room      # their face, not the back of their head
				if worth > top + 0.25:
					top = worth
					best = room
					_talk_eye = _talk_at + d * room
			var k: Vector3 = player.global_position
			var apart := Vector2(k.x - _talk_at.x, k.z - _talk_at.z).length()
			if talking_npc == "ilyra" and apart < 3.2:      # close enough for the two of them: over his shoulder, her face beyond it
				var back := ((k - _talk_at) * Vector3(1, 0, 1)).normalized()
				var side := back.cross(Vector3.UP)
				if (camera.global_position - k).dot(side) < 0.0:
					side = -side
				var her := _talk_at
				best = 0.0
				for v in [side * 0.95, -side * 0.95, side * 0.6 - back * 0.5, -side * 0.6 - back * 0.5]:      # whichever shoulder has nothing standing before it
					var eye: Vector3 = k + back * 1.15 + v + Vector3.UP * 0.80
					var q := PhysicsRayQueryParameters3D.create(eye, her + (eye - her).normalized() * 0.9, 1 | 2 | 8, [player.get_rid()])
					q.hit_from_inside = true
					if space == null or space.intersect_ray(q).is_empty():
						_talk_eye = eye
						_talk_at = her.lerp(k + Vector3.UP * 0.6, 0.34)
						best = 2.0
						break
			if best < 0.9:
				_talk_at = Vector3.ZERO      # no room to stand back: the ordinary view stays
			if has_meta("ilyra_talk"):      # the view is already where they will talk: nothing moves
				_talk_eye = get_meta("ilyra_talk")[0]
				_talk_at = get_meta("ilyra_talk")[1]
				_talk_w = 1.0
				remove_meta("ilyra_talk")
	elif not on:
		_talk_id = ""
	var want := 1.0 if on and _talk_at != Vector3.ZERO else 0.0
	_talk_w = move_toward(_talk_w, want, minf(delta, 0.1) * 2.2)
	if _talk_w <= 0.001 or _talk_eye.distance_to(_talk_at) < 0.5:
		return
	var w := smoothstep(0.0, 1.0, _talk_w)
	var home := camera.global_transform
	var look := Basis.looking_at(_talk_at + Vector3.DOWN * 0.2 - _talk_eye, Vector3.UP)
	camera.global_transform = Transform3D(Basis(home.basis.get_rotation_quaternion().slerp(look.get_rotation_quaternion(), w)), home.origin.lerp(_talk_eye, w))
	camera.fov = lerpf(camera.fov, 46.0, w)

## He turns to whoever is speaking, and does not stand on their toes.
func _square_up(head: Vector3) -> void:
	var to := (head - player.global_position) * Vector3(1, 0, 1)
	if to.length() < 0.05:
		return
	player.rotation.y = atan2(-to.x, -to.z)
	if to.length() < 1.35:
		player.move_and_collide(-to.normalized() * (1.35 - to.length()))

static func _head_of(m: Node3D) -> Vector3:
	for s in m.find_children("*", "Skeleton3D", true, false):
		var sk := s as Skeleton3D
		for n in ["head", "Head", "head_2"]:
			var b := sk.find_bone(n)
			if b >= 0:
				return sk.global_transform * sk.get_bone_global_pose(b).origin + Vector3.UP * 0.08
	return m.global_position + Vector3.UP * 1.62

func _cast_blink() -> void:
	super._cast_blink()
	# Blink keeps Kael's height; on slopes lift him back onto the ground.
	if hf != null and is_instance_valid(player):
		var g: float = hf.height_at(player.global_position.x, player.global_position.z)
		if player.global_position.y - KAEL_HALF < g and player.global_position.y > g - 3.0:
			player.global_position.y = g + KAEL_HALF + 0.05

# ------------------------------------------------------------------------------------------------
# Encounters
# ------------------------------------------------------------------------------------------------
func _define_encounters() -> void:
	encounters = {
		"sentinel": {"name": "CORRUPTED SENTINEL", "kind": "sentinel", "spawn": Vector3(3.2, 0.0, -5.0), "center": Vector3(1.0, 0.0, -3.0), "radius": 17.0, "leash": 55.0, "health": 420.0, "flag": "boss.sentinel.defeated"},
		"shade_woods": {"name": "SCAVENGER SHADE", "kind": "shade", "spawn": Vector3(-80.0, 0.0, -16.0), "center": Vector3(-80.0, 0.0, -16.0), "radius": 11.0, "leash": 22.0, "health": 80.0, "flag": "enc.shade_woods.defeated"},
		"shade_bastion": {"name": "SCAVENGER SHADE", "kind": "shade", "spawn": Vector3(-42.0, 0.0, 40.0), "center": Vector3(-42.5, 0.0, 30.0), "radius": 5.5, "leash": 20.0, "health": 80.0, "flag": "enc.shade_bastion.defeated", "floor_y": -0.6},
		"oathbroken": {"name": "THE OATH-BROKEN", "kind": "oathbroken", "spawn": Vector3(-38.5, -22.0, 0.0), "center": Vector3(-38.5, -22.0, 4.0), "radius": 9.5, "leash": 24.0, "health": 2600.0, "flag": "enc.oathbroken.defeated", "underground": true},
		"ilyra": {"name": "GUARDIAN ILYRA", "kind": "ilyra", "spawn": Vector3(0.0, -24.0, -2.0), "center": Vector3(0.0, -24.0, 4.0), "radius": 0.0, "leash": 40.0, "health": 3000.0, "flag": "enc.ilyra_duel.done", "manual": true, "nonlethal": true},
	}
	if not OS.get_cmdline_user_args().has("--no-squads"):
		encounters["gatebreaker"] = {"name": "THE GATE-BREAKER", "kind": "gatebreaker", "spawn": Vector3(-46.0, 0.0, -2.0), "center": Vector3(-48.0, 0.0, -2.0), "radius": 8.0, "leash": 26.0, "health": 1700.0,
			"flag": "boss.gatebreaker.defeated", "needs": "boss.sentinel.defeated", "xp": 260}
	# The Astral Warden: begun by hand at its cradle (aetherion/locations/arena.gd).
	encounters["warden"] = {"name": "THE ASTRAL WARDEN", "kind": "warden", "spawn": Vector3(564.0, 128.1, -10.0), "center": Vector3(544.0, 128.1, -10.0), "radius": 0.0, "leash": 60.0, "health": 2950.0,
		"flag": "boss.warden.defeated", "manual": true, "floor_y": 128.1, "xp": 520}
	if not OS.get_cmdline_user_args().has("--no-vareth"):
		encounters.merge(VARETH_ENCOUNTERS)

func _update_encounters(delta: float) -> void:
	if player_dead:
		return
	var p := player.global_position
	if current_encounter.is_empty():
		for id in encounters:
			var def: Dictionary = encounters[id]
			if def.get("manual", false) or GameState.has_flag(String(def["flag"])):
				continue
			if def.has("needs") and not GameState.has_flag(String(def["needs"])):
				continue
			if def.get("vareth", false) and (vareth == null or p.x > VARETH_SEAM_X):
				continue
			var c: Vector3 = def["center"]
			if (c.z > FAR_Z) != (p.z > FAR_Z):
				continue
			if absf(p.y - (c.y + KAEL_HALF) - (_enc_ground(def) - c.y)) > 6.0:
				continue
			if Vector2(p.x - c.x, p.z - c.z).length() <= float(def["radius"]):
				if story != null and story.before(id):
					break
				start_encounter(id)
				break
	else:
		var def: Dictionary = encounters[current_encounter]
		var c: Vector3 = def["center"]
		# A fight ends only when Kael has truly left it: far from the arena and from the foe too
		# (a boss that follows Kael out keeps fighting).
		var from_foe := 0.0
		if is_instance_valid(enemy):
			from_foe = Vector2(p.x - enemy.global_position.x, p.z - enemy.global_position.z).length()
		if not enemy_dead and Vector2(p.x - c.x, p.z - c.z).length() > float(def["leash"]) and from_foe > float(def["leash"]) * 0.6:
			_end_encounter(false)
			show_toast("You leave the fight behind. It will be waiting.")

func _enc_ground(def: Dictionary) -> float:
	var c: Vector3 = def["center"]
	if def.has("floor_y"):
		return float(def["floor_y"])
	if def.get("underground", false) or c.y < -5.0:
		return c.y
	return hf.height_at(c.x, c.z) if hf != null else c.y

## His gate stands barred across the yard until he comes through it, and lies in pieces once he is dead.
func _build_gate_yard() -> void:
	if gate_yard != null or kit == null or not encounters.has("gatebreaker") or preload("res://scripts/combat/feel.gd").off():
		return
	gate_yard = preload("res://scripts/combat/gate_yard.gd").build(self)

func start_encounter(id: String) -> void:
	if not current_encounter.is_empty():
		_end_encounter(false)
	current_encounter = id
	var def: Dictionary = encounters[id]
	_build_enemy()
	var s: Vector3 = def["spawn"]
	var ground: float = _enc_ground(def) if def.has("floor_y") else (s.y if (def.get("underground", false) or s.y < -5.0) else (hf.height_at(s.x, s.z) if hf != null else 0.0))
	enemy.global_position = Vector3(s.x, ground + ENEMY_HALF + 0.05, s.z)
	enemy_max_health = float(def["health"])
	enemy_health = enemy_max_health
	enemy_dead = false
	enemy_stun = 0.0
	enemy_state = ENEMY_CHASE
	enemy_state_t = 0.0
	enemy_attack_cooldown = 1.2
	enemy_respawn_timer = 1.0e9
	_set_telegraph(false)
	title_card_t = 0.0
	if title_card != null:
		title_card.modulate.a = 0.0
	hud._title_t = -1.0
	hud.hints_t = 0.0
	show_title_card(String(def["name"]))
	if id == "sentinel":
		_show_message("THE SENTINEL TURNS. IT IS STILL KEEPING ITS LAST ORDER.")
		if sentinel_boss != null:
			sentinel_boss.begin()

func _end_encounter(defeated: bool) -> void:
	var id := current_encounter
	if id.is_empty():
		return
	var def: Dictionary = encounters[id]
	if is_instance_valid(enemy) and not enemy.is_queued_for_deletion():
		enemy.queue_free()
	if id == "sentinel" and sentinel_boss != null:
		sentinel_boss.free_fx()
		sentinel_boss = null
	_free_vareth_foe()
	enemy = null
	enemy_dead = true
	enemy_respawn_timer = 1.0e9
	_set_telegraph(false)
	current_encounter = ""
	if defeated:
		GameState.set_flag(String(def["flag"]))
		if region != null and region.has_method("on_encounter_defeated"):
			region.on_encounter_defeated(id)
		if far != null:
			far.on_encounter_defeated(id)

func _update_enemy(delta: float) -> void:
	if boss_ctl != null and is_instance_valid(enemy):
		boss_ctl.update(delta)
		return
	if monarch != null and current_encounter == "monarch" and is_instance_valid(enemy):
		monarch.update(delta)
		return
	if vfoe != null and is_instance_valid(enemy) and vfoe.update(delta):
		if not enemy.is_on_floor() and vfoe.kind != "spore_moth":
			enemy.velocity = Vector3(0.0, -9.0, 0.0)
			enemy.move_and_slide()
			enemy.velocity = Vector3.ZERO
		return
	if current_encounter == "sentinel" and sentinel_boss != null and is_instance_valid(enemy) and sentinel_boss.update(delta):
		if is_instance_valid(enemy_visual):
			enemy_visual.rotation.x = 0.0
	else:
		super._update_enemy(delta)
		_animate_enemy_model()
	# The base sentinel only sinks at 0.5 m/s; on sloped ground let it settle properly.
	if not enemy_dead and is_instance_valid(enemy) and not enemy.is_on_floor():
		enemy.velocity = Vector3(0.0, -9.0, 0.0)
		enemy.move_and_slide()
		enemy.velocity = Vector3.ZERO

## Maps the shared enemy state machine onto the rigged model's clips.
func _animate_enemy_model() -> void:
	if not is_instance_valid(enemy_model) or enemy_dead:
		return
	if is_instance_valid(enemy_visual):
		enemy_visual.rotation.x = 0.0   # the rig leans itself; no whole-body tilt
	var state := int(enemy_state)
	if state == ENEMY_WINDUP or state == ENEMY_STRIKE:
		if enemy_model_state != ENEMY_WINDUP:
			CharacterModel.play(enemy_model, "Attack", true, 0.08)
		enemy_model_state = ENEMY_WINDUP
		return
	enemy_model_state = state
	var cur := CharacterModel.current(enemy_model)
	if cur == "Attack" or cur == "Hurt":
		return   # let one-shots finish
	var moving := is_instance_valid(enemy) and Vector2(enemy.velocity.x, enemy.velocity.z).length() > 0.3
	CharacterModel.play(enemy_model, "Walk" if moving else "Idle")

func _respawn_enemy() -> void:
	# Encounters are authored; nothing respawns on a timer.
	enemy_respawn_timer = 1.0e9

func _damage_enemy(amount: float, message: String) -> void:
	if not _area_q.is_empty():
		var q := _area_q
		_area_q = {}
		if int(q["frame"]) == Engine.get_physics_frames() or int(q["frame"]) + 1 == Engine.get_physics_frames():
			for f in q["foes"]:
				if f.alive():
					var rel: Vector3 = f.body.global_position - (q["point"] as Vector3)
					rel.y = 0.0
					f.hit({"dmg": amount, "poise": amount * 0.8, "dir": rel.normalized() if rel.length() > 0.05 else Vector3.FORWARD, "str": "heavy" if amount >= 40.0 else "light", "msg": message, "pos": f.body.global_position + Vector3.UP, "knock": 3.0})
					if combat != null:
						combat.fx.burst(f.material(), f.body.global_position + Vector3.UP, Vector3.UP, 1.0)
			if not bool(q["legacy"]):
				return
	if enemy_dead or not is_instance_valid(enemy) or current_encounter.is_empty():
		return
	var def: Dictionary = encounters[current_encounter]
	if current_encounter == "sentinel" and sentinel_boss != null:
		if not sentinel_boss.on_damage(amount):
			if not sentinel_boss.quiet_block:
				_add_floater(enemy.global_position + Vector3.UP * 3.0, "UNMOVED", Color("#b8a8d0"), 16)
			return
	var scale_hit := 1.0
	if vfoe != null:
		scale_hit = vfoe.damage_scale()
	elif monarch != null:
		scale_hit = monarch.damage_scale()
	elif boss_ctl != null:
		scale_hit = boss_ctl.damage_scale()
	if scale_hit <= 0.0:
		_add_floater(enemy.global_position + Vector3.UP * 2.0, "NO OPENING", Color("#c8d8a0"), 16)
		return
	amount *= scale_hit * boss_level("dealt")
	if monarch != null and enemy_health - roundf(amount * damage_mult) <= 0.0:
		enemy_health = 1.0
		monarch.on_defeated()
		return
	if monarch != null:
		monarch.on_hurt(amount)
	if is_instance_valid(enemy_model) and CharacterModel.current(enemy_model) != "Attack":
		CharacterModel.play(enemy_model, "Hurt", true, 0.05)
	if def.get("nonlethal", false):
		var dealt := roundf(amount * damage_mult)
		if enemy_health - dealt <= enemy_max_health * 0.3:
			enemy_health = enemy_max_health * 0.3
			_add_floater(enemy.global_position + Vector3.UP * 1.9, "YIELDS", Color("#ffd27a"), 22)
			if boss_ctl != null and boss_ctl.has_method("yield_now"):
				boss_ctl.yield_now()      # she has a last word before it is over
				return
			_end_encounter(true)
			return
	if boss_ctl != null and enemy_health - roundf(amount * damage_mult) <= 0.0 and boss_ctl.last_stand(message):
		var kept = boss_ctl.get("kept") if boss_ctl != null else null
		enemy_health = maxf(1.0, kept) if kept is float else 1.0         # it does not go down to an ordinary cut
		if kept is float: boss_ctl.kept = 0.0
		if is_instance_valid(enemy):      # a sparring partner may have called it off there and then
			_add_floater(enemy.global_position + Vector3.UP * 1.9, str(roundi(amount * damage_mult)), Color("#ffe08a"), 22)
		return
	if boss_ctl != null and enemy_health - roundf(amount * damage_mult) <= 0.0:
		boss_ctl.leave_body()
	if current_encounter == "sentinel" and sentinel_boss != null and enemy_health - roundf(amount * damage_mult) <= 0.0:
		sentinel_boss.leave_body()
	super._damage_enemy(amount, message)
	if enemy_dead and def.has("xp"):
		grant_xp(int(def["xp"]), String(def["name"]).capitalize())
	if enemy_dead and not current_encounter.is_empty():
		var id := current_encounter
		if id != "sentinel":
			_show_message(String(def["name"]) + (" FALLS.  +" if preload("res://scripts/combat/feel.gd").ROLLED.has(id) else " FADES.  +") + str(_kill_xp()) + " XP")
		elif sentinel_boss != null:
			show_toast("THE SENTINEL:  \"The watch... is ended.\"", Color("#d8b4ff"), 4.0)
			sentinel_boss.free_fx()
			sentinel_boss = null
		_free_vareth_foe()
		enemy = null
		current_encounter = ""
		GameState.set_flag(String(def["flag"]))
		GameState.kills = kills
		if region != null and region.has_method("on_encounter_defeated"):
			region.on_encounter_defeated(id)
		if far != null:
			far.on_encounter_defeated(id)
		_sync_stats_to_state()
		save_now("")

## Every blow meets Kael's defence first (dodge, parry, guard: kael_combat.receive_attack); what gets
## through comes back here with blow_passing set. Bosses say what kind of blow it was with
## boss_blow(); a bare _damage_player() is an ordinary one.
var blow_passing := false
var last_blow := ""

## Settings: "Boss fights". Only the six bosses, not the lone creatures that use the same code.
func boss_level(k: String) -> float:
	return preload("res://scripts/ui/user_settings.gd").boss(k) if current_encounter in preload("res://scripts/combat/feel.gd").ROLLED else 1.0

func boss_blow(amount: float, from_direction: Vector3, info: Dictionary = {}) -> String:
	if combat == null:
		_damage_player(amount, from_direction)
		return "hit"
	var d := Vector3(from_direction.x, 0.0, from_direction.z)
	d = d.normalized() if d.length() > 0.05 else Vector3.ZERO
	var i := {"heavy": amount >= 20.0, "name": "boss"}
	i.merge(info, true)
	i["boss"] = true
	if not current_encounter.is_empty():
		amount *= float(BITE.get(String(encounters[current_encounter]["kind"]), 1.0))
		amount *= boss_level("taken")
	if bool(i.get("unblockable", false)) and not bool(i.get("ranged", false)) and combat._legacy != null and combat._legacy.alive():
		i["foe"] = combat._legacy      # a red blow can be stepped through (kael_combat._cross)
	last_blow = combat.receive_attack(player.global_position - d * 2.0, amount, i)
	return last_blow

func _damage_player(amount: float, from_direction: Vector3 = Vector3.ZERO) -> void:
	if combat != null and not blow_passing:
		boss_blow(amount, from_direction)
		return
	if not current_encounter.is_empty() and encounters[current_encounter].get("nonlethal", false):
		amount = minf(amount, maxf(0.0, player_health - 1.0))
		if amount <= 0.0:
			return
	var name_text := String(encounters[current_encounter]["name"]) if not current_encounter.is_empty() else "THE DARK"
	super._damage_player(amount, from_direction)
	if not player_dead:
		_show_message(name_text + " STRIKES  -" + str(roundi(amount)) + " HP")

## Environmental damage (traps, corruption seams). Not blocked by encounters.
func hazard_damage(amount: float, source: String, corruption_gain: float = 0.0) -> void:
	if player_dead or player_iframes > 0.0 or dodge_time > 0.0:
		return
	player_health = maxf(0.0, player_health - amount)
	hurt_flash = 0.25
	player_iframes = 0.9
	_trigger_kael_action("hurt", 0.28)
	cam_shake = maxf(cam_shake, 0.3)
	_add_floater(player.global_position + Vector3.UP * 2.1, "-" + str(roundi(amount)), Color("#d080ff"), 20)
	_show_message(source)
	if corruption_gain > 0.0:
		GameState.add_corruption(corruption_gain)
	if player_health <= 0.0:
		_begin_death()

func _update_death_and_respawn(delta: float) -> void:
	if player_dead:
		death_timer += delta
		if kael_model != null:
			kael_model.pose(delta)
		if death_timer > (0.35 if kael_model == null else 2.4) and player.visible:
			player.visible = false
		if is_instance_valid(death_fade):
			var fade_in := clampf((death_timer - 1.0) / 1.8, 0.0, 1.0)
			var fade_out := clampf((DEATH_DURATION - death_timer) / 0.5, 0.0, 1.0)
			death_fade.color.a = minf(fade_in, fade_out) * 0.92
		if death_timer >= DEATH_DURATION:
			player_dead = false
			player.visible = true
			player_health = player_max_health
			if not current_encounter.is_empty():
				_end_encounter(false)
				var short := 2 - GameState.item_count("consumable.ember_draught")      # nobody goes back to a boss with nothing
				if short > 0:
					GameState.add_item("consumable.ember_draught", short)
			if combat_dir != null:
				combat_dir.clear_all()   # squads re-form where they stood; cleared ones stay cleared
			if combat != null:
				combat.release_time()
				combat.lock_target = null
				combat.arts.clear()
				combat.powers.clear()
			var cp: Dictionary = GameState.checkpoint
			var pos := START_POS
			if cp.has("pos"):
				pos = Vector3(float(cp["pos"][0]), float(cp["pos"][1]), float(cp["pos"][2]))
			_place_player(pos, float(cp.get("yaw", START_YAW)))
			if is_instance_valid(death_fade):
				death_fade.color.a = 0.0
			_show_message("YOU WAKE AT " + String(cp.get("label", "THE WAYSTONE")).to_upper())
			if story != null:
				story.died()
	elif is_instance_valid(death_fade) and death_fade.color.a > 0.0:
		death_fade.color.a = maxf(0.0, death_fade.color.a - delta * 2.0)

func _gain_xp(amount: int) -> void:
	super._gain_xp(amount)
	_sync_stats_to_state()

func grant_xp(amount: int, source: String = "") -> void:
	_add_floater(player.global_position + Vector3.UP * 2.6, "+" + str(amount) + " XP", Color("#e3b84f"), 18)
	_gain_xp(amount)

func drink_draught() -> void:
	if player_dead:
		return
	if not GameState.has_item("consumable.ember_draught"):
		show_toast("No Ember Draughts left.")
		return
	if player_health >= player_max_health - 0.5:
		show_toast("You are not wounded.")
		return
	GameState.remove_item("consumable.ember_draught")
	var heal := float(ContentDB.item("consumable.ember_draught").get("heal", 45))
	player_health = minf(player_max_health, player_health + heal)
	var quiet: bool = combat != null and preload("res://scripts/combat/feel.gd").on(self)      # a mouthful, not a fanfare: the bar says the rest
	if not quiet:
		_add_floater(player.global_position + Vector3.UP * 2.2, "+" + str(roundi(heal)), Color("#8fe39a"), 20)
	_trigger_kael_action("cast", 0.42)
	if kael_model != null:
		kael_model.play_gesture("Consume")
	if quiet:
		combat.fx.burst("ember", player.global_position + Vector3.UP * 0.5, Vector3.UP, 0.6)
	else:
		_fx_spawn("levelup", _feet(player), _feet(player), {"follow": "player", "size": 0.5})

# ------------------------------------------------------------------------------------------------
# Save / load
# ------------------------------------------------------------------------------------------------
func _sync_stats_to_state() -> void:
	GameState.player_level = level
	GameState.experience = xp
	GameState.player_max_health = player_max_health
	GameState.player_health = player_health
	GameState.damage_mult = damage_mult
	GameState.cooldown_mult = cooldown_mult
	GameState.kills = kills

func _sync_stats_from_state() -> void:
	level = GameState.player_level
	xp = GameState.experience
	player_max_health = GameState.player_max_health
	player_health = clampf(GameState.player_health, 1.0, player_max_health)
	damage_mult = GameState.damage_mult
	cooldown_mult = GameState.cooldown_mult
	kills = GameState.kills

func set_checkpoint(pos: Vector3, yaw: float, label: String) -> void:
	GameState.checkpoint = {"pos": [pos.x, pos.y, pos.z], "yaw": yaw, "label": label}

func save_now(message: String = "Saved.") -> bool:
	if player_dead:
		return false
	if not current_encounter.is_empty() and not enemy_dead:
		if not message.is_empty():
			show_toast("Cannot save during a fight.")
		return false
	_sync_stats_to_state()
	var ok := GameState.save_game()
	if not message.is_empty():
		show_toast(message if ok else "Save failed: " + GameState.last_save_error, Color("#a8d8b0") if ok else Color("#ff8a8a"))
	return ok

func _apply_loaded_state() -> bool:
	if not GameState.load_game():
		show_toast("Could not load: " + GameState.last_save_error, Color("#ff8a8a"))
		return false
	_sync_stats_from_state()
	var cp: Dictionary = GameState.checkpoint
	if cp.has("pos") and not open_far_at(Vector3(float(cp["pos"][0]), float(cp["pos"][1]), float(cp["pos"][2]))):
		cp = {}      # saved in a land this build leaves out
	if cp.has("pos"):
		_place_player(Vector3(float(cp["pos"][0]), float(cp["pos"][1]), float(cp["pos"][2])), float(cp.get("yaw", START_YAW)))
	else:
		_place_player(START_POS, START_YAW)
	get_tree().call_group_flags(SceneTree.GROUP_CALL_DEFAULT, "world_doors", "sync_from_state")
	if region != null and region.has_method("refresh_from_state"):
		region.refresh_from_state()
	if vareth != null:
		vareth.refresh_from_state()
	if aetherion != null:
		aetherion.refresh_from_state()
	return true

func _quickload() -> void:
	if not GameState.has_save():
		show_toast("No save yet. Rest at a waystone or press F5.")
		return
	GameState.continue_requested = true
	get_tree().reload_current_scene()

# ------------------------------------------------------------------------------------------------
# Frame update
## Growth Relic: slow healing while no fight is running.
func _update_growth_regen(delta: float) -> void:
	if player_dead or not current_encounter.is_empty() or not GameState.has_item("relic.growth"):
		return
	if player_health < player_max_health:
		player_health = minf(player_max_health, player_health + 1.0 * delta)
		_regen_t += delta
		if _regen_t > 5.0:
			_regen_t = 0.0
			_sync_stats_to_state()

## Varynth's model: "Sword" by vedoxox (Sketchfab, CC-BY-4.0; see CREDITS.md). The primitive
## blade stays as the fallback. Raw mesh: hilt at -z, blade toward +z, 5.88 units long.
const VARYNTH_MODEL := "res://assets/weapons/sword_vedoxox/scene.gltf"
const VARYNTH_LENGTH := 1.22
const VARYNTH_GRIP_Z := -0.64       # raw z at the middle of the grip
const VARYNTH_HAND_Z := -0.28       # raw z where the final model's fist closes: up against the guard

## Varynth as forged for Kael's final model (tools/blender/people/varynth.py): the hand at its origin, blade along -Z.
## Which forging goes with which body: KaelModel.sword_path().

func _dress_varynth() -> void:
	if kael_model != null and not OS.get_cmdline_user_args().has("--old-sword") and ResourceLoader.exists(KaelModel.sword_path()):
		for i in 30:
			if is_instance_valid(get("sword_grip")):
				break
			await get_tree().process_frame
		var hold: Node3D = get("sword_grip")
		if is_instance_valid(hold):
			for c in hold.get_children():
				if c is MeshInstance3D:
					(c as MeshInstance3D).visible = false
			var v := (load(KaelModel.sword_path()) as PackedScene).instantiate() as Node3D
			v.name = "VarynthModel"
			hold.add_child(v)
			if is_instance_valid(kael_flame):      # the first prototype's glowing box, drawn over the forged blade until now
				kael_flame.visible = false
			return
	if OS.get_cmdline_user_args().has("--primitive-sword") or not ResourceLoader.exists(VARYNTH_MODEL):
		return
	for i in range(30):
		if is_instance_valid(get("sword_grip")):
			break
		await get_tree().process_frame
	var holder: Node3D = get("sword_grip") if is_instance_valid(get("sword_grip")) else sword_pivot
	if not is_instance_valid(holder):
		return
	var src := (load(VARYNTH_MODEL) as PackedScene).instantiate()
	var found := src.find_children("*", "MeshInstance3D", true, false)
	if found.is_empty():
		src.free()
		return
	var raw := found[0] as MeshInstance3D
	var aabb := raw.mesh.get_aabb()
	var s := VARYNTH_LENGTH / maxf(aabb.size.z, 0.01)
	var mi := MeshInstance3D.new()
	mi.name = "VarynthModel"
	mi.mesh = raw.mesh
	for si in raw.mesh.get_surface_count():
		var m := raw.get_active_material(si)
		if m != null:
			mi.set_surface_override_material(si, m)
	src.free()
	# Raw +z (blade) -> grip -Z; the middle of the grip sits at the holder's origin.
	mi.transform = Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * s), Vector3(0.0, 0.0, (VARYNTH_GRIP_Z if kael_model == null else VARYNTH_HAND_Z) * s))
	for c in holder.get_children():
		if c is MeshInstance3D:
			(c as MeshInstance3D).visible = false
	holder.add_child(mi)

func _build_vareth_enemy(def: Dictionary, kind: String) -> void:
	world_root.add_child(enemy)
	if kind == "monarch":
		var flags := OS.get_cmdline_user_args()
		monarch = MonarchBoss.new() if "--old-feel" in flags or "--monarch-v1" in flags else load("res://scripts/world/vareth/monarch_fight.gd").new()
		if not monarch.setup(self, enemy_visual):
			monarch = null
		return
	vfoe = VarethFoe.new()
	vfoe.setup(self, def, enemy_visual)

## The basin the Monarch sleeps in: there while Kael is near and it is not settled, and for a while after.
var grove_node: Node3D
func monarch_grove(whole := true) -> Node3D:
	if not is_instance_valid(grove_node):
		grove_node = load("res://scripts/world/vareth/monarch_grove.gd").new()
		world_root.add_child(grove_node)
		grove_node.setup(self)
	if whole:
		grove_node.whole()
	return grove_node

func _tick_grove() -> void:
	if vareth == null:
		return
	var p := player.global_position
	var far := Vector2(p.x + 440.0, p.z + 40.0).length() + maxf(0.0, p.y + 8.0) * 4.0
	if is_instance_valid(grove_node):
		var st: String = grove_node.stage
		if monarch == null and (st not in ["asleep", "after"] or far > 90.0):
			grove_node.queue_free()      # he fell or left: the basin goes back to sleep
			grove_node = null
	elif far < 48.0 and current_encounter == "" and not GameState.has_flag("boss.monarch.defeated"):
		monarch_grove(false)

func _free_vareth_foe() -> void:
	if boss_ctl != null:
		boss_ctl.free_fx()
		boss_ctl = null
	if vfoe != null:
		vfoe.free_fx()
		vfoe = null
	if monarch != null:
		monarch.free_fx()
		monarch = null

## Dialogue call: Aune's salves heal Kael fully.
func vareth_heal() -> void:
	player_health = player_max_health
	show_toast("Aune's salve stings, then warms. Your wounds close.", Color("#c8f0a0"))
	_sync_stats_to_state()

## Dialogue calls: a moment of the story inside a talk (scripts/story/chapter1.gd ..).
func story_promise() -> void:
	if story != null:
		story.scene("promise")

func story_morning() -> void:
	if story != null:
		story.chapters[1].morning()

## The Monarch yields: the fight ends without a kill and the choice dialogue opens.
func monarch_yielded() -> void:
	var def: Dictionary = encounters.get("monarch", {})
	if is_instance_valid(enemy):
		enemy.queue_free()
	enemy = null
	enemy_dead = true
	current_encounter = ""
	_set_telegraph(false)
	if monarch != null:
		monarch.free_hazards_only()
	GameState.set_flag(String(def.get("flag", "boss.monarch.defeated")))
	GameState.kills = kills
	grant_xp(400, "The Rootbound Monarch")
	_sync_stats_to_state()
	save_now("")
	start_dialogue("monarch_choice")

## Dialogue call after the choice: the Monarch's body settles (offered) or comes apart (severed).
func monarch_resolve() -> void:
	var offered := GameState.has_flag("boss.monarch.offered")
	if monarch != null and is_instance_valid(monarch.body_root):
		var body: Node3D = monarch.body_root
		monarch.resolve_pose(offered)
		if story != null:
			story.chapters[1].body_at = body.global_position
		if offered:
			show_toast("You press the sap core back into the roots. The Monarch lowers itself into the basin and is still, and the Heartwood breathes.", Color("#e8f0c8"), 6.0)
		else:
			show_toast("You cut the last binding. The warden's copper falls from the bark, and the roots let go of it.", Color("#e8d8c8"), 6.0)
			# The v1 quadruped sinks away; the v3 body falls and lies on the basin floor (its Death
			# clip is grounded), the empty shell the dialogue describes.
			if monarch.kind == "monarch":
				var tw := create_tween()
				tw.tween_interval(2.0)
				tw.tween_property(body, "position:y", body.position.y - 3.0, 4.0)
	if monarch != null:
		monarch.defeated = true
		monarch.free_fx()
		monarch = null
	GameState.add_item("relic.growth", 1)
	announce_item("relic.growth")
	play_rumble()
	if vareth != null:
		vareth.refresh_from_state()
	if aetherion != null:
		aetherion.refresh_from_state()
	save_now("")
	if story != null:
		story.scene("core_offer" if offered else "core_sever", Callable(), true)

# ------------------------------------------------------------------------------------------------
func _process(delta: float) -> void:
	super._process(delta)
	if combat != null and (is_paused or ui_open()):
		combat.release_time()
	if is_paused or not is_instance_valid(player):
		return
	if combat != null:
		combat.process(delta)
	_update_interaction()
	_update_zone(delta)
	_update_snowfall()
	if title_card_t > 0.0 and title_card != null:
		title_card_t -= delta
		title_card.modulate.a = clampf(title_card_t / 1.0, 0.0, 1.0) * clampf((4.0 - title_card_t) / 0.6, 0.0, 1.0)
	autosave_cooldown = maxf(0.0, autosave_cooldown - delta)

func _physics_process(delta: float) -> void:
	if ui_open():
		return
	super._physics_process(delta)
	if is_paused:
		return
	_update_encounters(delta)
	if combat != null:
		combat.physics_update(delta)
		combat_dir.tick(delta)
	_update_growth_regen(delta)
	if region != null and region.has_method("tick"):
		region.tick(delta)
	if vareth != null:
		vareth.tick(delta)
		_tick_grove()
	if aetherion != null and far == null:
		aetherion.tick(delta)
	if far != null:
		far.tick(delta)

func _update_zone(delta: float) -> void:
	var p := player.global_position
	var underground := 0.0
	if hf != null and p.y < hf.height_at(p.x, p.z) - 4.0:
		underground = 1.0
	underground_mix = move_toward(underground_mix, underground, delta * 0.8)
	if moonlight != null:
		moonlight.light_energy = base_moon * (1.0 - underground_mix)
		moonlight.shadow_enabled = underground_mix < 0.5
	if world_env != null:
		# Zone moods first; any other underground space falls back to a readable warm floor.
		var reg: Node = region_for(p)
		var mood: Dictionary = reg.mood_at(p) if reg != null else {}
		# Outdoor night: a cold sky ambient bright enough that faces turned from the moon keep a
		# readable value in ASCII (was #2e3648 at base energy, which read as void on the pass walls).
		var t_amb := Color("#56627a")
		var t_energy := maxf(base_ambient, 0.95)
		var t_fog := Color("#2a3240")
		if mood.has("ambient"):
			t_amb = mood["ambient"]
			t_energy = float(mood["energy"])
			t_fog = mood["fog"]
		elif underground_mix > 0.5:
			t_amb = Color("#857596")
			t_energy = 1.35
			t_fog = Color("#1c1624")
		var gold := GoldenLook.on() and reg == region and underground < 0.5
		if gold:
			var pm := GoldenLook.pass_mix(p.z)
			t_amb = GoldenLook.AMBIENT.lerp(GoldenLook.PASS_AMBIENT, pm)
			t_energy = GoldenLook.AMBIENT_ENERGY
			t_fog = GoldenLook.FOG.lerp(GoldenLook.PASS_FOG, pm)
		zone_min_pitch = float(mood.get("min_pitch", -90.0))
		zone_max_pitch = float(mood.get("max_pitch", 90.0))
		zone_shoulder = float(mood.get("shoulder", CAMERA_SHOULDER))
		var k := 1.0 - exp(-delta * 2.5)
		if mood_energy < 0.0 or delta >= 0.5:
			k = 1.0
		mood_ambient = mood_ambient.lerp(t_amb, k)
		mood_fog = mood_fog.lerp(t_fog, k)
		mood_energy = lerpf(maxf(mood_energy, 0.0), t_energy, k)
		world_env.ambient_light_color = mood_ambient
		world_env.ambient_light_energy = mood_energy * lerpf(1.0, float(mood.get("under", UNDERGROUND_AMBIENT_3D)), underground_mix)
		# Under Vareth's closed canopy SDFGI traces almost no sky and goes black; the flat forest
		# ambient reads better there (and costs less).
		var want_gi := _gi_outdoors and underground_mix < 0.5 and vareth_mix < 0.5 and aeth_mix < 0.5
		if world_env.sdfgi_enabled != want_gi:
			world_env.sdfgi_enabled = want_gi
		world_env.fog_light_color = mood_fog
		world_env.fog_density = 0.006
		if dawn_rim != null:
			dawn_rim.light_energy = 0.4 * (1.0 - underground_mix)
		if sky_fill != null:
			sky_fill.light_energy = SKY_FILL_ENERGY * (1.0 - underground_mix)
	var away := far != null and p.z > FAR_Z
	var q := Vector3(0, 0, 40) if away else p
	_update_vareth_light(q, delta)
	_update_aetherion_light(q, delta)
	if away:
		for n in _sanctuary_nodes:
			if n is Node3D:
				(n as Node3D).visible = false
		far.light(delta, p)
	boss_mood.g = self
	boss_mood.tick(delta)
	_keep_notes(delta)
	var zreg: Node = region_for(p)
	if zreg != null and zreg.has_method("zone_at"):
		var z: String = zreg.zone_at(p)
		if z != zone_name and not z.is_empty():
			zone_name = z
			if current_encounter.is_empty():      # not across a fight
				show_title_card(z.to_upper())

# ------------------------------------------------------------------------------------------------
# Audio: synthesized cues (no audio assets exist in the project yet)
# ------------------------------------------------------------------------------------------------
func play_tone(stream: AudioStream, volume_db: float = -6.0) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = volume_db
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)

func play_chime(pitch: float = 0.4) -> void:
	play_tone(ToneSynth.chime(660.0 * (1.0 + pitch)), -14.0)

func play_rumble() -> void:
	play_tone(ToneSynth.rumble(1.6), -8.0)


# ------------------------------------------------------------------------------------------------
# Vareth: daylight and region streaming
# ------------------------------------------------------------------------------------------------
## Walking west through the Ancient Way the night sky of the Sanctuary gives way to Vareth's day:
## warm canopy sun, a green-blue sky, denser forest fog. Each region is hidden while the player
## is deep in the other one, so neither costs anything off-screen.
var _sky_vm := 0.0
## Once a second: remember where Kael has been, and let time spent on a puzzle turn into hints.
var _notes_t := 0.0
func _keep_notes(delta: float) -> void:
	_notes_t += delta
	if _notes_t < 1.0:
		return
	_notes_t = 0.0
	if zone_name != "":
		var nm := zone_name.get_slice(" / ", 0)
		if not GameState.has_flag("visited." + nm):
			GameState.set_flag("visited." + nm)
	var hint := Codex.tick(player.global_position)
	if hint != "" and bool(UserSettings.get_("hints")):
		show_toast("A thought about " + hint + " is in your journal, under Clues.", Color("#d8c8a8"))

func can_travel() -> bool:
	return (current_encounter.is_empty() or enemy_dead) and not combat_locked and not motion_lock and not player_dead

## Between two kindled waystones, along roads whose beacons burn.
func travel_to(stone: Dictionary) -> void:
	var frame := Transform3D(Basis(Vector3.UP, float(stone.get("yaw", 0.0))), Vector3(stone["pos"]))
	frame.origin -= frame.basis * Vector3(0.0, 0.2, -0.9)
	if stone["node"] != null:
		frame = ((stone["node"] as Node3D).get_parent() as Node3D).global_transform
	motion_lock = true
	play_chime(0.25)
	fade_transition(func() -> void:
		var yaw := frame.basis.get_euler().y + PI
		var to := frame * Vector3(0.0, 1.1, -1.9)
		open_far_at(to)
		_place_player(to, yaw)
		motion_lock = false
		set_checkpoint(player.global_position, yaw, stone["label"])
		_update_zone(1.0)
		save_now("")
		show_toast("The road folds. " + String(stone["label"]) + ".", Color("#a8d8ff")), 0.7)

# ------------------------------------------------------------------------------------------------
# The far regions (scripts/world/far): built when somebody goes there, let go when they leave
# ------------------------------------------------------------------------------------------------
const FAR_Z := 600.0
const FAR := {"ashen": "res://scripts/world/ashen/ashen_region.gd", "drowned": "res://scripts/world/drowned/drowned_region.gd",
	"frost": "res://scripts/world/frost/frost_region.gd", "depths": "res://scripts/world/depths/depths_region.gd"}
const FAR_IN := {"ashen": 720.0, "drowned": 1520.0, "frost": 2320.0, "depths": 3120.0}
var far                       # the one that is open, or null
var _far_was := {}

static func far_of(p: Vector3) -> String:
	return "" if p.z < FAR_Z else ("ashen" if p.z < 1400.0 else "drowned" if p.z < 2200.0 else "frost" if p.z < 3000.0 else "depths")

static func far_wanted(id: String) -> bool:
	return FAR.has(id) and not OS.get_cmdline_user_args().has("--no-" + id) and ResourceLoader.exists(FAR[id])

## Makes the world around `p` the one that is there. True when p can be stood on.
func open_far_at(p: Vector3) -> bool:
	var id := far_of(p)
	if (far.ID if far != null else "") == id:
		return true
	if id != "" and not far_wanted(id):
		return false
	if far != null:
		combat_dir.leave_far()
		for e in far.encounters():
			encounters.erase(e)
		(hf as WorldHeight).far = null
		far.queue_free()
		far = null
	if id == "":
		if not _far_was.is_empty():
			for key in _far_was:
				world_env.set(key, _far_was[key])
			_far_was = {}
		if _gold_sky != null:
			_sky_vm = -1.0
			_sky_am = -1.0
			GoldenLook.blend_sky(_gold_sky, 0.0)
			_gold_sky.set_shader_parameter("sun_col", Color(1.0, 0.82, 0.52))
			_gold_sky.set_shader_parameter("gain", 1.0)
			_gold_sky.set_shader_parameter("ridge_far", Color(0.62, 0.68, 0.76))
			_gold_sky.set_shader_parameter("ridge_near", Color(0.42, 0.52, 0.62))
		return true
	if world_env != null and _far_was.is_empty():
		for key in ["fog_height", "fog_height_density", "fog_aerial_perspective", "adjustment_contrast", "adjustment_saturation", "tonemap_exposure"]:
			_far_was[key] = world_env.get(key)
	var t0 := Time.get_ticks_msec()
	far = (load(FAR[id]) as GDScript).new()
	far.name = "FarRegion"
	far.prepare(self, Kit)
	if not (hf is WorldHeight):
		hf = WorldHeight.new(hf, null)
	hf.far = far.terrain
	world_root.add_child(far)
	encounters.merge(far.encounters())
	if combat_dir != null:
		combat_dir.enter_far(far.squads())
	far.refresh_from_state()
	if _gold_sky != null:
		_gold_sky.shader = load("res://assets/shaders/golden_sky.gdshader")      # the Depths have a sky of their own
		far.sky(_gold_sky)
	print("FAR_BUILD ", id, " ms=", Time.get_ticks_msec() - t0)
	return true

## Along a road between lands, behind the black. `p` a zero vector = where that land's own road comes in.
func go_far(id: String, p := Vector3.ZERO, yaw := PI, after := Callable()) -> void:
	motion_lock = true
	fade_transition(func() -> void:
		if id != "" and p == Vector3.ZERO:
			open_far_at(Vector3(0, 0, FAR_IN[id]))
			_place_player(far.start, far.start_yaw)
		else:
			open_far_at(p)
			_place_player(p, yaw)
		motion_lock = false
		zone_name = ""
		_update_zone(1.0)
		save_now("")
		if after.is_valid():
			after.call(), 0.9)

func region_for(p: Vector3) -> Node:
	if far != null and p.z > FAR_Z:
		return far
	if vareth != null and p.x < VARETH_SEAM_X:
		return vareth
	if aetherion != null and (p.x > 131.0 or (p.x > 101.0 and p.y > 44.0)):
		return aetherion
	return region

## Aetherion's high, clear light takes over along the Silverspine causeway (x 104 .. 140, above y 44).
func _update_aetherion_light(p: Vector3, delta: float) -> void:
	if aetherion == null:
		return
	var target := clampf((p.x - 104.0) / 34.0, 0.0, 1.0) if p.y > 44.0 or p.x > 136.0 else 0.0
	aeth_mix = move_toward(aeth_mix, target, delta * 0.6) if delta < 0.5 else target
	aetherion.set_region_visible(p.x > 60.0 and (p.y > 24.0 or p.x > 84.0))
	aetherion.set_west_open(p.x >= 196.0)
	var am := aeth_mix
	if _gold_sky != null and not is_equal_approx(am, _sky_am) and (am > 0.0 or _sky_am > 0.0):
		_sky_am = am
		GoldenLook.aetherion_sky(_gold_sky, am)
	if am < 0.999 and GoldenLook.on() and not GoldenLook.old_grade and world_env != null:
		_deepen_valley(am)
	if am <= 0.001:
		return
	var up := 1.0 - underground_mix
	var mood: Dictionary = aetherion.mood_at(p)
	if moonlight != null:
		moonlight.light_color = moonlight.light_color.lerp(mood.get("sun", Color("#ffdcaa")), am)
		moonlight.light_energy = lerpf(moonlight.light_energy, float(mood.get("sun_energy", 2.8)), am) * up
		moonlight.rotation = moonlight.rotation.lerp(Vector3(deg_to_rad(-31.0), deg_to_rad(-52.0), 0.0), am)
	if sky_fill != null:
		sky_fill.light_color = sky_fill.light_color.lerp(Color("#7f9fd6"), am)
		sky_fill.light_energy = lerpf(sky_fill.light_energy, 0.26, am) * up
	if dawn_rim != null:
		dawn_rim.light_energy *= 1.0 - am
	if world_env != null:
		world_env.fog_density = lerpf(world_env.fog_density, lerpf(0.0023, 0.0045, underground_mix), am)
		world_env.adjustment_saturation = lerpf(world_env.adjustment_saturation, 1.06, am)
		GoldenLook.deep(world_env, moonlight, lerpf(0.75 * up, 1.0, am), up if am > 0.5 else 1.0)
		world_env.fog_height = 50.0          # mist stands in the chasms and thins out below the lowest road
		world_env.fog_height_density = 0.030 * am * up
		if world_env.volumetric_fog_enabled:
			world_env.volumetric_fog_density = lerpf(world_env.volumetric_fog_density, lerpf(0.0006, 0.006, underground_mix), am)
			world_env.volumetric_fog_albedo = world_env.volumetric_fog_albedo.lerp(Color("#dfe6f2"), am)

## The heavier picture carried back to the Sanctuary and Vareth: sun against blue shade, less yellow in the air.
## Below ground nothing changes.
func _deepen_valley(am: float) -> void:
	var out := 1.0 - underground_mix
	var vm := vareth_mix
	var w := out * (1.0 - am)
	world_env.fog_height_density = 0.0
	GoldenLook.deep(world_env, moonlight, lerpf(0.75, 0.7, vm) * out, 1.0, lerpf(0.66, 0.80, vm), Color("#7d97c8").lerp(Color("#7f9cae"), vm))
	world_env.adjustment_saturation = lerpf(world_env.adjustment_saturation, lerpf(1.04, 0.98, vm), w)
	world_env.fog_light_color = world_env.fog_light_color.lerp(Color("#aebdd6").lerp(Color("#8fa6b0"), vm), 0.6 * w)
	if moonlight != null:
		moonlight.light_color = moonlight.light_color.lerp(Color("#ffe6c8"), 0.5 * w)
		moonlight.light_energy *= lerpf(1.0, lerpf(1.08, 1.2, vm), w)
	if sky_fill != null:
		sky_fill.light_energy *= lerpf(1.0, 0.6, w)

func _update_vareth_light(p: Vector3, delta: float) -> void:
	if vareth == null:
		return
	var target := clampf((VARETH_SEAM_X - p.x) / 22.0, 0.0, 1.0)
	vareth_mix = move_toward(vareth_mix, target, delta * 0.6) if delta < 0.5 else target
	var vm := vareth_mix
	if _vdiag and Time.get_ticks_msec() - _vdiag_t > 1000 and world_env != null:
		_vdiag_t = Time.get_ticks_msec()
		print("VDIAG p=", p, " vm=", vm, " amb=", world_env.ambient_light_color, " e=", world_env.ambient_light_energy, " src=", world_env.ambient_light_source,
			" sun=", moonlight.light_energy if moonlight else -1.0, " exp=", world_env.tonemap_exposure, " sdfgi=", world_env.sdfgi_enabled, " ug=", underground_mix, " fogd=", world_env.fog_density)
	vareth.set_region_visible(p.x < -112.0)
	var sanct_on := p.x > -168.0 and (aetherion == null or p.x < 196.0)
	for n in _sanctuary_nodes:
		if n is Node3D and (n as Node3D).visible != sanct_on:
			(n as Node3D).visible = sanct_on
	if _gold_sky != null:
		if not is_equal_approx(vm, _sky_vm):
			_sky_vm = vm
			GoldenLook.blend_sky(_gold_sky, vm)
	elif _sky_mat != null:
		_sky_mat.sky_top_color = Color("#04060b").lerp(Color("#5d86a6"), vm)
		_sky_mat.sky_horizon_color = Color("#2a3a48").lerp(Color("#bccac6"), vm)
		_sky_mat.ground_horizon_color = Color("#241c22").lerp(Color("#5a6a4a"), vm)
		_sky_mat.ground_bottom_color = Color("#030305").lerp(Color("#1a2014"), vm)
	if moonlight != null:
		var mood: Dictionary = vareth.mood_at(p) if vm > 0.01 else {}
		var sun_col: Color = mood.get("sun", Color("#ffd9a0"))
		var sun_e: float = float(mood.get("sun_energy", 1.4))
		moonlight.light_color = (GoldenLook.SUN_COL if GoldenLook.on() else Color("#b8cbe8")).lerp(sun_col, vm)
		if vm > 0.001:
			moonlight.light_energy = lerpf(moonlight.light_energy, sun_e, vm) * (1.0 - underground_mix)
		moonlight.rotation = _moon_rot.lerp(Vector3(deg_to_rad(-42.0), deg_to_rad(-140.0), 0.0), vm)
		# Under the canopy the leaf cards dominate the shadow pass: two closer splits there.
		var in_forest := vm > 0.5
		if in_forest != _forest_shadows:
			_forest_shadows = in_forest
			if in_forest:
				_sanct_shadow = [moonlight.directional_shadow_mode, moonlight.directional_shadow_max_distance]
				moonlight.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
				moonlight.directional_shadow_max_distance = VARETH_SHADOW_DISTANCE
			elif not _sanct_shadow.is_empty():
				moonlight.directional_shadow_mode = _sanct_shadow[0]
				moonlight.directional_shadow_max_distance = _sanct_shadow[1]
	if sky_fill != null:
		sky_fill.light_color = Color("#8aa0c0").lerp(Color("#8a9c94"), vm)
		if GoldenLook.on():
			sky_fill.light_color = GoldenLook.FILL_COL.lerp(Color("#8a9c94"), vm)
			sky_fill.light_energy = lerpf(GoldenLook.FILL_ENERGY, SKY_FILL_ENERGY, vm) * (1.0 - underground_mix)
	if dawn_rim != null and GoldenLook.on():
		dawn_rim.light_energy *= 0.3
	if dawn_rim != null and vm > 0.0:
		dawn_rim.light_energy *= (1.0 - vm)
	if world_env != null:
		# Forest air: thinner than the Sanctuary's night murk, so long sightlines hold their depth.
		world_env.fog_density = lerpf(0.006, 0.0035, vm)
		if world_env.volumetric_fog_enabled:
			world_env.volumetric_fog_density = lerpf(0.012, 0.0045, vm)
			world_env.volumetric_fog_albedo = Color("#9aa8c0").lerp(Color("#a8b8a8"), vm)
		if GoldenLook.on():
			# Golden valley air outdoors; the old murk stays below ground.
			world_env.fog_density = lerpf(lerpf(GoldenLook.FOG_DENSITY, 0.006, underground_mix), lerpf(0.0044, 0.0045, underground_mix), vm)   # blue forest haze
			# Vareth is the quieter, older picture: less exposure and colour outdoors, so lamps, banners and corruption carry it.
			var od := vm * (1.0 - underground_mix)
			world_env.tonemap_exposure = lerpf(1.15, 0.98, od)
			world_env.adjustment_saturation = lerpf(1.18, 0.93, od)
			if world_env.volumetric_fog_enabled:
				world_env.volumetric_fog_density = lerpf(lerpf(0.0009, 0.012, underground_mix), lerpf(0.0014, 0.0045, underground_mix), vm)
				world_env.volumetric_fog_albedo = Color("#ffe6c4").lerp(Color("#9aa8c0"), underground_mix).lerp(Color("#a8b8a8"), vm)
