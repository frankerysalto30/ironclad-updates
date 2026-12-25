class_name Settings
static var sens := 1.6
static var ads_sens := 0.9
static var fov_h := 95.0
static var invert := false
static var toggle_ads := false
static var toggle_sprint := true
static var quality := 2          # 0 Niedrig 1 Mittel 2 Hoch 3 Ultra
static var scale := 1.0
static var fullscreen := true
static var vsync := true
static var vol_master := 0.8
static var vol_music := 0.6
static var primary := "m4"
static var secondary := "p9"
static var camo := 0
static var mode := 0
static var map := 0
static var diff := 1
static var night := false
static var xp := 0
static var total_kills := 0
static var wins := 0
static var best_wave := 0
static var show_fps := false
static var rules := {foes = 6, mates = 5, lim = 1, time = 1, wait = 1, mu = []}   # eigenes Gefecht
static var daily_last := ""
static var daily_run := 0
static var daily_n := 0
static var stats := {}           # Soldatenakte
static var medals := {}
static var feats := {}
static var prestige := 0
static var title := -1
static var tracer := 0
static var killfx := 0
static var special := 0         # Spezialausrüstung
static var keys := {}            # eigene Tastenbelegung: Aktion -> Taste (negativ = Maustaste)
static var toggle_crouch := true
static var auto_reload := true
static var xh_style := 0         # 0 Kreuz 1 Kreuz mit Punkt 2 Punkt 3 Kreis 4 T-Form
static var xh_size := 1.0
static var xh_thick := 1.0
static var xh_col := 0
static var xh_dyn := true
static var hud_scale := 1.0
static var hud_alpha := 1.0
static var show_dmg := true
static var show_bars := true
static var show_map := true
static var show_hit := true
static var foe_col := 0
static var shake := 1.0
static var gamma := 1.0
static var grain := true
static var sharp := 1.0
static var look := 0        # Bildstil
static var rays := true      # Sonnenstrahlen und Tropfen
static var fps_max := 0
static var vol_sfx := 1.0
static var vol_guns := 1.0
static var vol_hit := 1.0
static var orders := []          # laufende Aufträge: [Nummer, Fortschritt]
static var order_last := -1
static var camp := {}            # Kampagne: Mission -> Ergebnis
static var fate := {}            # Entscheidungen in der Kampagne
static var wkills := {}          # Abschüsse je Waffe
static var nick := "Spieler"
static var atts := {}            # Waffe -> Aufsätze
static var classes := []         # drei gespeicherte Klassen
static var cls := 0
static var skin := 0            # Soldatenmodell
static var auto_gfx := true
static var suit := 0            # Uniform
const KEYS := ["look", "rays", "sens", "ads_sens", "fov_h", "invert", "toggle_ads", "toggle_sprint", "quality", "scale", "fullscreen", "vsync", "vol_master", "vol_music", "primary", "secondary", "camo", "mode", "map", "diff", "night", "xp", "total_kills", "wins", "show_fps", "nick", "atts", "classes", "cls", "skin", "suit", "auto_gfx", "best_wave", "orders", "wkills", "camp", "fate", "keys", "toggle_crouch", "auto_reload", "xh_style", "xh_size", "xh_thick", "xh_col", "xh_dyn", "hud_scale", "hud_alpha", "show_dmg", "show_bars", "show_map", "show_hit", "foe_col", "shake", "gamma", "grain", "sharp", "fps_max", "vol_sfx", "vol_guns", "vol_hit", "rules", "daily_last", "daily_run", "daily_n", "stats", "medals", "feats", "prestige", "title", "tracer", "killfx", "special"]

static func vfov() -> float: return rad_to_deg(2.0 * atan(tan(deg_to_rad(fov_h) * 0.5) * 9.0 / 16.0))
static func level() -> int: return 1 + int(sqrt(xp / 400.0))
static func level_frac() -> float:
	var l := level() - 1; var a := l * l * 400.0; var b := (l + 1) * (l + 1) * 400.0
	return (xp - a) / (b - a)
static func load_cfg() -> void:
	var c := ConfigFile.new()
	if c.load("user://ironclad.cfg") != OK: return
	var s: GDScript = load("res://scripts/settings.gd")
	for k in KEYS: s.set(k, c.get_value("s", k, s.get(k)))
	if not Weapons.LIST.has(primary): primary = "m4"
	if not Weapons.LIST.has(secondary): secondary = "p9"
	cls = clampi(cls, 0, 2)
static func appearance() -> Array: return [skin, suit, camo]
static func att(id: String) -> Array: return Weapons.fit(id, atts.get(id, []))
static func set_att(id: String, slot: int, k: String) -> void:
	var a := att(id); a[slot] = k; atts[id] = a
## Merkt sich die laufende Auswahl in der aktiven Klasse.
static func keep_class() -> void:
	while classes.size() < 3: classes.append([["m4", "p9", 0], ["mp9", "c40", 0], ["sr7", "gr18", 0]][classes.size()])
	classes[cls] = [primary, secondary, camo]
static func use_class(i: int) -> void:
	keep_class(); cls = i; var c: Array = classes[i]
	primary = c[0] if Weapons.LIST.has(c[0]) else "m4"; secondary = c[1] if Weapons.LIST.has(c[1]) else "p9"; camo = c[2]
static func save_cfg() -> void:
	keep_class()
	var c := ConfigFile.new(); var s: GDScript = load("res://scripts/settings.gd")
	for k in KEYS: c.set_value("s", k, s.get(k))
	c.save("user://ironclad.cfg")
const KEYS_DEF := {fwd = [KEY_W], back = [KEY_S], left = [KEY_A], right = [KEY_D], jump = [KEY_SPACE], crouch = [KEY_CTRL, KEY_C], sprint = [KEY_SHIFT], reload = [KEY_R], frag = [KEY_G], smoke = [KEY_Q], melee = [KEY_V], use = [KEY_F], inspect = [KEY_I], light = [KEY_T], loadout = [KEY_B], w1 = [KEY_1], w2 = [KEY_2], ks1 = [KEY_3], ks2 = [KEY_4], ks3 = [KEY_5], ks4 = [KEY_6], ks5 = [KEY_7], ready = [KEY_N], score = [KEY_TAB], pause = [KEY_ESCAPE], fire = [-MOUSE_BUTTON_LEFT], ads = [-MOUSE_BUTTON_RIGHT], special = [KEY_E], mark = [-MOUSE_BUTTON_MIDDLE, KEY_Z], wnext = [-MOUSE_BUTTON_WHEEL_DOWN, -MOUSE_BUTTON_WHEEL_UP]}
static func actions() -> void:
	for a in KEYS_DEF:
		if InputMap.has_action(a): InputMap.action_erase_events(a)
		else: InputMap.add_action(a)
		for k in ([keys[a]] if keys.has(a) else KEYS_DEF[a]):
			var e: InputEvent
			if k < 0: e = InputEventMouseButton.new(); e.button_index = -k
			else: e = InputEventKey.new(); e.physical_keycode = k
			InputMap.action_add_event(a, e)
## Neue Taste vergeben. Lag sie schon auf einer anderen Aktion, tauschen beide.
static func bind(a: String, k: int) -> void:
	var old := code(a)
	for b in KEYS_DEF: if b != a and k in ([keys[b]] if keys.has(b) else KEYS_DEF[b]):
		if keys.has(b) or KEYS_DEF[b].size() == 1: keys[b] = old
		else: keys[b] = KEYS_DEF[b].filter(func(x): return x != k)[0]
	keys[a] = k; actions()
static func code(a: String) -> int: return keys[a] if keys.has(a) else KEYS_DEF[a][0]
static func key(a: String) -> String:
	var k := code(a)
	if k < 0: return {-1: "LINKE MAUSTASTE", -2: "RECHTE MAUSTASTE", -3: "MITTLERE MAUSTASTE", -4: "MAUSRAD HOCH", -5: "MAUSRAD RUNTER", -8: "MAUSTASTE 4", -9: "MAUSTASTE 5"}.get(k, "MAUSTASTE %d" % -k)
	var n := {KEY_SPACE: "LEERTASTE", KEY_SHIFT: "UMSCHALT", KEY_CTRL: "STRG", KEY_ALT: "ALT", KEY_TAB: "TAB", KEY_ESCAPE: "ESC", KEY_ENTER: "ENTER", KEY_CAPSLOCK: "FESTSTELL", KEY_UP: "PFEIL HOCH", KEY_DOWN: "PFEIL RUNTER", KEY_LEFT: "PFEIL LINKS", KEY_RIGHT: "PFEIL RECHTS", KEY_BACKSPACE: "RÜCKTASTE", KEY_DELETE: "ENTF"}
	if n.has(k): return n[k]
	return OS.get_keycode_string(k if DisplayServer.get_name() == "headless" else DisplayServer.keyboard_get_keycode_from_physical(k)).to_upper()
const XH_COLS := [Color(0.95, 0.96, 0.97), Color(0.35, 1.0, 0.45), Color(0.3, 0.95, 1.0), Color(1.0, 0.92, 0.25), Color(1.0, 0.4, 0.9)]
const FOE_COLS := [Color(1.0, 0.31, 0.22), Color(1.0, 0.3, 0.95), Color(1.0, 0.85, 0.1), Color(0.35, 1.0, 0.45)]
static func apply_post(m: ShaderMaterial) -> void: m.set_shader_parameter("gam", gamma); m.set_shader_parameter("grain", 0.008 if grain else 0.0); m.set_shader_parameter("sharp", sharp); m.set_shader_parameter("look", [0, 2, 3, 1, 4, 5][look])
static func audio_buses() -> void:
	if AudioServer.get_bus_index("SFX") >= 0: return
	for n in ["Music", "SFX", "Guns"]:
		AudioServer.add_bus(); var i := AudioServer.bus_count - 1; AudioServer.set_bus_name(i, n)
		AudioServer.set_bus_send(i, "Master" if n != "Guns" else "SFX")
	AudioServer.add_bus(); var sb := AudioServer.bus_count - 1; AudioServer.set_bus_name(sb, "Quiet"); AudioServer.set_bus_send(sb, "SFX")
	var lp := AudioEffectLowPassFilter.new(); lp.cutoff_hz = 1500; AudioServer.add_bus_effect(sb, lp)
	var lim := AudioEffectHardLimiter.new(); lim.ceiling_db = -0.6; AudioServer.add_bus_effect(0, lim)
	var c := AudioEffectCompressor.new(); c.threshold = -14; c.ratio = 3.0; c.attack_us = 800; c.release_ms = 120; c.gain = 3; AudioServer.add_bus_effect(AudioServer.get_bus_index("SFX"), c)
	var rv := AudioEffectReverb.new(); rv.room_size = 0.55; rv.damping = 0.6; rv.wet = 0.09; rv.dry = 1.0; rv.hipass = 0.2; AudioServer.add_bus_effect(AudioServer.get_bus_index("Guns"), rv)
static func apply_audio() -> void:
	for q in [["SFX", vol_sfx], ["Guns", vol_guns]]: AudioServer.set_bus_volume_db(AudioServer.get_bus_index(q[0]), linear_to_db(maxf(q[1], 0.0001)))
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(vol_master, 0.0001)))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), linear_to_db(maxf(vol_music, 0.0001)))
