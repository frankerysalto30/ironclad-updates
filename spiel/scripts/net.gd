
extends Node
## Mehrspieler: Raumcode, direkte Verbindung (UPnP und Lochstanzen) und alle Nachrichten im Gefecht.
## Der Gastgeber rechnet Bots, Punkte und Regeln. Jeder Spieler rechnet seine eigene Bewegung und seine Treffer.

signal changed
signal closed(why: String)
signal begin_match(cfg: Dictionary)

const PORT := 24680
const MAXP := 4
const ABC := "ABCDEFGHJKMNPQRSTUVWXYZ23456789"
var STUN := [["stun.cloudflare.com", 3478], ["stun.l.google.com", 19302]]

var broker := "https://ntfy.sh"     # reicht nur verschlüsselte Verbindungsdaten weiter
var game: Game
var active := false
var hosting := false
var code := ""
var status := ""
var players := {}       # peer -> Name, Reihenfolge = Beitritt
var cfg := {mode = 0, diff = 1, night = false, map = 0, versus = false}
var version := 0
var enet: ENetMultiplayerPeer
var port := PORT
var token := 0          # macht laufende Versuche beim Abbrechen ungültig
var punch := []         # [ip, port, bis]
var punch_t := 0.0
var keep := []
var keep_t := 0.0
var upnp: UPNP
var upnp_thread: Thread
var ready_peers := {}
var looks := {}         # Aussehen der Mitspieler: Modell, Uniform, Waffentarnung
var state_t := 0.0
var sync_t := 0.0

func _ready() -> void:
	multiplayer.peer_connected.connect(func(_id): pass)
	multiplayer.peer_disconnected.connect(_left)
	multiplayer.connected_to_server.connect(func(): _hello.rpc_id(1, Settings.nick, version, Settings.appearance()))
	multiplayer.server_disconnected.connect(func(): leave("Der Gastgeber hat das Spiel verlassen."))

func _say(s: String) -> void: status = s; changed.emit()
func me() -> int: return multiplayer.get_unique_id() if active else 1

# ---------------------------------------------------------------- Eröffnen und Beitreten
func host() -> void:
	leave(); token += 1; var tk := token; hosting = true; _say("Raum wird eröffnet")
	var cand := await _candidates(PORT)
	if tk != token: return
	enet = ENetMultiplayerPeer.new()
	if enet.create_server(port, MAXP - 1) != OK: leave("Der Netzwerkanschluss konnte nicht geöffnet werden."); return
	multiplayer.multiplayer_peer = enet; active = true; players = {1: Settings.nick}
	upnp_thread = Thread.new(); upnp_thread.start(_upnp.bind(port))
	code = ""
	var rng := RandomNumberGenerator.new(); rng.randomize()
	for i in 6: code += ABC[rng.randi() % ABC.length()]
	_say("Raum wird angemeldet")
	if not await _post("h", {c = cand}): 
		if tk == token: _say("Der Raumcode-Dienst antwortet nicht. Beitritt geht nur über die IP-Adresse: " + _lan(cand))
		return
	if tk != token: return
	_say("Warte auf Mitspieler")
	var last := ""; var started := Time.get_unix_time_from_system()
	while tk == token and Time.get_unix_time_from_system() - started < 7200.0:
		var all := await _fetch("c", last if last != "" else "10m")
		if tk != token: return
		for m in all:
			last = m.id
			for q in m.d.get("c", []): punch.append([str(q[0]), int(q[1]), Time.get_ticks_msec() + 45000])
		await get_tree().create_timer(5.0 if game == null else 12.0).timeout

func join(txt: String) -> void:
	leave(); token += 1; var tk := token; txt = txt.strip_edges()
	if txt.is_empty(): _say("Gib den Raumcode deines Freundes ein."); return
	if "." in txt or ":" in txt:
		var ip := txt; var pt := PORT
		if txt.count(":") == 1: ip = txt.split(":")[0]; pt = int(txt.split(":")[1])
		_say("Verbinde mit " + ip)
		if not await _try(ip, pt, 0, tk, 6.0) and tk == token: leave("Unter dieser Adresse antwortet kein Spiel.")
		return
	code = txt.to_upper().replace(" ", "").replace("-", ""); _say("Raum wird gesucht")
	var found := await _fetch("h", "12h")
	if tk != token: return
	if found.is_empty(): leave("Kein Raum mit diesem Code gefunden. Prüfe den Code und die Internetverbindung."); return
	var there: Array = found[-1].d.get("c", [])
	var mine := await _candidates(0)
	if tk != token: return
	_say("Verbindung wird aufgebaut")
	await _post("c", {c = mine})
	var my_ext := mine.filter(func(q): return q[2] == "x").map(func(q): return q[0]); var ext := there.filter(func(q): return q[2] == "x").map(func(q): return q[0])
	var same: bool = my_ext.is_empty() or ext.is_empty() or my_ext[0] == ext[0]
	var order := {"l": 0 if same else 3, "6": 1, "x": 2}; there.sort_custom(func(a, b): return order[a[2]] < order[b[2]])
	var end := Time.get_ticks_msec() + 50000; var n := 0
	while tk == token and Time.get_ticks_msec() < end:
		var q: Array = there[n % there.size()]; n += 1
		if q[2] == "l" and not same and n > there.size(): continue
		if await _try(str(q[0]), int(q[1]), port, tk, 4.0): return
	if tk == token: leave("Keine direkte Verbindung möglich. Vermutlich blockiert ein Router oder eine Firewall. Lasst beide das Spiel in der Windows-Firewall zu oder tauscht die Rollen und versucht es noch einmal.")

func _try(ip: String, pt: int, local: int, tk: int, limit: float) -> bool:
	var e := ENetMultiplayerPeer.new()
	if e.create_client(ip, pt, 0, 0, 0, local) != OK: await get_tree().create_timer(0.3).timeout; return false
	enet = e; multiplayer.multiplayer_peer = e; var t := 0.0
	while t < limit and tk == token and e.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTING:
		await get_tree().process_frame; t += get_process_delta_time()
	if tk != token: return true
	if e.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED: active = true; _say("Verbunden"); return true
	multiplayer.multiplayer_peer = null; e.close(); return false

func leave(why := "") -> void:
	token += 1; var was := active; active = false; hosting = false; players = {}; ready_peers = {}; punch = []; keep = []; code = ""
	if enet: multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new(); enet.close(); enet = null
	if upnp_thread: upnp_thread.wait_to_finish(); upnp_thread = null
	if upnp: upnp.delete_port_mapping(port, "UDP"); upnp = null
	status = why; changed.emit()
	if was: closed.emit(why)
func _exit_tree() -> void:
	if upnp_thread: upnp_thread.wait_to_finish()
	if upnp: upnp.delete_port_mapping(port, "UDP")

func _upnp(p: int) -> void:
	var u := UPNP.new()
	if u.discover(2000, 2) == UPNP.UPNP_RESULT_SUCCESS and u.get_device_count() > 0 and u.get_gateway() and u.get_gateway().is_valid_gateway():
		if u.add_port_mapping(p, p, "IRONCLAD", "UDP", 7200) == UPNP.UPNP_RESULT_SUCCESS: upnp = u

func _lan(c: Array) -> String:
	for q in c: if q[2] == "l": return "%s:%d" % [q[0], q[1]]
	return "unbekannt"

## Eigene erreichbare Adressen: l = Heimnetz, 6 = IPv6, x = von außen sichtbar
func _candidates(want: int) -> Array:
	var u := PacketPeerUDP.new(); port = want if want > 0 else randi_range(30000, 60000)
	for i in 20:
		if u.bind(port) == OK: break
		port += 1
	var out := []
	for a in IP.get_local_addresses():
		if a.count(".") == 3 and not a.begins_with("127.") and not a.begins_with("169.254."): out.append([a, port, "l"])
		elif (a.begins_with("2") or a.begins_with("3")) and a.count(":") > 3: out.append([a, port, "6"])
	keep = []
	for s in STUN:
		var id := IP.resolve_hostname_queue_item(s[0], IP.TYPE_IPV4); var t := 0.0
		while IP.get_resolve_item_status(id) == IP.RESOLVER_STATUS_WAITING and t < 3.0: await get_tree().process_frame; t += get_process_delta_time()
		var ip := IP.get_resolve_item_address(id) if IP.get_resolve_item_status(id) == IP.RESOLVER_STATUS_DONE else ""; IP.erase_resolve_item(id)
		if ip == "": continue
		var pk := PackedByteArray([0, 1, 0, 0, 0x21, 0x12, 0xA4, 0x42]); pk.append_array(Crypto.new().generate_random_bytes(12))
		u.set_dest_address(ip, s[1]); t = 0.0; var next := 0.0; var ok := false
		while t < 2.0 and not ok:
			if t >= next: u.put_packet(pk); next += 0.5
			await get_tree().process_frame; t += get_process_delta_time()
			while u.get_available_packet_count() > 0:
				var e := parse_stun(u.get_packet(), pk.slice(8, 20))
				if not e.is_empty(): out.append([e[0], e[1], "x"]); ok = true; break
		if ok: keep = [ip, s[1]]; break
	u.close(); return out

static func parse_stun(b: PackedByteArray, id: PackedByteArray) -> Array:
	if b.size() < 20 or b[0] != 1 or b[1] != 1 or b.slice(8, 20) != id: return []
	var i := 20
	while i + 4 <= b.size():
		var ty := b[i] << 8 | b[i + 1]; var ln := b[i + 2] << 8 | b[i + 3]
		if i + 4 + ln > b.size(): return []
		if (ty == 0x20 or ty == 1) and ln >= 8 and b[i + 5] == 1:
			var x := ty == 0x20; var p := (b[i + 6] << 8 | b[i + 7]) ^ (0x2112 if x else 0); var k := [0x21, 0x12, 0xA4, 0x42] if x else [0, 0, 0, 0]
			return ["%d.%d.%d.%d" % [b[i + 8] ^ k[0], b[i + 9] ^ k[1], b[i + 10] ^ k[2], b[i + 11] ^ k[3]], p]
		i += 4 + ln + (4 - ln % 4) % 4
	return []

# ---------------------------------------------------------------- Raumcode: verschlüsselter Austausch der Adressen
func _key() -> PackedByteArray: return ("ironclad-raum-" + code).sha256_buffer()
func _topic(s: String) -> String: return "ic" + ("thema-" + code).sha256_text().substr(0, 30) + s
func _post(s: String, d: Dictionary) -> bool:
	var raw := JSON.stringify(d).to_utf8_buffer(); raw = ("%08d" % raw.size()).to_utf8_buffer() + raw
	while raw.size() % 16: raw.append(0)
	var iv := Crypto.new().generate_random_bytes(16); var a := AESContext.new(); a.start(AESContext.MODE_CBC_ENCRYPT, _key(), iv); var enc := a.update(raw); a.finish()
	return not (await _http(broker + "/" + _topic(s), Marshalls.raw_to_base64(iv + enc))).is_empty()
func _fetch(s: String, since: String) -> Array:
	var out := []; var b := await _http(broker + "/" + _topic(s) + "/json?poll=1&since=" + since, "")
	for line in b.get_string_from_utf8().split("\n", false):
		var j: Variant = JSON.parse_string(line)
		if not j is Dictionary or j.get("event", "") != "message": continue
		var raw := Marshalls.base64_to_raw(str(j.message))
		if raw.size() < 32 or raw.size() % 16: continue
		var a := AESContext.new(); a.start(AESContext.MODE_CBC_DECRYPT, _key(), raw.slice(0, 16)); var p := a.update(raw.slice(16)); a.finish()
		var n := int(p.slice(0, 8).get_string_from_ascii()); if n <= 0 or n > p.size() - 8: continue
		var d: Variant = JSON.parse_string(p.slice(8, 8 + n).get_string_from_utf8())
		if d is Dictionary: out.append({id = str(j.id), d = d})
	return out
func _http(url: String, body: String) -> PackedByteArray:
	var h := HTTPRequest.new(); h.timeout = 8.0; add_child(h)
	if h.request(url, PackedStringArray(), HTTPClient.METHOD_POST if body else HTTPClient.METHOD_GET, body) != OK: h.queue_free(); return PackedByteArray()
	var r: Array = await h.request_completed; h.queue_free()
	return r[3] if r[0] == HTTPRequest.RESULT_SUCCESS and r[1] == 200 else PackedByteArray()

func _process(dt: float) -> void:
	if hosting and enet and enet.host:
		punch_t -= dt; keep_t -= dt
		if punch_t <= 0:
			punch_t = 0.3; punch = punch.filter(func(q): return q[2] > Time.get_ticks_msec())
			for q in punch: enet.host.socket_send(q[0], q[1], PackedByteArray([0]))
		if keep_t <= 0 and not keep.is_empty(): keep_t = 12.0; enet.host.socket_send(keep[0], keep[1], PackedByteArray([0]))
	if active and game and is_instance_valid(game): _ticks(dt)

# ---------------------------------------------------------------- Lobby
@rpc("any_peer", "reliable")
func _hello(n: String, v: int, look := []) -> void:
	if not hosting: return
	var id := multiplayer.get_remote_sender_id()
	if v != version: _deny.rpc_id(id, "Ihr habt verschiedene Versionen (%d und %d). Startet beide das Spiel neu, dann wird aktualisiert." % [version, v]); return
	if game: _deny.rpc_id(id, "Dort läuft gerade ein Gefecht. Versuch es danach noch einmal."); return
	looks[id] = look; players[id] = clean(n); _lobby.rpc(players, cfg); _say("%s ist beigetreten" % players[id]); Lib.play2d(self, "ui_click", -4)
@rpc("authority", "reliable")
func _deny(why: String) -> void: leave.call_deferred(why)
@rpc("authority", "reliable")
func _lobby(p: Dictionary, c: Dictionary) -> void: players = p; cfg = c; changed.emit()
static func clean(n: String) -> String:
	n = n.strip_edges().replace("\n", " ").substr(0, 14); return n if n else "Spieler"
func set_cfg(k: String, v: Variant) -> void: cfg[k] = v; if hosting and active: _lobby.rpc(players, cfg)
## Nach einem Wechsel der Ausrüstung dem Gastgeber das neue Aussehen melden.
func tell_look() -> void:
	if active and not hosting: _look.rpc_id(1, Settings.appearance())
@rpc("any_peer", "reliable")
func _look(l: Array) -> void: if hosting: looks[multiplayer.get_remote_sender_id()] = l
func launch() -> void:
	ready_peers = {}; var c := cfg.duplicate(); c.roster = Game.roster(c.mode, players, c.versus); looks[1] = Settings.appearance()
	for q in c.roster: if looks.has(q.peer): q.look = looks[q.peer]
	_begin.rpc(c); begin_match.emit(c)
@rpc("authority", "reliable")
func _begin(c: Dictionary) -> void: begin_match.emit(c)
func _left(id: int) -> void:
	if not hosting: return
	var n: String = players.get(id, ""); players.erase(id); ready_peers.erase(id)
	if n: _say("%s hat das Spiel verlassen" % n)
	_lobby.rpc(players, cfg)
	if game: game.peer_gone(id)

# ---------------------------------------------------------------- Gefecht
func loaded() -> void:
	if hosting: ready_peers[1] = true; _check_go()
	else: _ready_for.rpc_id(1)
@rpc("any_peer", "reliable")
func _ready_for() -> void:
	if hosting: ready_peers[multiplayer.get_remote_sender_id()] = true; _check_go()
func _check_go() -> void:
	if not game or not ready_peers.has(1): return
	for p in players: if not ready_peers.has(p): return
	for s in game.soldiers: if s.alive: r_spawn.rpc(s.nid, s.global_position, s.face, s.wid_now(), s.life, s.kind if s is Bot else -1, s.max_hp)
	_go.rpc(); game.waiting = false
@rpc("authority", "reliable")
func _go() -> void: if game: game.waiting = false

func _ticks(dt: float) -> void:
	state_t -= dt; sync_t -= dt
	if game.waiting: return
	if state_t <= 0:
		state_t = 0.05 if hosting else 0.033
		var b := PackedByteArray()
		for s in (game.soldiers if hosting else [game.player]):
			if s.alive: b.append_array(pack(s))
		if not b.is_empty():
			if hosting: _state.rpc(b)
			else: _state.rpc_id(1, b)
	if hosting and sync_t <= 0: sync_t = 0.2; _sync.rpc(game.sync_data())

const REC := 18
static func pack(s: Soldier) -> PackedByteArray:
	var b := PackedByteArray(); b.resize(REC); var a := s.look(); var p := s.global_position; var f := s.net_flags()
	b.encode_u8(0, s.nid); b.encode_u8(1, f | (s.life & 15) << 4); b.encode_u8(2, clampi(ceili(255.0 * s.hp / s.max_hp), 0, 255)); b.encode_u8(3, Weapons.LIST.keys().find(s.wid_now()))
	for i in 3: b.encode_s16(4 + i * 2, clampi(roundi(p[i] * 200.0), -32767, 32767)); b.encode_s8(10 + i, clampi(roundi(s.velocity[i] * 10.0), -127, 127))
	b.encode_s16(13, roundi(atan2(a.x, a.z) * 10000.0)); b.encode_s16(15, roundi(asin(clampf(a.y, -1, 1)) * 10000.0)); return b
@rpc("any_peer", "unreliable_ordered", "call_remote", 1)
func _state(b: PackedByteArray) -> void:
	if not game: return
	var from := multiplayer.get_remote_sender_id(); var ids := Weapons.LIST.keys()
	for k in b.size() / REC:
		var o := k * REC; var s: Soldier = game.by_id.get(b.decode_u8(o))
		if not s is Bot or not s.puppet or not s.alive or (hosting and s.peer != from): continue
		var f := b.decode_u8(o + 1)
		if f >> 4 != s.life & 15: continue
		var y := b.decode_s16(o + 13) / 10000.0; var pi := b.decode_s16(o + 15) / 10000.0
		(s as Bot).net_state(Vector3(b.decode_s16(o + 4), b.decode_s16(o + 6), b.decode_s16(o + 8)) / 200.0, Vector3(b.decode_s8(o + 10), b.decode_s8(o + 11), b.decode_s8(o + 12)) / 10.0, Vector3(sin(y) * cos(pi), sin(pi), cos(y) * cos(pi)), f & 15, b.decode_u8(o + 2) / 255.0, ids[mini(b.decode_u8(o + 3), ids.size() - 1)])
@rpc("authority", "unreliable_ordered", "call_remote", 2)
func _sync(d: Array) -> void: if game: game.apply_sync(d)

## Sendet an alle anderen. Beim Gastgeber direkt, sonst über ihn.
func tell(what: String, args: Array) -> void:
	if not active: return
	if hosting: _tell.rpc(what, args)
	else: _tell.rpc_id(1, what, args)
const TELL := ["fire", "boom", "nade", "uav", "jet", "unit", "ushot", "spec", "sve"]
@rpc("any_peer", "reliable", "call_remote", 3)
func _tell(what: String, args: Array) -> void:
	if not game or not what in TELL: return
	var from := multiplayer.get_remote_sender_id()
	if hosting:
		for p in players: if p != 1 and p != from: _tell.rpc_id(p, what, args)
	game.callv("net_" + what, args)
# Einkäufe im Überlebensmodus
func _asker() -> Soldier:
	for s in game.soldiers: if s.peer == multiplayer.get_remote_sender_id(): return s
	return null
@rpc("any_peer", "reliable")
func sv_buy(key: String, cost: int) -> void: if hosting and game and game.sv: game.sv.sell(_asker(), key, cost)
@rpc("authority", "reliable")
func sv_gift(key: String) -> void: if game and game.sv: game.sv.ev.gift(key)
@rpc("authority", "reliable")
func sv_got(key: String) -> void: if game and game.sv: game.sv.got(key)
@rpc("any_peer", "reliable")
func sv_unit(kind: String, pos: Vector3, yaw: float) -> void:
	if hosting and game and game.sv and _asker(): game.sv.spawn_unit(kind, _asker().nid, pos, yaw)
@rpc("any_peer", "reliable")
func sv_ready() -> void: if hosting and game and game.sv and _asker(): game.sv.ready_[_asker().nid] = true

func send_dmg(v: Soldier, k: Soldier, dm: float, part: String, dir: Vector3, wn: String, pos: Vector3) -> void:
	_dmg.rpc_id(v.peer if hosting else 1, v.nid, k.nid if k else 0, dm, part, dir, wn, pos)
@rpc("any_peer", "reliable")
func _dmg(v: int, k: int, dm: float, part: String, dir: Vector3, wn: String, pos: Vector3) -> void:
	if not game: return
	var s: Soldier = game.by_id.get(v)
	if s and s.alive: game.deal(s, dm, game.by_id.get(k), part, dir, wn, pos)
@rpc("any_peer", "reliable")
func _i_died(k: int, wn: String, head: bool, dir: Vector3, dm: float) -> void:
	if not hosting or not game: return
	for s in game.soldiers:
		if s.peer == multiplayer.get_remote_sender_id() and s.alive:
			s.hit_dir = dir; s.hit_dmg = dm; (s as Bot)._die(dir, dm, s.chest()); game.died(s, game.by_id.get(k), wn, head); return
@rpc("authority", "reliable")
func _died(v: int, k: int, wn: String, head: bool, dir: Vector3, dm: float, pos: Vector3) -> void:
	if not game: return
	var s: Soldier = game.by_id.get(v)
	if s == null: return
	if s is Bot and s.alive: s._die(dir, dm, pos)
	game.died(s, game.by_id.get(k), wn, head)
@rpc("authority", "reliable")
func r_spawn(n: int, pos: Vector3, face: float, id: String, life: int, kind := -1, mhp := 100.0) -> void:
	if not game: return
	var s: Soldier = game.by_id.get(n)
	if s is Bot and kind >= 0: s.mark(kind, mhp)
	if s: game.respawn.erase(s); s.life = life; s.spawn(pos, face, id)
@rpc("any_peer", "reliable")
func want_spawn() -> void:
	if not hosting or not game: return
	for s in game.respawn: if s.peer == multiplayer.get_remote_sender_id(): game.respawn[s] = 0.0
@rpc("any_peer", "reliable")
func barrel(i: int, dm: float, k: int) -> void:
	if hosting and game: game.barrel_index(i, dm, game.by_id.get(k))
@rpc("authority", "reliable")
func barrel_gone(i: int) -> void: if game: game.barrel_remove(i)
@rpc("authority", "reliable")
func r_tag(id: int, n: int) -> void: if game: game.mx.got(id, n)
@rpc("authority", "reliable")
func r_end(t: int) -> void: if game: game._end(t == game.player.team)
@rpc("authority", "reliable")
func r_gone(n: int) -> void: if game: game.remove_soldier(n)
