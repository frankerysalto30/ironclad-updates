class_name Weapons
## Waffendaten. dmg pro Kugel, rpm = Schuss/Minute, rec = [hoch, seitlich] in Grad.

const LIST := {
	"m4": {name="MK4 Vanguard", cls="Sturmgewehr", file="Rifle_Assault_West", optic="Holographic_West", mode="auto", rpm=720, dmg=28, head=1.6, mag=30, res=180, reload=2.1, rec=[0.62,0.24], hip=2.6, ads=0.24, zoom=1.45, move=0.95, r0=30, r1=60, dmin=20, snd="rifle", grip="Foregrip_West"},
	"kr74": {name="KR-74", cls="Sturmgewehr", file="Rifle_Assault_East", optic="RedDot_East", mode="auto", rpm=650, dmg=31, head=1.6, mag=30, res=180, reload=2.3, rec=[0.74,0.32], hip=2.8, ads=0.26, zoom=1.4, move=0.94, r0=38, r1=70, dmin=23, snd="ak"},
	"mk16": {name="MK16 Sentry", cls="Sturmgewehr", file="Rifle_Burst_West", optic="RedDot_West", mode="burst", burst=3, gap=0.24, rpm=900, dmg=34, head=1.5, mag=30, res=180, reload=2.2, rec=[0.60,0.20], hip=3.0, ads=0.27, zoom=1.4, move=0.94, r0=34, r1=66, dmin=26, snd="rifle"},
	"br17": {name="BR-17 Titan", cls="Kampfgewehr", file="Rifle_Battle_West", optic="Magnified_West", mode="auto", rpm=430, dmg=39, head=1.7, mag=20, res=140, reload=2.4, rec=[1.05,0.34], hip=3.2, ads=0.31, zoom=2.4, move=0.91, r0=46, r1=85, dmin=30, snd="battle", grip="Foregrip_West"},
	"kr47": {name="KR-47 Molot", cls="Kampfgewehr", file="Rifle_Battle_East", optic="Reflex_East", mode="auto", rpm=500, dmg=36, head=1.6, mag=30, res=150, reload=2.5, rec=[0.95,0.42], hip=3.1, ads=0.29, zoom=1.4, move=0.92, r0=22, r1=46, dmin=26, snd="ak"},
	"mp9": {name="MP-9 Viper", cls="Maschinenpistole", file="SMG_Full_West", optic="Reflex_West", mode="auto", rpm=850, dmg=26, head=1.4, mag=30, res=210, reload=1.8, rec=[0.46,0.26], hip=1.8, ads=0.19, zoom=1.3, move=1.0, r0=14, r1=32, dmin=15, snd="smg"},
	"vx10": {name="VX-10 Hornet", cls="Maschinenpistole", file="SMG_Compact_West", optic="Reflex_West", mode="auto", rpm=1080, dmg=21, head=1.4, mag=32, res=224, reload=1.7, rec=[0.52,0.36], hip=1.7, ads=0.17, zoom=1.3, move=1.03, r0=11, r1=26, dmin=12, snd="smg"},
	"pp19": {name="PP-19 Wolk", cls="Maschinenpistole", file="SMG_Full_East", optic="RedDot_East", mode="auto", rpm=770, dmg=27, head=1.4, mag=30, res=210, reload=1.9, rec=[0.48,0.24], hip=1.9, ads=0.2, zoom=1.35, move=0.99, r0=17, r1=36, dmin=15, snd="smg"},
	"sk5": {name="SK-5 Igla", cls="Maschinenpistole", file="SMG_Compact_East", optic="Reflex_East", mode="auto", rpm=960, dmg=23, head=1.4, mag=25, res=200, reload=1.65, rec=[0.5,0.3], hip=1.7, ads=0.17, zoom=1.3, move=1.03, r0=12, r1=28, dmin=13, snd="smg"},
	"sd9": {name="SD-9 Wisper", cls="Maschinenpistole", file="SMG_Silent_East", optic="Reflex_East", mode="auto", rpm=720, dmg=28, head=1.4, mag=30, res=210, reload=2.0, rec=[0.40,0.20], hip=1.9, ads=0.21, zoom=1.35, move=0.99, r0=15, r1=30, dmin=15, snd="smg", supp=true, lift=0.021},
	"m870": {name="M8 Breacher", cls="Schrotflinte", file="Shotgun_Pump_West", optic="", mode="pump", rpm=70, dmg=17, head=1.2, mag=6, res=42, reload=0.55, rec=[3.6,0.6], hip=3.4, ads=0.22, zoom=1.2, move=0.97, r0=8, r1=22, dmin=5, snd="shotgun", pellets=9, shells=true},
	"kr23": {name="KR-23 Medwed", cls="Schrotflinte", file="Shotgun_Pump_East", optic="", mode="pump", rpm=64, dmg=20, head=1.2, mag=6, res=42, reload=0.6, rec=[4.0,0.7], hip=3.2, ads=0.25, zoom=1.2, move=0.95, r0=9, r1=22, dmin=6, snd="shotgun", pellets=9, shells=true},
	"as12": {name="AS-12 Hammer", cls="Schrotflinte", file="Shotgun_Auto_West", optic="Reflex_West", mode="auto", rpm=250, dmg=11, head=1.2, mag=12, res=60, reload=2.6, rec=[2.3,0.8], hip=4.0, ads=0.29, zoom=1.25, move=0.91, r0=8, r1=19, dmin=4, snd="shotgun", pellets=8},
	"sg12": {name="SG-12 Taiga", cls="Schrotflinte", file="Shotgun_Auto_East", optic="Reflex_East", mode="semi", rpm=230, dmg=13, head=1.2, mag=8, res=56, reload=2.3, rec=[2.6,0.7], hip=3.7, ads=0.27, zoom=1.25, move=0.93, r0=8, r1=20, dmin=4, snd="shotgun", pellets=8},
	"lm60": {name="LM-60 Bastion", cls="Leichtes MG", file="LMG_West", optic="Holographic_West", mode="auto", rpm=620, dmg=33, head=1.4, mag=100, res=200, reload=5.4, rec=[0.78,0.36], hip=4.6, ads=0.44, zoom=1.45, move=0.83, r0=34, r1=76, dmin=26, snd="battle", bot=8},
	"rk74": {name="RK-74 Bulat", cls="Leichtes MG", file="LMG_East", optic="RedDot_East", mode="auto", rpm=680, dmg=30, head=1.4, mag=75, res=225, reload=3.8, rec=[0.70,0.34], hip=4.0, ads=0.37, zoom=1.4, move=0.87, r0=36, r1=72, dmin=23, snd="ak", bot=8},
	"dm14": {name="DM-14 Ranger", cls="Präzisionsgewehr", file="Rifle_Marksman_West", optic="Magnified_West", mode="semi", rpm=225, dmg=52, head=2.0, mag=15, res=90, reload=2.4, rec=[1.7,0.35], hip=4.2, ads=0.30, zoom=2.6, move=0.93, r0=70, r1=120, dmin=40, snd="battle"},
	"sr7": {name="SR-7 Longbow", cls="Scharfschützengewehr", file="Sniper_Rifle_West", optic="Scope_West", mode="bolt", rpm=48, dmg=112, head=2.0, mag=7, res=42, reload=2.7, rec=[3.4,0.5], hip=6.0, ads=0.36, zoom=5.0, move=0.9, r0=200, r1=300, dmin=104, snd="sniper", scope=true},
	"svk": {name="SVK Strela", cls="Scharfschützengewehr", file="Sniper_Rifle_East", optic="Scope_East", mode="semi", rpm=190, dmg=58, head=1.8, mag=10, res=60, reload=2.5, rec=[1.9,0.55], hip=5.2, ads=0.33, zoom=4.0, move=0.91, r0=150, r1=260, dmin=50, snd="battle", scope=true},
	"am50": {name="AM-50 Goliath", cls="Scharfschützengewehr", file="Sniper_Material_West", optic="Scope_West", mode="semi", rpm=62, dmg=145, head=2.0, mag=5, res=25, reload=3.3, rec=[5.4,1.0], hip=7.5, ads=0.46, zoom=6.0, move=0.82, r0=300, r1=400, dmin=130, snd="heavy", scope=true},
	"kord": {name="KSV Kord", cls="Scharfschützengewehr", file="Sniper_Material_East", optic="Scope_East", mode="bolt", rpm=42, dmg=150, head=2.0, mag=5, res=25, reload=3.1, rec=[5.0,0.8], hip=7.2, ads=0.44, zoom=6.0, move=0.84, r0=300, r1=400, dmin=140, snd="heavy", scope=true},
	"gl40": {name="GL-40 Donner", cls="Granatwerfer", file="Launcher_West", optic="Reflex_West", mode="semi", rpm=60, dmg=140, head=1.0, mag=1, res=7, reload=2.5, rec=[3.0,0.5], hip=2.0, ads=0.34, zoom=1.2, move=0.92, r0=100, r1=200, dmin=140, snd="shotgun", nade=true},
	"p9": {name="P9 Sentinel", cls="Pistole", file="Pistol_Full_West", optic="", mode="semi", rpm=420, dmg=32, head=1.7, mag=17, res=85, reload=1.45, rec=[1.1,0.3], hip=1.7, ads=0.14, zoom=1.2, move=1.06, r0=16, r1=34, dmin=17, snd="pistol", pistol=true},
	"c40": {name="C40 Compact", cls="Pistole", file="Pistol_Compact_West", optic="", mode="semi", rpm=460, dmg=29, head=1.7, mag=13, res=78, reload=1.35, rec=[1.0,0.3], hip=1.6, ads=0.12, zoom=1.2, move=1.08, r0=14, r1=30, dmin=15, snd="pistol", pistol=true},
	"gr18": {name="GR-18 Automatik", cls="Pistole", file="Pistol_Full_East", optic="", mode="auto", rpm=900, dmg=21, head=1.4, mag=18, res=108, reload=1.5, rec=[0.95,0.5], hip=2.2, ads=0.14, zoom=1.2, move=1.06, r0=11, r1=26, dmin=10, snd="pistol", pistol=true},
	"pm": {name="PM Makar", cls="Pistole", file="Pistol_Compact_East", optic="", mode="semi", rpm=440, dmg=34, head=1.8, mag=8, res=64, reload=1.3, rec=[1.2,0.35], hip=1.6, ads=0.12, zoom=1.2, move=1.08, r0=14, r1=28, dmin=16, snd="pistol", pistol=true},
	"r357": {name="R-357 Marshal", cls="Pistole", file="Pistol_Revolver_West", optic="", mode="semi", rpm=170, dmg=62, head=1.9, mag=6, res=42, reload=0.42, rec=[3.0,0.6], hip=2.1, ads=0.18, zoom=1.25, move=1.03, r0=18, r1=42, dmin=36, snd="heavy", pistol=true, shells=true, revolver=true},
}
const CLASSES := ["Sturmgewehr", "Kampfgewehr", "Maschinenpistole", "Schrotflinte", "Leichtes MG", "Präzisionsgewehr", "Scharfschützengewehr", "Granatwerfer"]
const SUITS := ["Standard", "Nacht", "Wüste", "Arktis", "Dschungel digital", "Urban", "Blutrot", "Marine digital", "Goldrand", "Tiger"]
const SOLDIERS := ["Infanterist", "Späher", "Grenadier", "Einsatzkommando", "Sondereinheit"]
const CAMOS := ["Standard", "Wüste", "Wald", "Urban", "Blutrot", "Gold", "Arktis", "Digital Wald", "Digital Marine", "Tiger", "Karbon", "Waben", "Damaststahl", "Magma", "Galaxie", "Rost", "Drachenhaut", "Höhenlinien", "Neon", "Diamant"]

static func primaries() -> Array:
	return LIST.keys().filter(func(k): return not LIST[k].has("pistol"))
static func secondaries() -> Array:
	return LIST.keys().filter(func(k): return LIST[k].has("pistol"))
static func damage_at(w: Dictionary, d: float) -> float:
	return lerpf(w.dmg, w.dmin, clampf((d - w.r0) / (w.r1 - w.r0), 0, 1))

# ---------------------------------------------------------------- Aufsätze
## Reihenfolge der Plätze in den Listen: Visier, Mündung, Griff, Schiene, Magazin. "" ist die Serienausstattung.
const SLOTS := ["VISIER", "MÜNDUNG", "UNTERLAUF", "SCHIENE", "MAGAZIN"]
const ATT := [
	{
		"iron": {name = "Kimme und Korn", info = "Schneller im Anschlag, keine Vergrößerung"},
		"reflex": {name = "Reflexvisier", info = "Großes Sichtfenster, 1,3-fach"},
		"dot": {name = "Rotpunktvisier", info = "Klarer Punkt, 1,4-fach"},
		"holo": {name = "Holografisches Visier", info = "Ring mit Punkt, 1,45-fach"},
		"mag": {name = "Zieloptik 2,4-fach", info = "Für weite Distanz, langsamer im Anschlag"},
	},
	{
		"supp": {name = "Schalldämpfer", info = "Leise, keine Markierung auf der Karte, weniger Reichweite"},
		"comp": {name = "Kompensator", info = "Weniger Rückstoß nach oben, etwas mehr Streuung"},
		"long": {name = "Langer Lauf", info = "Mehr Reichweite, etwas langsamer im Anschlag"},
	},
	{
		"vert": {name = "Vordergriff", info = "Deutlich weniger Rückstoß, etwas langsamer im Anschlag"},
		"ang": {name = "Schräggriff", info = "Schneller im Anschlag, etwas weniger seitlicher Rückstoß"},
	},
	{
		"laser": {name = "Laser", info = "Viel genauer aus der Hüfte, Punkt für dich sichtbar"},
		"light": {name = "Taschenlampe", info = "Leuchtet dunkle Ecken aus, mit T an und aus"},
	},
	{
		"ext": {name = "Erweitertes Magazin", info = "Mehr Schuss, langsamer beim Nachladen"},
		"fast": {name = "Schnellmagazin", info = "Schneller nachladen, etwas weniger Reservemunition"},
	},
]
const NONE := ["", "", "", "", ""]
static var _eff := {}

static func factory(id: String) -> String:
	var o: String = LIST[id].optic
	for k in [["Holo", "holo"], ["RedDot", "dot"], ["Reflex", "reflex"], ["Magn", "mag"]]:
		if o.begins_with(k[0]): return k[1]
	return "" if LIST[id].has("scope") else "iron"

## Welche Aufsätze an diese Waffe passen, je Platz eine Liste.
static func options(id: String) -> Array:
	var w: Dictionary = LIST[id]; var pump: bool = w.mode == "pump"; var pistol := w.has("pistol")
	var o := []
	if w.has("nade"): return [[], [], [], ["laser", "light"], []]
	if w.has("revolver"): return [[], [], [], [], []]
	if id != "m870":
		o = ["reflex", "dot"] if pistol else (["dot", "holo", "mag"] if w.has("scope") else ["iron", "reflex", "dot", "holo", "mag"])
		o.erase(factory(id))
	var g := [] if pistol or pump or w.has("scope") else (["ang"] if w.has("grip") else ["vert", "ang"])
	if w.cls == "Leichtes MG": return [o, ["supp", "comp", "long"], g, ["laser", "light"], ["fast"]]
	return [o, [] if w.has("supp") else (["long"] if pump else ["supp", "comp", "long"]), g, [] if pump else ["laser", "light"], [] if pump else ["ext", "fast"]]

## Passt eine gespeicherte Auswahl an die Waffe an, Unpassendes fällt weg.
static func fit(id: String, att: Array) -> Array:
	var o := options(id); var r := NONE.duplicate()
	for i in 5:
		if i < att.size() and att[i] is String and att[i] in o[i]: r[i] = att[i]
	return r

static func att_name(id: String, slot: int, k: String) -> String:
	if k != "": return ATT[slot][k].name
	match slot:
		0: return "Zielfernrohr" if LIST[id].has("scope") else ATT[0][factory(id)].name
		2: return "Vordergriff" if LIST[id].has("grip") else "Ohne"
		3: return "Ohne"
	return "Standard"

## Waffenwerte mit Aufsätzen.
static func eff(id: String, att: Array) -> Dictionary:
	var key := id + "|" + "|".join(PackedStringArray(att))
	if _eff.has(key): return _eff[key]
	var w: Dictionary = LIST[id].duplicate(true); var side := "_East" if w.file.ends_with("East") else "_West"; w.att = att.duplicate()
	match att[0]:
		"iron": w.optic = ""; w.zoom = 1.25; w.ads *= 0.92
		"reflex": w.optic = "Reflex" + side; w.zoom = 1.3
		"dot": w.optic = "RedDot" + side; w.zoom = 1.4
		"holo": w.optic = "Holographic" + side; w.zoom = 1.45
		"mag": w.optic = "Magnified" + side; w.zoom = 2.4; w.ads *= 1.12
	if att[0] != "" and w.has("scope"): w.erase("scope"); w.ads *= 0.74
	elif att[0] != "" and att[0] != "mag" and factory(id) == "mag": w.ads *= 0.92
	match att[1]:
		"supp": w.supp = true; w.r0 *= 0.85; w.r1 *= 0.85; w.ads *= 1.04
		"comp": w.rec[0] *= 0.80; w.hip *= 1.08
		"long": w.r0 *= 1.22; w.r1 *= 1.22; w.ads *= 1.07; w.move -= 0.01
	match att[2]:
		"vert": w.grip = "Foregrip_West"; w.rec[0] *= 0.86; w.rec[1] *= 0.80; w.ads *= 1.05
		"ang": w.grip = "Foregrip_East"; w.rec[1] *= 0.88; w.ads *= 0.88
	match att[3]:
		"laser": w.laser = true; w.hip *= 0.68
		"light": w.light = true
	match att[4]:
		"ext": w.res = int(w.res * 1.15); w.mag = ceili(w.mag * 1.5); w.reload *= 1.14; w.move -= 0.015
		"fast": w.reload *= 0.74; w.res = int(w.res * 0.85)
	_eff[key] = w; return w
