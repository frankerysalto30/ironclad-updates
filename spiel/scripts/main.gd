extends Node
## Ladebildschirm, Menüs, Einstellungen und Matchstart.

const GOLD := Color("#ffc260")
const ICE := Color("#62e3da")
const WHITE := Color(0.95, 0.96, 0.97)
const DIM := Color(0.72, 0.77, 0.82)
const MODI := ["Team-Deathmatch", "Herrschaft", "Überleben", "1 gegen 1", "Frei für alle", "Abschuss bestätigt", "Stützpunkt", "Waffenspiel"]
const DIFFS := ["Rekrut", "Soldat", "Veteran", "Elite"]
const QUAL := ["Niedrig", "Mittel", "Hoch", "Ultra"]
const Maps := preload("res://scripts/maps.gd")

var world: World
var game: Game
var ui: CanvasLayer
var root: Control
var page: Control
var cam: Camera3D
var rig: Node3D
var gun_n: Node3D
var music: AudioStreamPlayer
var loading: Control
var bar: ColorRect
var in_pause := false
var showing := "main"
var tab := 0
var tm := 0.0
var view_t := 0.0
var fpsw := [0.0, 0]
var fade: ColorRect
var post: CanvasLayer
const Net := preload("res://scripts/net.gd")
var net: Node
var lob: Control          # dynamischer Teil der Mehrspielerseite

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var fresh := not FileAccess.file_exists("user://ironclad.cfg")
	Settings.load_cfg(); Settings.actions(); Settings.audio_buses(); Settings.apply_audio(); _theme()
	if fresh:
		var t := RenderingServer.get_video_adapter_type()
		if t != RenderingDevice.DEVICE_TYPE_DISCRETE_GPU: Settings.quality = 0; Settings.scale = 0.75
	if DisplayServer.get_name() != "headless": _window()
	ui = CanvasLayer.new(); ui.layer = 20; add_child(ui)
	net = Net.new(); net.name = "Net"; net.version = Engine.get_meta("version", 0); add_child(net)
	net.changed.connect(func(): if page and showing == "mp": _open("mp"))
	net.begin_match.connect(func(c): _start(c)); net.closed.connect(_net_closed)
	_loading()
	for i in 3: await get_tree().process_frame
	await _load_map(Settings.map)
	cam = Camera3D.new(); cam.fov = 48; cam.near = 0.05; cam.far = 400; add_child(cam); cam.current = true
	var at := CameraAttributesPractical.new(); at.dof_blur_far_enabled = true; at.dof_blur_far_distance = 3.0; at.dof_blur_far_transition = 9.0; at.dof_blur_amount = 0.06; cam.attributes = at
	rig = Node3D.new(); cam.add_child(rig)
	for l in [[Vector3(0.9, 0.7, 0.5), Color(1, 0.90, 0.78), 6.5], [Vector3(-1.1, 0.4, -1.0), Color(0.62, 0.78, 1.0), 6.5], [Vector3(0.6, -0.7, -0.2), Color(1, 0.74, 0.5), 2.4], [Vector3(-0.35, 0.35, 1.3), Color(0.95, 0.97, 1.0), 0.5]]:
		var o := OmniLight3D.new(); o.position = Vector3(0.35, 0, -1.25) + l[0]; o.light_color = l[1]; o.light_energy = l[2]; o.omni_range = 2.8; o.light_size = 0.12; o.light_specular = 0.9; o.light_volumetric_fog_energy = 0; rig.add_child(o)
	music = AudioStreamPlayer.new(); music.stream = load("res://assets/snd/music.ogg"); (music.stream as AudioStreamOggVorbis).loop = true; music.bus = "Music"; music.volume_db = -6; add_child(music); music.play()
	Lib.preload_all(); _warm(); await _step(0.9, "Effekte werden vorbereitet")
	for i in 4: await get_tree().process_frame
	await _step(1.0, "Bereit")
	loading.queue_free(); DirAccess.remove_absolute("user://patch.try")
	root = Control.new(); root.theme = thm; ui.add_child(root); ui.move_child(root, 0); root.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade = ColorRect.new();  fade.color = Color(0, 0, 0, 0); fade.mouse_filter = Control.MOUSE_FILTER_IGNORE; ui.add_child(fade); ui.move_child(fade, 0); fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	post = CanvasLayer.new(); post.layer = 1; add_child(post); var pr := ColorRect.new(); var pm := ShaderMaterial.new(); pm.shader = preload("res://shaders/post.gdshader"); pr.material = pm; pr.mouse_filter = Control.MOUSE_FILTER_IGNORE; post.add_child(pr); pr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_open("main"); print("IRONCLAD Version ", Engine.get_meta("version", 0), " bereit")

func _load_map(i: int) -> void:
	i = clampi(i, 0, Maps.LIST.size() - 1); map_i = i
	if world: remove_child(world); world.free(); world = null
	world = Maps.make(i); world.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(world)
	await _step(0.15, "%s wird aufgebaut" % Maps.LIST[i].name); world.build(); world.reset_barrels()
	await _step(0.6, "Wege werden berechnet"); world.bake_nav(); await get_tree().physics_frame; await get_tree().physics_frame
	await _step(0.75, "Beleuchtung wird vorbereitet"); world.set_time(Settings.night); world.quality(Settings.quality, get_viewport())
var map_i := 0

func _warm() -> void:
	# Effekte einmal zeigen, damit im Gefecht nichts ruckelt
	var f := FX.new(); add_child(f); f.explosion(Vector3(2, 1, 12), 0.5)
	for k in ["concrete", "metal", "wood", "flesh"]: f.impact(k, Vector3(2, 1, 12), Vector3.UP)
	f.tracer(Vector3(0, 1, 12), Vector3(2, 1, 9)); get_tree().create_timer(3.0).timeout.connect(f.queue_free)

func _window() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if Settings.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if Settings.vsync else DisplayServer.VSYNC_DISABLED); Engine.max_fps = Settings.fps_max

func _loading() -> void:
	loading = ColorRect.new(); (loading as ColorRect).color = Color(0.02, 0.025, 0.03); ui.add_child(loading); loading.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var v := VBoxContainer.new(); loading.add_child(v); v.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT); v.position = Vector2(110, -230); v.custom_minimum_size.x = 700
	v.anchor_top = 1; v.anchor_bottom = 1; v.offset_left = 110; v.offset_top = -260
	v.add_child(_lbl("IRONCLAD", 120, WHITE, HUD.FB)); v.add_child(_lbl(" ".join(Maps.LIST[clampi(Settings.map, 0, Maps.LIST.size() - 1)].name.to_upper().split("")), 34, GOLD, HUD.FS)); var l := _lbl("Wird geladen", 24, DIM); l.name = "S"; v.add_child(l)
	bar = ColorRect.new(); bar.color = GOLD; bar.anchor_top = 1; bar.anchor_bottom = 1; bar.offset_top = -6; bar.anchor_right = 0; loading.add_child(bar)
func _step(k: float, s: String) -> void:
	bar.anchor_right = k; (loading.find_child("S", true, false) as Label).text = s; await get_tree().process_frame; await get_tree().process_frame

# ---------------------------------------------------------------- Bausteine
func _theme() -> void:
	var t := Theme.new(); t.default_font = HUD.FS; t.default_font_size = 28
	var fl := func(c: Color, b := Color.TRANSPARENT, lw := 0) -> StyleBoxFlat:
		var s := StyleBoxFlat.new(); s.bg_color = c; s.content_margin_left = 22; s.content_margin_right = 18; s.content_margin_top = 9; s.content_margin_bottom = 9; s.border_color = b; s.border_width_left = lw; return s
	t.set_stylebox("normal", "Button", fl.call(Color("#0c1926de"), Color("#486271"), 3))
	t.set_stylebox("hover", "Button", fl.call(Color("#143e49f5"), ICE, 6))
	t.set_stylebox("pressed", "Button", fl.call(Color("#164453"), ICE, 6))
	t.set_stylebox("hover_pressed", "Button", fl.call(Color("#19545f"), ICE, 6))
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.border_color = ICE
	focus.set_border_width_all(2)
	t.set_stylebox("focus", "Button", focus)
	t.set_color("font_color", "Button", WHITE)
	for state in ["hover", "pressed", "hover_pressed", "focus"]:
		t.set_color("font_" + state + "_color", "Button", ICE)
	var g: StyleBoxFlat = fl.call(Color(1, 1, 1, 0.14)); g.content_margin_top = 4; g.content_margin_bottom = 4; var ga: StyleBoxFlat = fl.call(GOLD); ga.content_margin_top = 4; ga.content_margin_bottom = 4
	t.set_stylebox("slider", "HSlider", g); t.set_stylebox("grabber_area", "HSlider", ga); t.set_stylebox("grabber_area_highlight", "HSlider", ga)
	thm = t
func _lbl(s: String, size := 28, col := WHITE, f: Font = HUD.FM) -> Label:
	var l := Label.new(); l.text = s; l.add_theme_font_override("font", f); l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", col); l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.5)); l.add_theme_constant_override("line_spacing", -4); return l
func _btn(s: String, cb: Callable, size := 34, w := 0.0) -> Button:
	var b := Button.new(); b.text = s; b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.add_theme_font_size_override("font_size", size); b.custom_minimum_size.x = w
	b.mouse_entered.connect(func(): if not b.disabled: Lib.play2d(self, "ui_hover", -14))
	b.pressed.connect(func(): Lib.play2d(self, "ui_click", -8); cb.call()); return b
func _panel(pos: Vector2, size: Vector2) -> VBoxContainer:
	var p := PanelContainer.new(); var s := StyleBoxFlat.new(); s.bg_color = Color("#08131fe8"); s.border_color = ICE; s.border_width_top = 3; for m in ["left", "right", "top", "bottom"]: s.set("content_margin_" + m, 28)
	p.add_theme_stylebox_override("panel", s); p.position = pos; p.custom_minimum_size = size; page.add_child(p); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10); p.add_child(v); return v
func _pick(par: Control, title: String, opts: Array, cur: int, cb: Callable) -> void:
	if title: par.add_child(_lbl(title, 22, DIM))
	var h: Container = HBoxContainer.new() if opts.size() < 6 else GridContainer.new()
	if h is GridContainer: h.columns = 4; h.add_theme_constant_override("h_separation", 6); h.add_theme_constant_override("v_separation", 6)
	else: h.add_theme_constant_override("separation", 6)
	par.add_child(h); var L := []
	for i in opts.size():
		var b := _btn(opts[i], func(): cb.call(i); for j in L.size(): L[j].button_pressed = j == i, 27); b.toggle_mode = true; b.button_pressed = i == cur; b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.alignment = HORIZONTAL_ALIGNMENT_CENTER; h.add_child(b); L.append(b)
func _slide(par: Control, title: String, a: float, b: float, st: float, cur: float, fmt: String, cb: Callable) -> void:
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 24); par.add_child(h); var l := _lbl(title, 26); l.custom_minimum_size.x = 330; h.add_child(l)
	var s := HSlider.new(); s.min_value = a; s.max_value = b; s.step = st; s.value = cur; s.size_flags_horizontal = Control.SIZE_EXPAND_FILL; s.size_flags_vertical = Control.SIZE_SHRINK_CENTER; s.custom_minimum_size = Vector2(300, 30); h.add_child(s)
	var v := _lbl(fmt % cur, 26, GOLD, HUD.FS); v.custom_minimum_size.x = 80; v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; h.add_child(v); s.value_changed.connect(func(x): v.text = fmt % x; cb.call(x))
func _check(par: Control, title: String, cur: bool, cb: Callable) -> void:
	var h := HBoxContainer.new(); par.add_child(h); var l := _lbl(title, 26); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(l)
	var b := _btn("AN" if cur else "AUS", func(): pass, 24, 96); b.alignment = HORIZONTAL_ALIGNMENT_CENTER; b.toggle_mode = true; b.button_pressed = cur; b.toggled.connect(func(x): b.text = "AN" if x else "AUS"; cb.call(x)); h.add_child(b)

# ---------------------------------------------------------------- Seiten
var quick := false   # Klasseneditor direkt aus dem Gefecht geöffnet

func _open(n: String) -> void:
	if n == "resume": _resume(); return
	showing = n
	if page: page.queue_free()
	page = Control.new(); page.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(page); page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var gr := TextureRect.new(); var gt := GradientTexture2D.new(); gt.gradient = Gradient.new(); gt.gradient.set_color(0, Color(0.01, 0.015, 0.02, 0.85)); gt.gradient.set_color(1, Color(0.01, 0.015, 0.02, 0.0)); gr.texture = gt; gr.stretch_mode = TextureRect.STRETCH_SCALE; gr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; gr.mouse_filter = Control.MOUSE_FILTER_IGNORE; page.add_child(gr); gr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); gr.anchor_right = 0.62; gr.offset_right = 0
	if in_pause: var d := ColorRect.new(); d.color = Color(0, 0, 0, 0.45); d.mouse_filter = Control.MOUSE_FILTER_IGNORE; page.add_child(d); d.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	match n:
		"main": _p_main()
		"play": _p_play()
		"camp": _p_camp()
		"cards": _p_cards()
		"rec": _p_rec()
		"gear": _p_gear()
		"shop": _p_shop()
		"set": _p_set()
		"info": _p_info()
		"mp": _p_mp()
		"pause": _p_pause()
	_gun_preview()

func _head(s: String, back: String) -> void:
	var l := _lbl(s, 76, WHITE, HUD.FB); l.position = Vector2(110, 60); page.add_child(l)
	var b := _btn("‹  ZURÜCK" if back != "resume" else "WEITERSPIELEN", func(): Settings.save_cfg(); net.tell_look(); _open(back), 28, 200); page.add_child(b); b.anchor_top = 1; b.anchor_bottom = 1; b.offset_left = 110; b.offset_top = -110; b.offset_bottom = -55

func _caption(txt: String, pos: Vector2, pt: int, color: Color, font: Font = HUD.FS) -> Label:
	var label := _lbl(txt, pt, color, font)
	label.position = pos
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(label)
	return label

func _p_main() -> void:
	var arena: String = Maps.LIST[clampi(Settings.map, 0, Maps.LIST.size() - 1)].name
	_caption("TERMINAL    /    " + arena.to_upper(), Vector2(110, 48), 26, ICE)
	_caption("IRONCLAD", Vector2(102, 90), 148, WHITE, HUD.FB)
	var m := VBoxContainer.new()
	m.position = Vector2(110, 295)
	m.add_theme_constant_override("separation", 7)
	page.add_child(m)
	var featured := _btn("", func(): Settings.mode = 2; _open("play"), 32, 585)
	featured.name = "Ueberleben"
	featured.tooltip_text = "Überleben einrichten"
	var surface: StyleBoxFlat = thm.get_stylebox("normal", "Button").duplicate()
	surface.bg_color = Color("#11343feb")
	surface.border_color = ICE
	surface.border_width_left = 6
	featured.add_theme_stylebox_override("normal", surface)
	featured.custom_minimum_size.y = 119
	m.add_child(featured)
	var top := _lbl("ÜBERLEBEN", 48, ICE, HUD.FB)
	top.position = Vector2(24, 9)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	featured.add_child(top)
	var sub := _lbl("WELLENMODUS    /    REKORD  %02d    /    EINRICHTEN  ›" % Settings.best_wave, 21, WHITE, HUD.FS)
	sub.position = Vector2(26, 74)
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	featured.add_child(sub)
	m.add_child(_btn("MIT FREUNDEN SPIELEN", func(): _open("mp"), 36))
	m.add_child(_btn("GEFECHT STARTEN", func(): _open("play"), 36))
	m.add_child(_btn("KAMPAGNE", func(): _open("camp"), 36))
	m.add_child(_btn("AUSRÜSTUNG", func(): tab = 0; _open("gear"), 31))
	m.add_child(_btn("SOLDATENAKTE", func(): _open("rec"), 31))
	m.add_child(_btn("EINSTELLUNGEN", func(): _open("set"), 31))
	m.add_child(_btn("STEUERUNG UND MITWIRKENDE", func(): _open("info"), 28))
	m.add_child(_btn("BEENDEN", func(): Settings.save_cfg(); get_tree().quit(), 28))
	var s := VBoxContainer.new(); var pn := PanelContainer.new(); var ps := StyleBoxFlat.new(); ps.bg_color = Color(0.02, 0.03, 0.04, 0.66); ps.border_color = GOLD; ps.border_width_top = 2; ps.set_content_margin_all(24); pn.add_theme_stylebox_override("panel", ps); page.add_child(pn); pn.add_child(s)
	pn.anchor_left = 1; pn.anchor_right = 1; pn.offset_left = -520; pn.offset_right = -110; pn.offset_top = 60; s.custom_minimum_size.x = 360
	s.add_child(_lbl("%s   %d" % [Rec.rank().to_upper(), Settings.level()], 42, GOLD, HUD.FB)); var pb := ProgressBar.new(); pb.max_value = 1; pb.value = Settings.level_frac(); pb.show_percentage = false; pb.custom_minimum_size.y = 8
	var f := StyleBoxFlat.new(); f.bg_color = GOLD; var bg := StyleBoxFlat.new(); bg.bg_color = Color(1, 1, 1, 0.18); pb.add_theme_stylebox_override("fill", f); pb.add_theme_stylebox_override("background", bg); s.add_child(pb)
	if Settings.title >= 0 or Settings.prestige: s.add_child(_lbl((Rec.FEATS[Settings.title][0] if Settings.title >= 0 else "") + ("   Prestige %d" % Settings.prestige if Settings.prestige else ""), 24, WHITE, HUD.FS))
	s.add_child(_lbl("%d Abschüsse   %d Siege" % [Settings.total_kills, Settings.wins], 25, DIM)); s.add_child(_lbl("Version %d%s" % [Engine.get_meta("version", 0), "   " + str(Engine.get_meta("update_note", "")) if Engine.get_meta("update_note", "") else ""], 21, DIM))
	var gp := Control.new(); gp.custom_minimum_size.y = 14; s.add_child(gp); _daily(s)
	Game.Orders.fill(); var gap := Control.new(); gap.custom_minimum_size.y = 14; s.add_child(gap); s.add_child(_lbl("AUFTRÄGE", 32, GOLD, HUD.FB))
	for q in Settings.orders:
		var d: Array = Game.Orders.LIST[q[0]]; var tl := _lbl(Game.Orders.text(q), 24, WHITE, HUD.FS); tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; tl.custom_minimum_size.x = 360; var g2 := Control.new(); g2.custom_minimum_size.y = 2; s.add_child(g2); s.add_child(tl)
		var b2: ProgressBar = pb.duplicate(); b2.max_value = d[2]; b2.value = q[1]; b2.custom_minimum_size.y = 5; s.add_child(b2); s.add_child(_lbl("%d von %d     +%d EP" % [q[1], d[2], d[3]], 20, DIM))

func _p_play() -> void:
	_head("GEFECHT", "main"); var v := _panel(Vector2(110, 180), Vector2(880, 0))
	var info := _lbl("", 25, DIM); var tx := ["Zwei Teams, sechs gegen sechs. Wer zuerst 50 Abschüsse hat, gewinnt.", "Erobere die Punkte A, B und C und halte sie. Jeder gehaltene Punkt bringt laufend Zähler bis 150.", "Drei schnelle Abschüsse bringen allen 100 $. Rüste zwischen Wellen nach. Jede fünfte Welle bringt schwere Gegner." + ("  Dein Rekord: Welle %d." % Settings.best_wave if Settings.best_wave else ""), "Duell ohne Team. Wer zuerst 15 Abschüsse hat, gewinnt. Allein spielst du gegen einen Bot.", "Acht Spieler, keine Teams. Wer zuerst 20 Abschüsse hat, gewinnt.", "Gefallene lassen Marken fallen. Nur eingesammelte Marken zählen, eigene Marken verweigern dem Gegner den Punkt. Ziel sind 30.", "Ein Stützpunkt, der jede Minute wandert. Wer ihn allein hält, bekommt jede Sekunde einen Punkt. Ziel sind 150.", "Jeder gegen jeden. Alle starten mit der Pistole, jeder Abschuss bringt die nächste von 14 Waffen. Ein Messertreffer stuft das Opfer zurück."]
	_pick(v, "MODUS", MODI, Settings.mode, func(i): Settings.mode = i; info.text = tx[i]); info.text = tx[Settings.mode]; info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; info.custom_minimum_size.y = 64; v.add_child(info)
	_pick(v, "KARTE", Maps.LIST.map(func(q): return q.name), Settings.map, func(i): Settings.map = i; _open.call_deferred("play"))
	_pick(v, "GEGNER", DIFFS, Settings.diff, func(i): Settings.diff = i)
	_pick(v, "TAGESZEIT", Maps.LIST[Settings.map].times, int(Settings.night), func(i): Settings.night = i == 1; world.set_time(Settings.night))
	var sp := Control.new(); sp.custom_minimum_size.y = 12; v.add_child(sp); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10); v.add_child(h)
	h.add_child(_btn("EINSATZ BEGINNEN", func(): _start({mode = Settings.mode, map = Settings.map, night = Settings.night, rules = Settings.rules, mu = Settings.rules.mu}), 44, 480)); h.add_child(_btn("AUSRÜSTUNG", func(): tab = 0; _open("gear"), 30, 280))

	_rules(_panel(Vector2(1020, 180), Vector2(790, 0)))

const Mut := preload("res://scripts/mutators.gd")
func _rules(v: VBoxContainer) -> void:
	var R: Dictionary = Settings.rules; v.add_child(_lbl("EIGENE REGELN", 30, GOLD, HUD.FB))
	if Settings.mode in Game.DUO:
		_slide(v, "Verbündete", 0, 9, 1, R.mates, "%d", func(x): R.mates = int(x)); _slide(v, "Gegner", 1, 12, 1, R.foes, "%d", func(x): R.foes = int(x))
	if not Settings.mode in [2, 7]:
		_pick(v, "PUNKTE ZUM SIEG", ["Halb so viele", "Normal", "Doppelt"], R.lim, func(i): R.lim = i); _pick(v, "ZEIT", ["Kurz", "Normal", "Lang"], R.time, func(i): R.time = i)
	if Settings.mode != 2: _pick(v, "WARTEN NACH DEM TOD", ["Gar nicht", "Normal", "Doppelt"], R.wait, func(i): R.wait = i)
	v.add_child(_lbl("SPIELVARIANTEN", 22, DIM)); var g := GridContainer.new(); g.columns = 5; g.add_theme_constant_override("h_separation", 5); g.add_theme_constant_override("v_separation", 5); v.add_child(g); var bs := {}
	var tx := _lbl("Beliebig mischen. Fahre mit der Maus über eine Variante, um mehr zu erfahren.", 23, DIM); tx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; tx.custom_minimum_size = Vector2(730, 62)
	for q in Mut.LIST:
		var b := _btn(q[1], func(): Mut.toggle(R.mu, q[0]); for k in bs: bs[k].set_pressed_no_signal(R.mu.has(k)), 19, 143); b.custom_minimum_size.y = 42; b.alignment = HORIZONTAL_ALIGNMENT_CENTER; b.toggle_mode = true; b.button_pressed = R.mu.has(q[0]); bs[q[0]] = b; g.add_child(b); b.mouse_entered.connect(func(): tx.text = q[1] + ": " + q[2])
	v.add_child(tx); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10); v.add_child(h)
	h.add_child(_btn("WÜRFELN", func(): var r := RandomNumberGenerator.new(); r.randomize(); R.mu = Mut.roll(r, 3); _open.call_deferred("play"), 28, 200)); h.add_child(_btn("ZURÜCKSETZEN", func(): Settings.rules = {foes = 6, mates = 5, lim = 1, time = 1, wait = 1, mu = []}; _open.call_deferred("play"), 28, 240))

## Tageseinsatz: jeden Tag ein festes Gefecht mit zwei Varianten
func _daily(s: Control) -> void:
	var d := Mut.daily(); var ok := Mut.daily_done(); s.add_child(_lbl("TAGESEINSATZ", 32, GOLD, HUD.FB)); s.add_child(_lbl(d.name, 28, WHITE, HUD.FS))
	var l := _lbl("%s, %s. %s." % [MODI[d.mode], Maps.LIST[d.map].name, Mut.names(d.mu)], 22, DIM); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = 360; s.add_child(l)
	if ok: s.add_child(_lbl("Geschafft. Serie: %d %s" % [Settings.daily_run, "Tag" if Settings.daily_run == 1 else "Tage"], 22, GOLD))
	s.add_child(_btn("NOCH MAL" if ok else "STARTEN   +2000 EP", func(): _start(d), 26, 360))

const Rec := preload("res://scripts/record.gd")
var rec_tab := 0
func _p_rec() -> void:
	_head("SOLDATENAKTE", "main"); Rec.check(null)
	var tb := HBoxContainer.new(); tb.position = Vector2(110, 176); tb.add_theme_constant_override("separation", 8); page.add_child(tb); var TB := ["STATISTIK", "MEDAILLEN", "ERFOLGE", "BELOHNUNGEN"]
	for i in 4: var b := _btn(TB[i], func(): rec_tab = i; _open.call_deferred("rec"), 28, 210); b.alignment = HORIZONTAL_ALIGNMENT_CENTER; b.toggle_mode = true; b.button_pressed = i == rec_tab; tb.add_child(b)
	var at := Vector2(110, 262)
	match rec_tab:
		0:
			var st: Dictionary = Settings.stats; var k := Settings.total_kills; var d := int(st.get("deaths", 0)); var tm := int(st.get("time", 0)); var fav := ""; var fn := 0
			for id in Settings.wkills: if Settings.wkills[id] > fn and Weapons.LIST.has(id): fn = Settings.wkills[id]; fav = Weapons.LIST[id].name
			var g := _panel(at, Vector2(800, 0)); g.add_child(_lbl("%s, STUFE %d%s" % [Rec.rank().to_upper(), Settings.level(), ", PRESTIGE %d" % Settings.prestige if Settings.prestige else ""], 34, GOLD, HUD.FB))
			for q in [["Gefechte", st.get("games", 0)], ["Siege", Settings.wins], ["Spielzeit", "%d h %02d min" % [tm / 3600, tm / 60 % 60]], ["Abschüsse", k], ["Tode", d], ["Abschüsse je Tod", "%.2f" % (float(k) / maxi(d, 1))]]: _row(g, q[0], str(q[1]))
			var t := _panel(Vector2(940, 262), Vector2(800, 0)); t.add_child(_lbl("BESTLEISTUNGEN", 34, GOLD, HUD.FB))
			for q in [["Trefferquote", "%d %%" % roundi(100.0 * st.get("hits", 0) / maxi(st.get("shots", 0), 1))], ["Kopfschüsse", st.get("heads", 0)], ["Beste Serie", st.get("best", 0)], ["Weitester Abschuss", "%d m" % st.get("far", 0)], ["Höchste Welle", Settings.best_wave], ["Lieblingswaffe", "%s (%d)" % [fav, fn] if fav else "keine"]]: _row(t, q[0], str(q[1]))
			var pr := _panel(Vector2(110, 690), Vector2(1630, 0)); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 30); pr.add_child(h); var ok: bool = Settings.level() >= Rec.TOP
			var l := _lbl("PRESTIGE: Ab Stufe %d kannst du von vorn beginnen. Deine Freischaltungen bleiben, und exklusive Belohnungen kommen dazu." % Rec.TOP, 25); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = 1180; h.add_child(l)
			var b := _btn("AUFSTEIGEN" if ok else "NOCH %d STUFEN" % (Rec.TOP - Settings.level()), func(): Rec.prestige(); _open.call_deferred("rec"), 32, 330); b.disabled = not ok; b.modulate.a = 1.0 if ok else 0.5; h.add_child(b)
		1:
			var g := _panel(at, Vector2(1630, 0)); var gr := GridContainer.new(); gr.columns = 6; gr.add_theme_constant_override("h_separation", 10); gr.add_theme_constant_override("v_separation", 8); g.add_child(gr)
			var tx := _lbl("Fahre mit der Maus über eine Medaille, um zu sehen, wofür es sie gibt.", 25, DIM); g.add_child(tx)
			for id in Rec.MEDALS:
				var n := int(Settings.medals.get(id, 0)); var x := Control.new(); x.custom_minimum_size = Vector2(252, 130); x.mouse_filter = Control.MOUSE_FILTER_STOP; gr.add_child(x); x.mouse_entered.connect(func(): tx.text = "%s: %s." % [Rec.MEDALS[id][0], Rec.MEDALS[id][1]])
				x.draw.connect(func(): Rec.badge(x, Vector2(126, 46), 40, id, 1.0 if n else 0.45, n > 0); for q in [[Rec.MEDALS[id][0], HUD.FS, 22, 108, WHITE if n else DIM], ["%d mal" % n if n else "offen", HUD.FM, 19, 128, GOLD if n else DIM]]: var w: float = q[1].get_string_size(q[0], 0, -1, q[2]).x; x.draw_string(q[1], Vector2(126 - w * 0.5, q[3]), q[0], 0, -1, q[2], q[4]))
		2:
			var g := _panel(at, Vector2(1630, 0)); g.add_child(_lbl("Geschaffte Erfolge kannst du anklicken und als Titel tragen.", 24, DIM)); var gr := GridContainer.new(); gr.columns = 3; gr.add_theme_constant_override("h_separation", 10); gr.add_theme_constant_override("v_separation", 6); g.add_child(gr)
			for i in Rec.FEATS.size():
				var q: Array = Rec.FEATS[i]; var ok: bool = Settings.feats.has(i); var n: int = mini(Rec.stat(q[2]), q[3]); var b := _btn("", func(): Settings.title = -1 if Settings.title == i else i; _open.call_deferred("rec"), 26, 518); b.custom_minimum_size.y = 62; b.toggle_mode = true; b.button_pressed = Settings.title == i; b.disabled = not ok; gr.add_child(b)
				b.draw.connect(func(): b.draw_string(HUD.FB, Vector2(18, 28), q[0], 0, -1, 26, GOLD if ok else WHITE); b.draw_string(HUD.FM, Vector2(18, 51), Rec.text(q), 0, -1, 20, DIM); var s := "GESCHAFFT" if ok else "%d/%d" % [n, q[3]]; b.draw_string(HUD.FM, Vector2(500 - HUD.FM.get_string_size(s, 0, -1, 19).x, 27), s, 0, -1, 19, GOLD if ok else DIM); if not ok: b.draw_rect(Rect2(18, 57, 482, 3), Color(1, 1, 1, 0.12)); b.draw_rect(Rect2(18, 57, 482.0 * n / q[3], 3), GOLD))
		3:
			for z in 2:
				var L: Array = [Rec.TRACERS, Rec.KILLFX][z]; var g := _panel(at + Vector2(z * 830, 0), Vector2(800, 0)); g.add_child(_lbl(["LEUCHTSPUR DEINER KUGELN", "EFFEKT BEI ABSCHÜSSEN"][z], 30, GOLD, HUD.FB))
				for i in L.size():
					var q: Array = L[i]; var ok: bool = Rec.open_(q); var cur: int = [Settings.tracer, Settings.killfx][z]; var b := _btn(q[0] + ("" if ok else "        " + Rec.need(q)), _reward.bind(z, i), 28, 740); b.toggle_mode = true; b.button_pressed = i == cur; b.disabled = not ok; b.modulate.a = 1.0 if ok else 0.5; b.custom_minimum_size.y = 54; g.add_child(b)
					if z == 0 and i: b.draw.connect(func(): for s in 24: b.draw_rect(Rect2(500 + s * 9, 25, 9, 4), Color(Color.from_hsv(s / 24.0, 0.85, 1.0) if q[1].a == 0.5 else q[1], s / 24.0)))
func _reward(z: int, i: int) -> void:
	if z == 0: Settings.tracer = i
	else: Settings.killfx = i
	_open.call_deferred("rec")
func _row(p: Control, a: String, b: String) -> void:
	var h := HBoxContainer.new(); p.add_child(h); var l := _lbl(a, 28, DIM); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(l); h.add_child(_lbl(b, 30, WHITE, HUD.FS))

var mis := -1
const Camp := preload("res://scripts/campaign.gd")
func _p_camp() -> void:
	var L: Array = Camp.M.LIST
	if mis < 0:
		mis = 0
		for i in L.size(): if Camp.open_(i): mis = i
	_head("OPERATION EISENWOLF", "main"); var v := VBoxContainer.new(); v.position = Vector2(110, 180); v.add_theme_constant_override("separation", 7); page.add_child(v); var sum := 0
	for i in L.size():
		var s: Dictionary = Camp.save(i); var op: bool = Camp.open_(i); sum += s.stars
		var b := _btn("%d   %s" % [i + 1, L[i].name if op else "Gesperrt"], func(): mis = i; _open.call_deferred("camp"), 32, 560); b.toggle_mode = true; b.button_pressed = i == mis; b.disabled = not op; b.modulate.a = 1.0 if op else 0.45; b.custom_minimum_size.y = 74; v.add_child(b)
		b.draw.connect(func(): if op: for k in 3: Camp.star(b, Vector2(b.size.x - 100 + k * 32, b.size.y * 0.5), 13, GOLD if k < s.stars else Color(1, 1, 1, 0.16)))
	v.add_child(_lbl("%d von %d Sternen" % [sum, L.size() * 3], 25, DIM))
	var m: Dictionary = L[mis]; var sv_: Dictionary = Camp.save(mis); var p := _panel(Vector2(720, 180), Vector2(1040, 0)); p.add_child(_lbl("MISSION %d" % (mis + 1), 26, GOLD, HUD.FB)); p.add_child(_lbl(m.name.to_upper(), 62, WHITE, HUD.FB)); p.add_child(_lbl("   ".join(PackedStringArray(m.place)), 23, DIM))
	var tx := _lbl(m.brief, 27); tx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; tx.custom_minimum_size.x = 980; p.add_child(tx)
	_pick(p, "SCHWIERIGKEIT", DIFFS, Settings.diff, func(i): Settings.diff = i)
	if sv_.done: p.add_child(_lbl("Bestzeit %d:%02d, Zielzeit %d:%02d, geschafft auf %s" % [sv_.best / 60, sv_.best % 60, int(m.par) / 60, int(m.par) % 60, DIFFS[maxi(sv_.diff, 0)]], 24, GOLD))
	else: p.add_child(_lbl("Sterne gibt es fürs Schaffen, ohne Fehlversuch und unter %d:%02d Minuten." % [int(m.par) / 60, int(m.par) % 60], 24, DIM))
	for k in m.intel.size():
		var it := _lbl(("Fundstück %d:  " % (k + 1)) + (m.intel[k][1] if sv_.intel & (1 << k) else "noch nicht gefunden"), 23, WHITE if sv_.intel & (1 << k) else DIM); it.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; it.custom_minimum_size.x = 980; p.add_child(it)
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10); p.add_child(h); h.add_child(_btn("MISSION STARTEN", func(): _start({mode = Game.CAMP, map = m.map, night = m.night, mission = mis}), 42, 460)); h.add_child(_btn("AUSRÜSTUNG", func(): tab = 0; _open("gear"), 30, 280))

func _p_gear() -> void:
	_head("KLASSE ÄNDERN" if in_pause else "AUSRÜSTUNG", ("mp" if net.active else "main") if not in_pause else ("resume" if quick else "pause"))
	Settings.keep_class()
	var ch := HBoxContainer.new(); ch.position = Vector2(700, 78); ch.add_theme_constant_override("separation", 6); page.add_child(ch)
	for i in 3: var b := _btn("KLASSE %d" % (i + 1), func(): Settings.use_class(i); _open("gear"), 28); b.toggle_mode = true; b.button_pressed = Settings.cls == i; ch.add_child(b)
	var t := HBoxContainer.new(); t.position = Vector2(110, 165); t.add_theme_constant_override("separation", 6); page.add_child(t)
	for i in 2: var b := _btn(["PRIMÄRWAFFE", "ZWEITWAFFE"][i], func(): tab = i; _open("gear"), 28); b.toggle_mode = true; b.button_pressed = tab == i; t.add_child(b)
	var t2 := HBoxContainer.new(); t2.position = Vector2(110, 225); t2.add_theme_constant_override("separation", 6); page.add_child(t2)
	for i in 5: var b := _btn(["WAFFE", "AUFSÄTZE", "TARNUNG", "SOLDAT", "SPEZIAL"][i], func(): gear_tab = i; _open("gear"), 28); b.toggle_mode = true; b.button_pressed = gear_tab == i; t2.add_child(b)
	var sc := ScrollContainer.new(); page.add_child(sc); sc.anchor_bottom = 1; sc.offset_left = 110; sc.offset_top = 295; sc.offset_right = 640; sc.offset_bottom = -135; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.add_theme_constant_override("separation", 5); sc.add_child(v)
	[_weapons, _attachments, _camos, _soldier, _specials][gear_tab].call(v)
	var st := _panel(Vector2.ZERO, Vector2(480, 0)); st.name = "Stats"; var pc: Control = st.get_parent(); pc.name = "StatsP"; pc.anchor_left = 1; pc.anchor_right = 1; pc.offset_left = -590; pc.offset_right = -110; pc.offset_top = 165; pc.visible = gear_tab != 3; _stats()
var gear_tab := 0
func _sel() -> String: return Settings.primary if tab == 0 else Settings.secondary

func _weapons(v: VBoxContainer) -> void:
	var last := ""; var sel := _sel()
	for id in (Weapons.primaries() if tab == 0 else Weapons.secondaries()):
		var w: Dictionary = Weapons.LIST[id]
		if w.cls != last: last = w.cls; v.add_child(_lbl({"Sturmgewehr": "STURMGEWEHRE", "Kampfgewehr": "KAMPFGEWEHRE", "Maschinenpistole": "MASCHINENPISTOLEN", "Schrotflinte": "SCHROTFLINTEN", "Scharfschützengewehr": "SCHARFSCHÜTZENGEWEHRE", "Pistole": "PISTOLEN", "Leichtes MG": "LEICHTE MASCHINENGEWEHRE", "Präzisionsgewehr": "PRÄZISIONSGEWEHRE", "Granatwerfer": "GRANATWERFER"}[last], 21, GOLD, HUD.FS))
		var b := _btn(w.name, func():
			if tab == 0: Settings.primary = id
			else: Settings.secondary = id
			for q in v.get_children():
				if q is Button: q.button_pressed = q.get_meta("id") == id
			_stats(); _gun_preview(), 29)
		b.set_meta("id", id); b.toggle_mode = true; b.button_pressed = id == sel; b.icon = load("res://assets/icons/%s.png" % id); b.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT; b.add_theme_constant_override("icon_max_width", 150); b.custom_minimum_size.y = 58; v.add_child(b)

func _attachments(v: VBoxContainer) -> void:
	var id := _sel(); var opt := Weapons.options(id)
	for i in 5:
		if opt[i].is_empty(): continue
		v.add_child(_lbl(Weapons.SLOTS[i], 21, GOLD, HUD.FS)); var L := []
		for k: String in [""] + opt[i]:
			var b := _btn("", func():
				Settings.set_att(id, i, k)
				for q in L: q.button_pressed = q.get_meta("k") == k
				_stats(); _gun_preview())
			b.set_meta("k", k); b.toggle_mode = true; b.button_pressed = Settings.att(id)[i] == k; b.custom_minimum_size.y = 58 if k else 42; L.append(b); v.add_child(b)
			var x := VBoxContainer.new(); x.mouse_filter = Control.MOUSE_FILTER_IGNORE; x.add_theme_constant_override("separation", -4); x.alignment = BoxContainer.ALIGNMENT_CENTER; b.add_child(x); x.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); x.offset_left = 22
			x.add_child(_lbl(Weapons.att_name(id, i, k), 26, WHITE, HUD.FS))
			if k: x.add_child(_lbl(Weapons.ATT[i][k].info, 19, DIM))

func _swatch(cols: Array) -> Texture2D:
	var im := Image.create(66, 34, false, Image.FORMAT_RGB8)
	for i in 3: im.fill_rect(Rect2i(i * 22, 0, 22, 34), cols[i])
	return ImageTexture.create_from_image(im)
const CAMO_COLS := [["16181b", "2a2c30", "45484d"], ["94805f", "6b5539", "b39d75"], ["3d4a2c", "20231c", "5e5639"], ["5f6368", "2f3236", "989ca1"], ["93141a", "1c1a1a", "4a0c0e"], ["f5c76a", "d9a441", "ffe09c"], ["cfd6dc", "9aa5af", "eef2f5"], ["626847", "3a4029", "8d8965"], ["5a6880", "2b3547", "95a5b8"], ["dd8a1e", "1a1a1a", "dd8a1e"], ["202326", "3a3e42", "17191b"], ["2b3036", "2fc4ea", "3b424a"], ["55585e", "bcbfc4", "77797e"], ["1b1614", "ff5a14", "ffb648"], ["1b1140", "8a2fc0", "2f6ad0"], ["95562a", "5e3118", "7c7c78"], ["1f7a45", "0c2b19", "c9a838"], ["303b3e", "e09a45", "303b3e"], ["1c1a22", "ff3fae", "1c1a22"], ["9cc3dc", "e8f6ff", "6fa3c4"]]
const SUIT_COLS := [["a89a78", "7c6f50", "5a5a42"], ["1c1e22", "111111", "2b2d31"], ["a08a66", "7c6748", "bca986"], ["cdd3d8", "a0a9b1", "e4e8eb"], ["58633f", "2f3821", "7c7c5a"], ["656a6e", "3a3c3f", "92959a"], ["85161a", "1d1212", "50100f"], ["4a5a76", "263044", "8291a4"], ["3a3632", "cda048", "262320"], ["c97a1c", "161616", "c97a1c"]]
func _grid(v: VBoxContainer, title: String, names: Array, cols: Array, cur: int, cb: Callable) -> void:
	v.add_child(_lbl(title, 21, GOLD, HUD.FS)); var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 5); g.add_theme_constant_override("v_separation", 5); v.add_child(g)
	for i in names.size():
		var b := _btn(names[i], func(): cb.call(i); for q in g.get_children(): q.button_pressed = q.get_index() == i, 24); b.toggle_mode = true; b.button_pressed = i == cur; b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.custom_minimum_size = Vector2(250, 52); b.clip_text = true
		if cols: b.icon = _swatch(cols[i].map(func(h): return Color.html(h))); b.add_theme_constant_override("icon_max_width", 44); b.add_theme_constant_override("h_separation", 12)
		g.add_child(b)
func _specials(v: VBoxContainer) -> void:
	var L: Array = Game.Special.LIST; v.add_child(_lbl("SPEZIALAUSRÜSTUNG, TASTE " + Settings.key("special"), 21, GOLD, HUD.FS))
	for i in L.size():
		var b := _btn("", func(): Settings.special = i; for q in v.get_children(): if q is Button: q.set_pressed_no_signal(q.get_index() == i + 1), 26); b.toggle_mode = true; b.button_pressed = Settings.special == i; b.custom_minimum_size.y = 98; v.add_child(b)
		var x := VBoxContainer.new(); x.mouse_filter = Control.MOUSE_FILTER_IGNORE; x.add_theme_constant_override("separation", -2); x.alignment = BoxContainer.ALIGNMENT_CENTER; b.add_child(x); x.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); x.offset_left = 22; x.offset_right = -14
		x.add_child(_lbl(L[i][1], 27, WHITE, HUD.FS)); var t := _lbl(L[i][2] + " Lädt %d Sekunden." % L[i][3], 19, DIM); t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; x.add_child(t)
func _camos(v: VBoxContainer) -> void:
	_grid(v, "WAFFENTARNUNG", Weapons.CAMOS, CAMO_COLS, Settings.camo, func(i): Settings.camo = i; _gun_preview())
func _soldier(v: VBoxContainer) -> void:
	_grid(v, "SOLDAT", Weapons.SOLDIERS, [], Settings.skin, func(i): Settings.skin = i; _gun_preview())
	_grid(v, "UNIFORM", Weapons.SUITS, SUIT_COLS, Settings.suit, func(i): Settings.suit = i; _gun_preview())
	var l := _lbl("Die Uniform siehst du an deinen Armen. Modell und Uniform sehen deine Mitspieler.", 21, DIM); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = 480; v.add_child(l)

func _soldier_preview() -> void:
	gun_n = Node3D.new(); rig.add_child(gun_n); var q: Array = Bot.SKINS[Settings.skin]; var m: Node3D = Lib.scene("chars/" + q[0]).instantiate(); gun_n.add_child(m)
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		for i in mi.mesh.get_surface_count():
			var mn := mi.mesh.surface_get_material(i).resource_name
			if "opacity" in mn or "knife" in mn: var tr := StandardMaterial3D.new(); tr.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; tr.albedo_color = Color(0.02, 0.02, 0.025, 0.55 if "opacity" in mn else 0.0); mi.set_surface_override_material(i, tr)
			else: mi.set_surface_override_material(i, Lib.char_material(mn, false, Color.WHITE, Settings.suit))
	var an := AnimationPlayer.new(); m.add_child(an); an.root_node = an.get_path_to(m); an.add_animation_library("", Bot._lib()); an.play("idle")
	m.scale = Vector3.ONE * 0.46; m.position = Vector3(0, -0.44, 0); gun_n.set_meta("soldier", true)

func _stats() -> void:
	var v := page.find_child("Stats", true, false) as VBoxContainer
	if not v: return
	for q in v.get_children(): q.queue_free()
	var id := _sel(); var w := Weapons.eff(id, Settings.att(id)); var o: Dictionary = Weapons.LIST[id]
	if in_pause: var ic := TextureRect.new(); ic.texture = load("res://assets/icons/%s.png" % id); ic.custom_minimum_size = Vector2(420, 120); ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; v.add_child(ic)
	v.add_child(_lbl(w.name.to_upper(), 46, WHITE, HUD.FB)); v.add_child(_lbl(w.cls, 25, DIM))
	var rk := Game.Orders.rank(id); var kn := int(Settings.wkills.get(id, 0)); v.add_child(_lbl("%s     %d Abschüsse%s" % [Game.Orders.RANKS[rk], kn, ", nächster Rang bei %d" % Game.Orders.TIERS[rk + 1] if rk < 4 else ""], 22, Game.Orders.COLS[rk], HUD.FS))
	var pel: int = w.get("pellets", 1)
	# [Name, Balken je Fassung, Anzeige]
	for q in [["Schaden", func(x): return x.dmg * pel / 150.0, str(w.dmg) + (" × %d" % pel if pel > 1 else "")], ["Feuerrate", func(x): return x.rpm / 1100.0, "%d/min" % w.rpm], ["Reichweite", func(x): return x.r1 / 130.0, "%d m" % w.r1], ["Rückstoßkontrolle", func(x): return 1.0 - (x.rec[0] + x.rec[1]) / (1.0 + x.rec[0] + x.rec[1]), ""], ["Genauigkeit Hüfte", func(x): return 1.0 - x.hip / 8.0, ""], ["Beweglichkeit", func(x): return (x.move - 0.75) / 0.35, "%d %%" % roundi(w.move * 100)], ["Zielen", func(x): return 1.0 - x.ads / 0.55, "%d ms" % roundi(w.ads * 1000)], ["Nachladen", func(x): return 1.0 - x.reload / 4.2, ("%.1f s" % w.reload).replace(".", ",")], ["Magazin", func(x): return x.mag / 45.0, str(w.mag)]]:
		var a: float = clampf(q[1].call(o), 0.04, 1); var b: float = clampf(q[1].call(w), 0.04, 1); var up := b > a + 0.002; var dn := b < a - 0.002; var col := Color(0.45, 0.9, 0.45) if up else (Color(1, 0.42, 0.32) if dn else WHITE)
		var h := HBoxContainer.new(); v.add_child(h); var l := _lbl(q[0], 24, DIM); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(l); h.add_child(_lbl(q[2] + ("  +" if up else ("  −" if dn else "")), 24, col, HUD.FS))
		var pb := Control.new(); pb.custom_minimum_size = Vector2(420, 6); v.add_child(pb)
		pb.draw.connect(func():
			var W := pb.size.x; pb.draw_rect(Rect2(0, 0, W, 6), Color(1, 1, 1, 0.15)); pb.draw_rect(Rect2(0, 0, W * minf(a, b), 6), GOLD)
			if up or dn: pb.draw_rect(Rect2(W * minf(a, b), 0, W * absf(b - a), 6), col))
	var names := []; var at := Settings.att(id)
	for i in 5: if at[i]: names.append(Weapons.att_name(id, i, at[i]))
	var nl := _lbl(", ".join(PackedStringArray(names)) if names else "Keine Aufsätze montiert", 22, DIM); nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; nl.custom_minimum_size.x = 420; v.add_child(nl)

var set_tab := 0
var binding := ""        # Aktion, die gerade eine neue Taste bekommt
const BINDS := [["fwd", "Vorwärts"], ["back", "Rückwärts"], ["left", "Links"], ["right", "Rechts"], ["jump", "Springen"], ["sprint", "Sprinten"], ["crouch", "Ducken und rutschen"], ["fire", "Schießen"], ["ads", "Zielen"], ["reload", "Nachladen"], ["melee", "Nahkampf"], ["use", "Benutzen, einsteigen"], ["frag", "Granate"], ["smoke", "Rauch"], ["special", "Spezialausrüstung"], ["mark", "Markieren"], ["w1", "Waffe 1"], ["w2", "Waffe 2"], ["loadout", "Klasse ändern"], ["light", "Lampe"], ["inspect", "Waffe betrachten"], ["ks1", "Belohnung 1"], ["ks2", "Belohnung 2"], ["ks3", "Belohnung 3"], ["ks4", "Belohnung 4"], ["ks5", "Belohnung 5"], ["ready", "Nächste Welle"], ["score", "Punktestand"]]
func _live() -> void:
	if game: game.hud.apply()
	for n in post.get_children(): Settings.apply_post(n.material)
func _p_set() -> void:
	_head("EINSTELLUNGEN", "pause" if in_pause else "main"); binding = ""
	var tb := HBoxContainer.new(); tb.position = Vector2(110, 176); tb.add_theme_constant_override("separation", 8); page.add_child(tb); var TB := ["GRAFIK", "SPIELGEFÜHL", "ANZEIGE", "TASTEN", "TON"]
	for i in TB.size(): var b := _btn(TB[i], func(): set_tab = i; Settings.save_cfg(); _open.call_deferred("set"), 28, 200); b.alignment = HORIZONTAL_ALIGNMENT_CENTER; b.toggle_mode = true; b.button_pressed = i == set_tab; tb.add_child(b)
	var a := Vector2(110, 262); var w := Vector2(800, 0); var z := Vector2(940, 262)
	match set_tab:
		0:
			var g := _panel(a, w); _pick(g, "QUALITÄT", QUAL, Settings.quality, func(i): Settings.quality = i; world.quality(i, get_viewport()))
			_slide(g, "Auflösung", 50, 100, 5, Settings.scale * 100, "%d %%", func(x): Settings.scale = x / 100.0; world.quality(Settings.quality, get_viewport()))
			_slide(g, "Sichtfeld", 70, 115, 1, Settings.fov_h, "%d°", func(x): Settings.fov_h = x)
			_slide(g, "Helligkeit", 70, 140, 1, Settings.gamma * 100, "%d %%", func(x): Settings.gamma = x / 100.0; _live())
			_slide(g, "Schärfe", 0, 200, 10, Settings.sharp * 100, "%d %%", func(x): Settings.sharp = x / 100.0; _live())
			var t := _panel(z, w); var FP := [0, 60, 90, 120, 144, 240]; _pick(t, "BILDRATE BEGRENZEN", ["Ohne", "60", "90", "120", "144", "240"], maxi(FP.find(Settings.fps_max), 0), func(i): Settings.fps_max = FP[i]; _window())
			_check(t, "Vollbild", Settings.fullscreen, func(x): Settings.fullscreen = x; _window()); _check(t, "VSync", Settings.vsync, func(x): Settings.vsync = x; _window()); _check(t, "Grafik automatisch an die Bildrate anpassen", Settings.auto_gfx, func(x): Settings.auto_gfx = x); _check(t, "Filmkorn", Settings.grain, func(x): Settings.grain = x; _live()); _check(t, "Bildrate anzeigen", Settings.show_fps, func(x): Settings.show_fps = x)
		1:
			var g := _panel(a, w); _slide(g, "Mausempfindlichkeit", 0.2, 6, 0.1, Settings.sens, "%.1f", func(x): Settings.sens = x); _slide(g, "Beim Zielen", 0.3, 1.6, 0.05, Settings.ads_sens, "%.2f", func(x): Settings.ads_sens = x)
			_slide(g, "Kamerawackeln", 0, 150, 5, Settings.shake * 100, "%d %%", func(x): Settings.shake = x / 100.0); _check(g, "Y-Achse umkehren", Settings.invert, func(x): Settings.invert = x)
			var t := _panel(z, w); _check(t, "Sprint umschalten statt halten", Settings.toggle_sprint, func(x): Settings.toggle_sprint = x); _check(t, "Zielen umschalten statt halten", Settings.toggle_ads, func(x): Settings.toggle_ads = x); _check(t, "Ducken umschalten statt halten", Settings.toggle_crouch, func(x): Settings.toggle_crouch = x); _check(t, "Leeres Magazin automatisch nachladen", Settings.auto_reload, func(x): Settings.auto_reload = x)
		2:
			var g := _panel(a, w); var pv := Control.new(); pv.custom_minimum_size = Vector2(0, 110); g.add_child(pv); var up := func(): pv.queue_redraw()
			pv.draw.connect(func(): pv.draw_rect(Rect2(Vector2.ZERO, pv.size), Color(0.23, 0.27, 0.30)); HUD.xh(pv, pv.size * 0.5, 22, Settings.XH_COLS[Settings.xh_col], 1.0))
			_pick(g, "FADENKREUZ", ["Kreuz", "Mit Punkt", "Punkt", "Kreis", "T-Form"], Settings.xh_style, func(i): Settings.xh_style = i; up.call()); _pick(g, "FARBE", ["Weiß", "Grün", "Cyan", "Gelb", "Pink"], Settings.xh_col, func(i): Settings.xh_col = i; up.call())
			_slide(g, "Größe", 40, 200, 10, Settings.xh_size * 100, "%d %%", func(x): Settings.xh_size = x / 100.0; up.call()); _slide(g, "Stärke", 50, 200, 10, Settings.xh_thick * 100, "%d %%", func(x): Settings.xh_thick = x / 100.0; up.call()); _check(g, "Öffnet sich beim Laufen und Schießen", Settings.xh_dyn, func(x): Settings.xh_dyn = x)
			var t := _panel(z, w); _pick(t, "FARBE FÜR GEGNER", ["Rot", "Magenta", "Gelb", "Grün"], Settings.foe_col, func(i): Settings.foe_col = i; HUD.RED = Settings.FOE_COLS[i]; _live())
			_slide(t, "Größe der Anzeigen", 75, 120, 5, Settings.hud_scale * 100, "%d %%", func(x): Settings.hud_scale = x / 100.0; _live()); _slide(t, "Deckkraft", 30, 100, 5, Settings.hud_alpha * 100, "%d %%", func(x): Settings.hud_alpha = x / 100.0; _live())
			_check(t, "Schadenszahlen", Settings.show_dmg, func(x): Settings.show_dmg = x); _check(t, "Trefferkreuz", Settings.show_hit, func(x): Settings.show_hit = x); _check(t, "Lebensbalken über Gegnern", Settings.show_bars, func(x): Settings.show_bars = x); _check(t, "Minikarte", Settings.show_map, func(x): Settings.show_map = x)
		3:
			var g := _panel(a, Vector2(1630, 0)); g.add_child(_lbl("Taste anklicken, dann die neue Taste oder Maustaste drücken. Esc bricht ab.", 24, DIM)); var gr := GridContainer.new(); gr.columns = 6; gr.add_theme_constant_override("h_separation", 14); gr.add_theme_constant_override("v_separation", 6); g.add_child(gr)
			for i in 10: for k in 3:
				if i + k * 10 >= BINDS.size(): gr.add_child(Control.new()); gr.add_child(Control.new()); continue
				var q: Array = BINDS[i + k * 10]; var l := _lbl(q[1], 25); l.custom_minimum_size.x = 245; gr.add_child(l); var b := _btn(Settings.key(q[0]), func(): pass, 23, 255); b.alignment = HORIZONTAL_ALIGNMENT_CENTER; b.custom_minimum_size.y = 46; gr.add_child(b)
				b.pressed.connect(func(): if binding == "": b.text = "TASTE DRÜCKEN"; b.modulate = GOLD; b.release_focus(); binding = q[0])
			g.add_child(_btn("ALLES ZURÜCKSETZEN", func(): Settings.keys = {}; Settings.actions(); _open.call_deferred("set"), 26, 320))
		4:
			var g := _panel(a, w); _slide(g, "Gesamtlautstärke", 0, 100, 1, Settings.vol_master * 100, "%d", func(x): Settings.vol_master = x / 100.0; Settings.apply_audio()); _slide(g, "Musik", 0, 100, 1, Settings.vol_music * 100, "%d", func(x): Settings.vol_music = x / 100.0; Settings.apply_audio())
			_slide(g, "Effekte", 0, 100, 1, Settings.vol_sfx * 100, "%d", func(x): Settings.vol_sfx = x / 100.0; Settings.apply_audio()); _slide(g, "Schüsse", 0, 100, 1, Settings.vol_guns * 100, "%d", func(x): Settings.vol_guns = x / 100.0; Settings.apply_audio()); _slide(g, "Trefferton", 0, 150, 5, Settings.vol_hit * 100, "%d", func(x): Settings.vol_hit = x / 100.0)

func _bind_input(e: InputEvent) -> void:
	var k := 0
	if e is InputEventKey and e.pressed and not e.echo: k = e.physical_keycode
	elif e is InputEventMouseButton and e.pressed: k = -e.button_index
	if k == 0: return
	get_viewport().set_input_as_handled()
	if k != KEY_ESCAPE: Settings.bind(binding, k); Settings.save_cfg()
	binding = ""; _open.call_deferred("set")

func _p_info() -> void:
	_head("STEUERUNG", "main"); var g := _panel(Vector2(110, 180), Vector2(780, 0)); var gr := GridContainer.new(); gr.columns = 4; gr.add_theme_constant_override("h_separation", 24); g.add_child(gr)
	for q in BINDS: gr.add_child(_lbl(Settings.key(q[0]).replace(" MAUSTASTE", " MAUS"), 23, GOLD, HUD.FS)); gr.add_child(_lbl(q[1], 23))
	var c := _panel(Vector2(920, 180), Vector2(820, 0)); c.add_child(_lbl("MITWIRKENDE", 30, GOLD, HUD.FB))
	var l := _lbl("Figuren und Bewegungen: Microsoft Rocketbox (MIT)\nSchussaufnahmen: Vincent Sevedge (CC BY 3.0), bearbeitet\nTexturen, Requisiten und Himmel: Poly Haven (CC0)\nWaffenmodelle: Flat Guns (CC0), überarbeitet\nWeitere Klänge: Kenney und OpenGameArt (CC0)\nSchrift: Barlow Condensed (SIL OFL)\nEngine: Godot 4.8 (MIT)\n\nAlle Waffen, Firmen und Orte sind erfunden.", 25, DIM); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = 760; c.add_child(l)

func _p_pause() -> void:
	var l := _lbl("PAUSE", 110, WHITE, HUD.FB); l.position = Vector2(110, 200); page.add_child(l); var m := VBoxContainer.new(); m.position = Vector2(110, 380); m.add_theme_constant_override("separation", 10); page.add_child(m)
	m.add_child(_btn("FORTSETZEN", _resume, 42, 440)); 
	if not game.sv and not (game.cp and game.cp.arms): m.add_child(_btn("KLASSE ÄNDERN", func(): tab = 0; quick = false; _open("gear"), 36, 440))
	m.add_child(_btn("EINSTELLUNGEN", func(): _open("set"), 36, 440)); 
	if not net.active: m.add_child(_btn("NEU STARTEN", func(): _end_game(); _start(last_cfg), 36, 440))
	m.add_child(_btn("GEFECHT VERLASSEN", func(): _end_game(); net.leave(); _menu(), 36, 440))

# ---------------------------------------------------------------- Ablauf
func _gun_preview() -> void:
	if gun_n: gun_n.queue_free(); gun_n = null
	if in_pause or game or not showing in ["main", "gear"]: return
	if showing == "gear" and gear_tab == 3: _soldier_preview(); return
	var id: String = Settings.secondary if showing == "gear" and tab == 1 else Settings.primary; var w := Weapons.eff(id, Settings.att(id))
	gun_n = Node3D.new(); rig.add_child(gun_n); var g = Lib.gun_model(w.file, Settings.camo); gun_n.add_child(g)
	Lib.attach(g, w, Settings.camo, false)
	if w.has("grip"):
		var rb = Lib.part(g, "Attach_Rail_Bottom"); var gm = Lib.gun_model(w.grip, Settings.camo); g.add_child(gm); gm.position = rb.position if rb else Vector3.ZERO
	var lo := Vector3.ONE * 9; var hi := -lo; var inv: Transform3D = g.global_transform.affine_inverse()
	for mi in g.find_children("*", "MeshInstance3D", true, false): var ab: AABB = (inv * mi.global_transform) * mi.get_aabb(); lo = lo.min(ab.position); hi = hi.max(ab.end); mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	var k := ((0.72 if showing == "main" else 0.6) if not w.has("pistol") else 0.5) / (hi.z - lo.z); g.scale = Vector3.ONE * k; g.position = -(lo + hi) * 0.5 * k

var last_cfg := {}
func _start(cfg := {}) -> void:
	if game: _end_game()
	last_cfg = cfg
	var night: bool = cfg.get("night", Settings.night)
	Settings.save_cfg(); fade.color.a = 1; await get_tree().process_frame; await get_tree().process_frame
	showing = ""
	if page: page.queue_free(); page = null
	if gun_n: gun_n.queue_free(); gun_n = null
	in_pause = false; get_tree().paused = false
	if cfg.get("map", Settings.map) != map_i:
		_loading(); await _load_map(cfg.get("map", Settings.map)); await _step(1.0, "Bereit"); loading.queue_free()
		if cfg.has("roster") and not net.active: _menu(); fade.color.a = 0; return
	music.stop(); rig.visible = false; post.visible = false
	world.reset_barrels(); world.set_time(night)
	game = Game.new(); game.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(game); game.map_i = map_i; game.start(world, cfg.get("mode", Settings.mode), cfg, net if cfg.has("roster") else null); game.finished.connect(func(): var story: bool = game.cp != null; _end_game(); _menu(); if story: mis = -1; _open("camp"))
	game.shop.connect(func(): _pause("shop"))
	game.cards.connect(func(): get_tree().create_timer(1.2, false).timeout.connect(func(): if game and game.sv and game.sv.ev.offer and page == null and game.player.alive: _pause("cards")))
	if game.sv: game.sv.changed.connect(func(): if page and showing == "shop" and in_pause: _shop_refresh.call_deferred())
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED; fpsw = [0.0, 0]
	create_tween().tween_property(fade, "color:a", 0.0, 0.7)
func _end_game() -> void:
	get_tree().paused = false; in_pause = false
	net.game = null
	if game: remove_child(game); game.queue_free(); game = null
func _menu() -> void:
	rig.visible = true; post.visible = true; cam.current = true; music.play(); _open("mp" if net.active or net_note else "main")
func _resume() -> void:
	if game: game.player.blocked = false; game.hud.visible = true
	if game and game.sv: game.sv.closed = Engine.get_process_frames()
	in_pause = false; get_tree().paused = false; page.queue_free(); page = null; Settings.save_cfg(); Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	quick = false
	if game: game.player.apply_loadout()
func _pause(to := "pause") -> void:
	if not game or in_pause or game.over: return
	if to == "shop": shop_scroll = 0; shop_tab = 0
	in_pause = true; get_tree().paused = not net.active; game.player.blocked = true; quick = to in ["gear", "shop"]; tab = 0; _open(to)

func _notification(w: int) -> void:
	if w == NOTIFICATION_APPLICATION_FOCUS_OUT and game and game.countdown < 4.0: _pause()
	elif w == NOTIFICATION_WM_CLOSE_REQUEST: Settings.save_cfg()
func _input(e: InputEvent) -> void:
	if binding and showing == "set" and page: _bind_input(e); return
	if get_viewport().gui_get_focus_owner() is LineEdit and e is InputEventKey and e.keycode != KEY_ESCAPE: return
	if e.is_action_pressed("pause") and page == null and game: _pause(); get_viewport().set_input_as_handled()
	elif showing == "shop" and page and quick and (e.is_action_pressed("use") or e.is_action_pressed("loadout") or e.is_action_pressed("pause")): get_viewport().set_input_as_handled(); _resume()
	elif showing == "cards" and page and game and game.sv and e is InputEventKey and e.pressed and not e.echo and e.physical_keycode in [KEY_1, KEY_2, KEY_3, KEY_ESCAPE]:
		get_viewport().set_input_as_handled(); var i: int = e.physical_keycode - KEY_1; var ev = game.sv.ev
		if i < ev.offer.size() and Time.get_ticks_msec() - card_t > 450:
			if i >= 0: ev.pick(ev.offer[i][0]); _resume()
	elif e.is_action_pressed("loadout") and game and (page == null or (showing == "gear" and quick)):
		get_viewport().set_input_as_handled()
		if page: _resume()
		elif game.sv: game.hud.note("WAFFEN GIBT ES AN DER KAUFSTATION")
		else: _pause("gear")
	elif e.is_action_pressed("pause") and page:
		get_viewport().set_input_as_handled()
		if showing == "pause" or (showing == "gear" and quick): _resume()
		elif showing == "mp": net_note = ""; net.leave(); Settings.save_cfg(); _open("main")
		elif showing != "main": Settings.save_cfg(); _open("pause" if in_pause else ("mp" if net.active else "main"))
	elif e is InputEventKey and e.pressed and e.keycode == KEY_F11: Settings.fullscreen = not Settings.fullscreen; _window()

func _process(dt: float) -> void:
	if not cam: return
	if game and in_pause and showing == "shop" and page: _shop_tick()
	if game:
		# Ruckelt es, erst die Auflösung und dann die Stufe senken. Gezählt werden auch einzelne lange Bilder.
		if auto_q and Settings.auto_gfx and not in_pause and not game.frozen and DisplayServer.get_name() != "headless":
			fpsw[0] += dt; fpsw[1] += 1
			if dt > 0.024: slow += 1
			if fpsw[0] > 5.0:
				var f: float = fpsw[1] / fpsw[0]; var bad: bool = f < 55.0 or slow > fpsw[1] * 0.08; fpsw = [0.0, 0]; slow = 0
				if bad and (Settings.quality > 0 or Settings.scale > 0.6):
					if Settings.scale > 0.86: Settings.scale = 0.85
					elif Settings.quality > 1: Settings.quality -= 1
					elif Settings.scale > 0.71: Settings.scale = 0.7
					elif Settings.quality > 0: Settings.quality -= 1
					else: Settings.scale = 0.6
					world.quality(Settings.quality, get_viewport()); game.hud.note("GRAFIK FLÜSSIGER GESTELLT")
		return
	tm += dt; view_t += dt / 16.0; var v: Array = world.views[int(view_t) % world.views.size()]; var k := fposmod(view_t, 1.0)
	var p: Vector3 = v[0]; var d := (v[1] - p) as Vector3; cam.position = p + d.cross(Vector3.UP).normalized() * (k - 0.5) * 2.4; cam.look_at(v[1])
	if fade and showing != "": fade.color.a = maxf(0, 1.0 - minf(k, 1 - k) * 22.0)
	if gun_n and gun_n.has_meta("soldier"): gun_n.position = Vector3(0, 0, -1.25); gun_n.rotation = Vector3(0, sin(tm * 0.4) * 0.9, 0)
	elif gun_n: gun_n.position = Vector3(0.21 if showing == "main" else 0.0, -0.05 + sin(tm) * 0.004, -1.15); gun_n.rotation = Vector3(0.10 + sin(tm * 0.5) * 0.04, 1.05 + (sin(tm * 0.35) * 0.45 if showing == "main" else tm * 0.45), 0.0)
var auto_q := true
var slow := 0
var thm: Theme

# ---------------------------------------------------------------- Mehrspieler
var net_note := ""
func _net_closed(why: String) -> void:
	net_note = why
	if game: _end_game(); _menu()
	elif page and showing == "mp": _open("mp")

func _field(txt: String, hint: String, n: int) -> LineEdit:
	var l := LineEdit.new(); l.text = txt; l.placeholder_text = hint; l.max_length = n; l.add_theme_font_size_override("font_size", 32); l.custom_minimum_size = Vector2(360, 56)
	var b := StyleBoxFlat.new(); b.bg_color = Color(0.03, 0.045, 0.055, 0.9); b.border_color = GOLD; b.border_width_bottom = 2; b.content_margin_left = 16; b.content_margin_right = 16; l.add_theme_stylebox_override("normal", b); l.add_theme_stylebox_override("focus", b); return l

func _p_mp() -> void:
	var l := _lbl("MIT FREUNDEN SPIELEN", 76, WHITE, HUD.FB); l.position = Vector2(110, 60); page.add_child(l)
	var b = _btn("‹  ZURÜCK" if not net.hosting and not net.active else "RAUM VERLASSEN", func(): var in_room = net.active or net.hosting; net_note = ""; net.leave(); Settings.save_cfg(); _open("mp" if in_room else "main"), 28, 200); page.add_child(b); b.anchor_top = 1; b.anchor_bottom = 1; b.offset_left = 110; b.offset_top = -110; b.offset_bottom = -55
	var room: bool = net.active or net.hosting; var v := _panel(Vector2(110, 160), Vector2(800 if room else 860, 0))
	if room: _p_room(v)
	else:
		v.add_child(_lbl("DEIN NAME", 22, DIM)); var nm := _field(Settings.nick, "Spieler", 14); v.add_child(nm); nm.text_changed.connect(func(t): Settings.nick = Net.clean(t))
		var s1 := Control.new(); s1.custom_minimum_size.y = 14; v.add_child(s1)
		v.add_child(_lbl("NEUER RAUM", 22, DIM)); v.add_child(_btn("RAUM ERÖFFNEN", func(): net_note = ""; Settings.save_cfg(); net.host(), 38, 420))
		var s2 := Control.new(); s2.custom_minimum_size.y = 14; v.add_child(s2)
		v.add_child(_lbl("RAUM DEINES FREUNDES", 22, DIM)); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10); v.add_child(h)
		var cd := _field(last_code, "Raumcode", 40); h.add_child(cd); cd.text_changed.connect(func(t): last_code = t)
		var go := func(): net_note = ""; Settings.save_cfg(); net.join(last_code)
		h.add_child(_btn("BEITRETEN", go, 32, 240)); cd.text_submitted.connect(func(_t): go.call())
	var note = net.status if net.status else net_note
	if note: var st := _lbl(note, 27, GOLD, HUD.FS); st.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; st.custom_minimum_size.x = 720; v.add_child(st)
	if room and net.players.size() > 1: return
	if room and net.hosting: v.add_child(_wrap("Schick den Code an deine Freunde, bis zu vier können mitspielen. Fragt Windows nach der Firewall, erlaubt den Zugriff auf beiden PCs.", 24, 720)); return
	var t := _panel(Vector2(1010, 180), Vector2(760, 0)); t.add_child(_lbl("SO GEHT ES", 30, GOLD, HUD.FB))
	var x := _lbl("Einer eröffnet den Raum und schickt den Code an seine Freunde. Die geben ihn hier ein. Bis zu vier Spieler, beim Duell zwei.\n\nFragt Windows nach der Firewall, erlaubt den Zugriff auf beiden PCs.\n\nIhr spielt direkt miteinander, ohne Spielserver. Damit sich die PCs finden, gehen eure Internetadressen verschlüsselt über den öffentlichen Dienst ntfy.sh, und ein Server von Cloudflare oder Google nennt dem Spiel eure Adresse.\n\nIm selben Heimnetz geht statt des Codes auch die IP-Adresse des Gastgebers.", 25, DIM); x.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; x.custom_minimum_size.x = 700; t.add_child(x)
var last_code := ""

func _choose(v: VBoxContainer, c: Dictionary) -> void:
	var a: Array = c.get("mu", []); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10); v.add_child(h); var i := -1
	for k in Mut.LIST.size(): if a.has(Mut.LIST[k][0]): i = k
	var n := Mut.LIST.size(); var go := func(k: int): net.set_cfg("mu", [Mut.LIST[k][0]] if k >= 0 and k < n else []); _open.call_deferred("mp")
	h.add_child(_btn("‹", func(): go.call(i - 1 if i > -1 else n - 1), 28, 60)); var l := _lbl("Variante: " + (Mut.LIST[i][1] if i >= 0 else "keine"), 27, GOLD if i >= 0 else WHITE, HUD.FS); l.custom_minimum_size.x = 380; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; h.add_child(l); h.add_child(_btn("›", func(): go.call(i + 1 if i < n - 1 else -1), 28, 60))
	var d := _wrap(Mut.LIST[i][2] if i >= 0 else "Verändert die Regeln für alle. Mit den Pfeilen wählst du eine aus.", 24, 780); d.custom_minimum_size.y = 62; v.add_child(d)
func _wrap(s: String, size: int, w: float) -> Label: var l := _lbl(s, size, DIM); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = w; return l

func _p_room(v: VBoxContainer) -> void:
	if net.hosting and net.code:
		v.add_child(_lbl("RAUMCODE", 22, DIM)); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 24); v.add_child(h); h.add_child(_lbl(net.code, 84, GOLD, HUD.FB)); var cb := _btn("KOPIEREN", func(): DisplayServer.clipboard_set(net.code), 28, 170); cb.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(cb)
	v.add_child(_lbl("SPIELER", 22, DIM))
	for p in net.players: v.add_child(_lbl(net.players[p] + ("   (Gastgeber)" if p == 1 else "") + ("   (du)" if p == net.me() else ""), 32, WHITE, HUD.FS))
	var c = net.cfg; var M := MODI
	if not net.hosting:
		v.add_child(_lbl("GEFECHT", 22, DIM)); v.add_child(_lbl("%s, %s" % [M[c.mode], Maps.LIST[c.get("map", 0)].name], 32, WHITE, HUD.FS)); v.add_child(_lbl("%s, %s%s" % [DIFFS[c.diff], Maps.LIST[c.get("map", 0)].times[int(c.night)], (", zwei Bots im Team" if c.get("squad", false) else ", ohne Bots im Team") if c.mode == 2 else "" if not c.mode in Game.DUO else (", gegeneinander" if c.versus else ", im selben Team")], 26, DIM))
		for k in c.get("mu", []): var q: Array = Mut.info(k); if q: v.add_child(_lbl("Variante: " + q[1], 28, GOLD, HUD.FS)); v.add_child(_wrap(q[2], 24, 720))
		v.add_child(_lbl("Der Gastgeber startet das Gefecht.", 26, DIM)); v.add_child(_btn("AUSRÜSTUNG", func(): tab = 0; _open("gear"), 28, 280)); return
	# Links Raum und Startknopf, rechts die Regeln: so bleibt beides bei jeder Spielerzahl im Bild
	var h2 := HBoxContainer.new(); h2.add_theme_constant_override("separation", 10); var ok: bool = net.active and net.players.size() >= 2 and (c.mode != 3 or net.players.size() == 2)
	var sb := _btn("GEFECHT STARTEN", net.launch, 40, 420); sb.disabled = not ok; sb.modulate.a = 1.0 if ok else 0.4; h2.add_child(sb); h2.add_child(_btn("AUSRÜSTUNG", func(): tab = 0; _open("gear"), 28, 260)); v.add_child(h2)
	if c.mode == 3 and net.players.size() > 2: v.add_child(_lbl("1 gegen 1 geht nur zu zweit.", 25, GOLD))
	var r := _panel(Vector2(950, 160), Vector2(860, 0))
	_pick(r, "MODUS", M, c.mode, func(i): net.set_cfg("mode", i); _open.call_deferred("mp"))
	if c.mode in Game.DUO: _pick(r, "TEAMS", ["Zusammen gegen Bots", "Gegeneinander mit Bots"], int(c.versus), func(i): net.set_cfg("versus", i == 1))
	if c.mode == 2: _pick(r, "BOTS IN EUREM TEAM", ["Keine, nur ihr", "Zwei von Anfang an"], int(c.get("squad", false)), func(i): net.set_cfg("squad", i == 1))
	if c.mode != 3: _pick(r, "GEGNER" if c.mode == 2 else "BOTS", DIFFS, c.diff, func(i): net.set_cfg("diff", i))
	_pick(r, "KARTE", Maps.LIST.map(func(q): return q.name), c.get("map", 0), func(i): net.set_cfg("map", i); _open.call_deferred("mp"))
	_pick(r, "TAGESZEIT", Maps.LIST[c.get("map", 0)].times, int(c.night), func(i): net.set_cfg("night", i == 1))
	r.add_child(_lbl("SPIELVARIANTE", 22, DIM)); _choose(r, c)

# ---------------------------------------------------------------- Kaufstation
var shop_tab := 0
var shop_status: Label
var shop_rescue := ""
var shop_scroll := 0
var shop_list: ScrollContainer

func _shop_refresh() -> void:
	if not in_pause or showing != "shop" or not page or not game or not game.sv: return
	if shop_tab == 0 and is_instance_valid(shop_list): shop_scroll = shop_list.scroll_vertical
	_open("shop")

func _shop_tick() -> void:
	if not is_instance_valid(shop_status): return
	shop_status.text = game.sv.briefing()
	shop_status.add_theme_color_override("font_color", HUD.RED if game.wave_left > 0 or game.wave_t <= 5 else ICE)
	if shop_rescue != game.sv.rescue_key(): _shop_refresh()

var card_t := 0
func _p_cards() -> void:
	if game == null or game.sv == null: return
	var ev = game.sv.ev; game.hud.visible = false; var l := _lbl("WÄHLE EINE VERBESSERUNG", 76, WHITE, HUD.FB); page.add_child(l); l.set_anchors_preset(Control.PRESET_CENTER_TOP); l.position = Vector2(960 - HUD.FB.get_string_size(l.text, 0, -1, 76).x * 0.5, 150)
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 34); h.position = Vector2(960 - (ev.offer.size() * 394 - 34) * 0.5, 320); page.add_child(h); var t0 := Time.get_ticks_msec(); card_t = t0
	for q in ev.offer:
		var b := _btn("", func(): if Time.get_ticks_msec() - t0 > 450: ev.pick(q[0]); _resume(), 30, 360); b.custom_minimum_size.y = 400; h.add_child(b); var n: int = ev.lvl(q[0])
		b.draw.connect(func():
			b.draw_rect(Rect2(0, 0, 360, 5), GOLD); b.draw_circle(Vector2(180, 118), 58, Color(1, 1, 1, 0.07)); b.draw_arc(Vector2(180, 118), 58, 0, TAU, 48, GOLD, 3, true)
			for z in [[{"dmg": "»", "hp": "+", "fast": "R", "speed": "^", "spez": "Z", "frei": "∞", "reg": "♥", "head": "◎", "raub": "†", "frag": "B"}[q[0]], 66, 141, GOLD, HUD.FB], [q[1], 38, 238, WHITE, HUD.FB], [q[2], 23, 282, DIM, HUD.FM], ["Stufe %d von %d" % [n + 1, q[3]], 22, 362, GOLD, HUD.FS]]:
				var sz: int = z[1]; while z[4].get_string_size(z[0], 0, -1, sz).x > 330: sz -= 1
				b.draw_string(z[4], Vector2(180 - z[4].get_string_size(z[0], 0, -1, sz).x * 0.5, z[2]), z[0], 0, -1, sz, z[3]))
	var o := _lbl("Klicken oder 1, 2, 3 drücken. Karten gelten bis zum Ende des Einsatzes. Nach jeder dritten Welle kommt eine neue Auswahl.", 25, DIM); o.position = Vector2(960 - HUD.FM.get_string_size(o.text, 0, -1, 25).x * 0.5, 760); page.add_child(o)

func _p_shop() -> void:
	if game == null or game.sv == null: return
	var sv = game.sv; var p := game.player; game.hud.visible = false
	var l := _lbl("KAUFSTATION", 76, WHITE, HUD.FB); l.position = Vector2(110, 50); page.add_child(l)
	var m := _lbl(HUD.eur(p.money), 64, Color(0.55, 1.0, 0.65), HUD.FB); m.position = Vector2(560, 60); page.add_child(m)
	shop_status = _caption(sv.briefing(), Vector2(930, 78), 25, ICE)
	shop_rescue = sv.rescue_key()
	var t := HBoxContainer.new(); t.position = Vector2(110, 160); t.add_theme_constant_override("separation", 6); page.add_child(t)
	for i in 3: var b := _btn(sv.TABS[i], func(): shop_tab = i; _open("shop"), 32); b.toggle_mode = true; b.button_pressed = shop_tab == i; t.add_child(b)
	var g := GridContainer.new(); g.columns = 2; g.position = Vector2(110, 240); g.add_theme_constant_override("h_separation", 12); g.add_theme_constant_override("v_separation", 8); page.add_child(g)
	if shop_tab == 0:
		var w := p.wd(); var lv: int = p.gun().get("lvl", 0)
		_ware(g, "ammo", "Munition auffüllen", "Für beide Waffen"); _ware(g, "up", "%s verbessern" % w.name, "Stufe %d von %d, je Stufe 25 %% mehr Schaden" % [lv, sv.MAX_LVL])
		var sc := ScrollContainer.new(); sc.position = Vector2(110, 420); sc.custom_minimum_size = Vector2(1700, 500); sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; page.add_child(sc)
		shop_list = sc
		sc.set_deferred("scroll_vertical", shop_scroll)
		var g2 := GridContainer.new(); g2.columns = 4; g2.add_theme_constant_override("h_separation", 10); g2.add_theme_constant_override("v_separation", 8); sc.add_child(g2)
		var h := _lbl("NEUE WAFFE   ersetzt %s" % w.name, 24, GOLD, HUD.FS); h.position = Vector2(110, 380); page.add_child(h)
		for id in Weapons.LIST: _ware(g2, "gun:" + id, Weapons.LIST[id].name, Weapons.LIST[id].cls, 412, id)
	else:
		for q in (sv.GEAR if shop_tab == 1 else sv.HELP):
			if q[0] == "team_ammo" and game.humans().size() < 2: continue
			_ware(g, q[0], q[1], q[2])
	if shop_rescue:
		var rescue := HBoxContainer.new()
		rescue.position = Vector2(960, 145)
		page.add_child(rescue)
		_ware(rescue, shop_rescue, "Rückkehr: " + sv.fallen().nick.left(14), "Jetzt zurück ins Gefecht holen", 720)
	elif shop_tab == 0:
		var quick_buy := HBoxContainer.new()
		quick_buy.position = Vector2(960, 145)
		page.add_child(quick_buy)
		_ware(quick_buy, "armor", "Schutzweste", "Panzerung  %d / 100" % ceili(p.armor), 720)
	else:
		var supplies := HBoxContainer.new()
		supplies.position = Vector2(960, 145)
		page.add_child(supplies)
		_ware(supplies, "ammo", "Munition auffüllen", "Für beide Waffen", 720)
	_caption("TEAMPRÄMIE    /    3 Abschüsse in Folge    /    jeweils höchstens 5 s Abstand    /    +100 $ pro Spieler", Vector2(540, 986), 22, ICE)
	var bk := _btn("‹  WEITERSPIELEN   " + Settings.key("use"), _resume, 28, 260); page.add_child(bk); bk.anchor_top = 1; bk.anchor_bottom = 1; bk.offset_left = 110; bk.offset_top = -100; bk.offset_bottom = -48
func _ware(par: Control, key: String, name_: String, info: String, w := 780, id := "") -> void:
	var sv = game.sv; var no: String = sv.deny(key); var cost: int = sv.price(key); var ok: bool = no == "" and game.player.money >= cost
	var b := _btn("", func(): sv.buy(key), 28, w); b.custom_minimum_size.y = 80; b.disabled = not ok; par.add_child(b)
	if ok: b.tooltip_text = "Nach Kauf übrig: " + HUD.eur(game.player.money - cost)
	elif not no: b.tooltip_text = "Es fehlen " + HUD.eur(cost - game.player.money)
	b.add_theme_stylebox_override("disabled", thm.get_stylebox("normal", "Button"))
	var a := _lbl(name_, 30 if id == "" else 25, WHITE if ok else DIM, HUD.FS); a.position = Vector2(22, 8); b.add_child(a)
	var i := _lbl(info, 21 if id == "" else 19, DIM); i.position = Vector2(22, 43); b.add_child(i)
	var c := _lbl(no if no else HUD.eur(cost), 30 if id == "" else 25, (GOLD if ok else (DIM if no else Color(1.0, 0.45, 0.35))), HUD.FB); c.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; c.size = Vector2(200, 40); c.position = Vector2(w - 220, 20 if id == "" else 38); b.add_child(c)
	if id and ResourceLoader.exists("res://assets/icons/%s.png" % id): var ic := TextureRect.new(); ic.texture = load("res://assets/icons/%s.png" % id); ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; ic.size = Vector2(108, 36); ic.position = Vector2(w - 124, 4); ic.modulate.a = 1.0 if ok or no else 0.5; ic.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(ic)
	for q in b.get_children(): q.mouse_filter = Control.MOUSE_FILTER_IGNORE; if not ok: q.modulate.a = 0.75
