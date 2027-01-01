extends Control
## Title screen: a dark ridge line under a broken crown of light, the menu to the left.

const GAME_SCENE := "res://scenes/visual_prototype/hollow_crown_pixel_ascii.tscn"
const Style := preload("res://scripts/ui/ui_style.gd")
const Settings := preload("res://scripts/ui/user_settings.gd")

const SKY := "shader_type canvas_item;
float h(vec2 p){return fract(sin(dot(p,vec2(41.3,289.1)))*43758.5);}
float n(vec2 p){vec2 i=floor(p),f=smoothstep(0.,1.,fract(p));return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}
float fb(vec2 p){return n(p)*.5+n(p*2.1)*.27+n(p*4.3)*.15+n(p*9.1)*.08;}
void fragment(){
 vec2 u=UV; float a=1./(SCREEN_PIXEL_SIZE.x/SCREEN_PIXEL_SIZE.y); vec2 p=vec2(u.x*a,u.y);
 vec3 c=mix(vec3(.022,.03,.05),vec3(.27,.17,.12),smoothstep(.05,.72,u.y));
 float cl=fb(vec2(p.x*2.2+TIME*.012,p.y*5.)); c=mix(c,vec3(.36,.22,.15),smoothstep(.45,.85,cl)*.45*smoothstep(.1,.6,u.y));
 vec2 q=p-vec2(a*.70,.34); float r=length(q), t=atan(q.y,q.x);
 float gap=smoothstep(.10,.16,abs(mod(t+.35,6.2832/7.)-.4488)+.05*n(vec2(t*9.,2.)));
 float ring=exp(-pow((r-.19)*95.,2.))*gap+exp(-pow((r-.215)*180.,2.))*.5;
 for(int i=0;i<7;i++){float k=6.2832*float(i)/7.-1.57; vec2 d=vec2(cos(k),sin(k)); float al=dot(q,d); float si=abs(dot(q,vec2(-d.y,d.x))); float len=i==3?.25:.31; ring+=smoothstep(.006*(1.-(al-.2)/(len-.2+.001)),0.,si)*step(.2,al)*step(al,len)*(i==3?.35:.9);}
 c+=vec3(1.,.72,.36)*ring*(.75+.1*sin(TIME*.7)); c+=vec3(.5,.3,.14)*exp(-r*5.5)*.45;
 for(int i=0;i<4;i++){float f=float(i); float y=.62+f*.09-(fb(vec2(p.x*(1.3+f*.8)+f*7.3,f))-.4)*(.34-f*.05); float s=smoothstep(-.002,.003,u.y-y); c=mix(c,mix(vec3(.16,.115,.10),vec3(.012,.013,.018),f/3.),s); c+=vec3(.2,.13,.09)*(1.-s)*0.; }
 c+=vec3(.5,.34,.22)*smoothstep(.25,.0,abs(u.y-.80))*.07;
 float sn=0.; for(int i=0;i<3;i++){float f=float(i)+1.; vec2 g=p*(9.+f*7.)+vec2(TIME*.12*f,-TIME*(.35+.1*f)); vec2 id=floor(g); vec2 w=fract(g)-.5+(vec2(h(id),h(id+7.))-.5)*.7; sn+=smoothstep(.045,.0,length(w))*step(.72,h(id+3.));} c+=sn*.22;
 c*=1.-.55*pow(length(u-.5)*1.25,2.5); c=mix(c,c*.45,smoothstep(.5,0.,u.x)); COLOR=vec4(c+(h(u*917.+TIME)-.5)*.012,1.);}"

var _menu: VBoxContainer
var _page: PanelContainer
var _confirm: PanelContainer

func _ready() -> void:
	Settings.ready_()
	GameState.use_save_slot("main")
	if preload("res://scripts/audio/score.gd").on(): preload("res://scripts/audio/score.gd").make(self, null, "virtutes_vocis")
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = SKY
	bg.material = m
	add_child(bg)
	_menu = VBoxContainer.new()
	_menu.position = Vector2(96, 150)
	_menu.custom_minimum_size.x = 420
	_menu.add_theme_constant_override("separation", 4)
	add_child(_menu)
	_menu.add_child(Style.label("THE HOLLOW", 58))
	_menu.add_child(Style.label("CROWN", 58))
	_menu.add_child(Style.label("Seven swore to hold it. One walked away.", 18, Style.MUTED))
	var gap := Control.new()
	gap.custom_minimum_size.y = 34
	_menu.add_child(gap)
	var saved := GameState.has_save()
	if saved:
		_add("Continue", _continue_game)
		_menu.add_child(Style.label("      " + _where(), 14, Style.DIM))
	_add("New journey", _ask_new if saved else _start_game)
	_add("Settings", func(): _show(_page))
	_add("Quit", _quit_game)
	(_menu.get_children().filter(func(c): return c is Button)[0] as Button).grab_focus.call_deferred()
	_page = _side(Settings.page(Callable()))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	box.add_child(Style.label("Begin again?", 24))
	var t := Style.rich(17)
	t.fit_content = true
	t.custom_minimum_size.x = 440
	t.text = "The journey you have saved stays until the new one is first saved. After that it is gone."
	box.add_child(t)
	box.add_child(Style.button("Begin a new journey", _start_game, 18))
	box.add_child(Style.button("Keep the one I have", func(): _show(null), 18))
	_confirm = _side(box)

func _where() -> String:
	var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(GameState.save_path())) if FileAccess.file_exists(GameState.save_path()) else null
	if not j is Dictionary:
		return ""
	var s := int(j.get("play_time", 0))
	return "%s,  %d h %02d min" % [String((j.get("checkpoint", {}) as Dictionary).get("label", "The Broken Approach")), s / 3600, s / 60 % 60]

func _side(c: Control) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Style.panel(0.9, 28.0))
	p.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	p.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	p.grow_vertical = Control.GROW_DIRECTION_BOTH
	p.offset_right = -70
	p.offset_left = -70
	p.add_child(c)
	p.visible = false
	add_child(p)
	return p

func _show(p: Control) -> void:
	for q in [_page, _confirm]:
		q.visible = q == p and not q.visible

func _add(caption: String, cb: Callable) -> void:
	var b := Style.button(caption, cb, 23, 330)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_menu.add_child(b)

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		_show(null)

func _ask_new() -> void:
	_show(_confirm)

func _start_game() -> void:
	# A new journey starts from clean state; the previous save stays on disk (with its .bak)
	# until the first save of the new game overwrites it.
	GameState.reset_progress()
	GameState.continue_requested = false
	get_tree().change_scene_to_file(GAME_SCENE)

func _continue_game() -> void:
	GameState.continue_requested = true
	get_tree().change_scene_to_file(GAME_SCENE)

func _quit_game() -> void:
	get_tree().quit()
