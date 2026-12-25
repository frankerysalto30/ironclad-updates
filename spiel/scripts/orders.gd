extends RefCounted
## Aufträge (drei gleichzeitig, nach Abschluss kommt ein neuer) und Waffenmeisterschaft.

# Text, Ereignis, Ziel, EP
const LIST := [
	["Schalte %d Gegner aus", "kill", 25, 500], ["Erziele %d Kopfschüsse", "head", 8, 600], ["Schaffe %d Doppelkills", "multi", 3, 600],
	["Schalte %d Gegner aus über 30 Meter aus", "far", 6, 600], ["Schalte %d Gegner mit Explosionen aus", "boom", 4, 600], ["Schalte %d Gegner mit dem Messer aus", "knife", 3, 700],
	["Schalte %d Gegner mit einer Zweitwaffe aus", "second", 6, 500], ["Schalte %d Gegner mit Maschinenpistolen aus", "Maschinenpistole", 15, 600], ["Schalte %d Gegner mit Sturmgewehren aus", "Sturmgewehr", 20, 600],
	["Schalte %d Gegner mit Schrotflinten aus", "Schrotflinte", 10, 700], ["Schalte %d Gegner mit Scharfschützengewehren aus", "Scharfschützengewehr", 8, 800], ["Schalte %d Gegner mit leichten MGs aus", "Leichtes MG", 12, 700],
	["Gewinne %d Gefechte", "win", 2, 1000], ["Überstehe %d Wellen im Überlebensmodus", "wave", 5, 800], ["Erobere oder sichere %d Punkte", "point", 5, 700],
	["Sammle %d Marken in Abschuss bestätigt", "tag", 8, 700], ["Schaffe %d Serien mit 3 Abschüssen", "streak", 3, 700], ["Schalte %d Gegner in der Altstadt aus", "map1", 20, 600], ["Schalte %d Gegner im Frostlager aus", "map2", 20, 600]]
const TIERS := [0, 25, 100, 250, 600]
const RANKS := ["OHNE RANG", "BRONZE", "SILBER", "GOLD", "PLATIN"]
const COLS := [Color(0.62, 0.66, 0.7), Color(0.80, 0.52, 0.30), Color(0.80, 0.84, 0.88), Color(1.0, 0.76, 0.28), Color(0.62, 0.92, 1.0)]

## Füllt auf drei gültige Aufträge auf: [Nummer, Fortschritt]
static func fill() -> void:
	Settings.orders = Settings.orders.filter(func(q): return q is Array and q.size() == 2 and int(q[0]) >= 0 and int(q[0]) < LIST.size())
	while Settings.orders.size() < 3:
		var used: Array = Settings.orders.map(func(q): return int(q[0])); var n := randi() % LIST.size()
		if not used.has(n) and n != Settings.order_last: Settings.orders.append([n, 0])

static func text(q: Array) -> String: return LIST[q[0]][0] % LIST[q[0]][2]
static func swap(i: int) -> void:
	Settings.order_last = Settings.orders[i][0]; Settings.orders.remove_at(i); fill()
	var q: Array = Settings.orders.pop_back(); Settings.orders.insert(i, q)

static func on(g: Node, what: String, n := 1) -> void:
	fill()
	for i in 3:
		var q: Array = Settings.orders[i]; var d: Array = LIST[q[0]]
		if d[1] != what: continue
		q[1] += n
		if q[1] >= d[2]:
			var t := text(q); Settings.xp += d[3]; swap(i); g.hud.toast("AUFTRAG ERFÜLLT", t, "+%d EP" % d[3], COLS[3])

static func rank(id: String) -> int:
	var n := int(Settings.wkills.get(id, 0)); var r := 0
	for i in TIERS.size(): if n >= TIERS[i]: r = i
	return r

static func kill(g: Node, wn: String, head: bool, dist: float, multi: int, streak: int) -> void:
	on(g, "kill"); on(g, "map%d" % g.map_i)
	if head: on(g, "head")
	if dist > 30: on(g, "far")
	if multi == 2: on(g, "multi")
	if streak == 3: on(g, "streak")
	var id := ""
	for k in Weapons.LIST: if Weapons.LIST[k].name == wn: id = k
	if id == "": on(g, "knife" if wn.contains("esser") else ("" if wn.contains("turm") or wn.contains("schrauber") else "boom")); return
	on(g, Weapons.LIST[id].cls)
	if Weapons.secondaries().has(id): on(g, "second")
	if Weapons.LIST[id].has("nade"): on(g, "boom")
	var o := rank(id); Settings.wkills[id] = int(Settings.wkills.get(id, 0)) + 1; var r := rank(id)
	if r > o: Settings.xp += 250 * r; g.hud.toast("WAFFE MEISTERN: " + RANKS[r], "%s, %d Abschüsse" % [wn, TIERS[r]], "+%d EP" % (250 * r), COLS[r])
