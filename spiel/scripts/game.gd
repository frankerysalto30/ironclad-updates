class_name Game
extends Node3D
## Spielablauf: Teams, Modi, Punkte, Abschussserien, Schadensmodell.

signal finished
const MODES := ["TEAM-DEATHMATCH", "HERRSCHAFT", "ÜBERLEBEN", "1 GEGEN 1", "FREI FÜR ALLE", "ABSCHUSS BESTÄTIGT", "STÜTZPUNKT", "WAFFENSPIEL", "KAMPAGNE"]
const SERIES := [0, 1, 4, 5, 6]     # Modi mit Abschussserien
const DUO := [0, 1, 5, 6]            # Modi mit zwei Teams und Bots
const Modes := preload("res://scripts/modes.gd")
var mx: Modes
const Replay := preload("res://scripts/replay.gd")
var rp: Replay
const CAMP := 8
const Campaign := preload("res://scripts/campaign.gd")
var cp: Campaign             # nur in der Kampagne
var map_i := 0
const Special := preload("res://scripts/special.gd")
var sx: Special
const Mut := preload("res://scripts/mutators.gd")
var mt: Mut
var mu := {}                 # aktive Spielvarianten
var day := ""                # Datum, wenn das der Tageseinsatz ist
var wait_k := 1.0
const Orders := preload("res://scripts/orders.gd")
const NAMES_A := ["Falke", "Kessler", "Brandt", "Okafor", "Reyes", "Lindqvist", "Tanaka", "Moreau", "Adeyemi", "Novak"]
const NAMES_B := ["Volkov", "Drago", "Sable", "Wraith", "Kovac", "Marek", "Ivanov", "Rook", "Jager", "Zarek", "Orlov", "Hex"]
const STREAKS := [["DROHNE", 3], ["LUFTSCHLAG", 5], ["JUGGERNAUT", 8], ["GESCHÜTZTURM", 0], ["HUBSCHRAUBER", 0]]
const Survival := preload("res://scripts/survival.gd")
signal shop
signal cards
var sv: Survival             # nur im Überlebensmodus

var world: World
var fx: FX
var hud: HUD
var player: Player
var soldiers: Array[Soldier] = []
var bots: Array[Bot] = []
var grenades: Array[Grenade] = []
var pickups: Array = []
var mode := 0
var teams := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var limit := 50
var time_left := 600.0
var frozen := true
var paused := false
var over := false
var record := false
var countdown := 5.0
var uav := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var have := [0, 0, 0, 0, 0]
var flags: Array = []
var wave := 0
var wave_left := 0
var wave_t := 0.0
var respawn := {}
var music: AudioStreamPlayer
var amb: AudioStreamPlayer
var skill := 0.5
var los_q: PhysicsRayQueryParameters3D
var net: Node                # nur im Mehrspieler gesetzt
var master := true           # dieser PC rechnet Bots und Punkte
var waiting := false         # warten, bis alle geladen haben
var by_id := {}

## Mitspielerliste: Menschen zuerst, dann Bots. ppl: Verbindungsnummer -> Name
static func roster(m: int, ppl: Dictionary, versus := false, size := [6, 6]) -> Array:
	var r := []; var cnt := [0, 0]; var i := 0
	if Modes.solo(m):     # acht Spieler, jeder für sich
		var nm := NAMES_A.slice(0, 4) + NAMES_B.slice(0, 4)
		for p in ppl: r.append({team = i, nick = ppl[p], peer = p}); i += 1
		while i < 8: r.append({team = i, nick = nm[i], peer = 0}); i += 1
		for k in 8: r[k].skin = [3, 0, 4, 1, 3, 2, 3, 4][k]; r[k].nid = k + 1
		return r
	if m == CAMP:
		r.append({team = 0, nick = ppl[1], peer = 1, skin = 0, nid = 1})
		for k in Campaign.NAMES.size(): r.append({team = 0, nick = Campaign.NAMES[k], peer = 0, skin = [0, 1, 2, 0, 4][k], nid = r.size() + 1})
		for k in Campaign.FOES: r.append({team = 1, nick = NAMES_B[k % NAMES_B.size()], peer = 0, skin = 3 + k % 2, nid = r.size() + 1})
		return r
	for p in ppl:
		var t := i % 2 if m == 3 or (versus and m in DUO) else 0
		r.append({team = t, nick = ppl[p], peer = p}); cnt[t] += 1; i += 1
	var want: Array = size
	if m == 2: want = [6 + ppl.size(), 12]     # sechs Plätze für angeheuerte Trupps
	elif m == 3: want = [1, 1]
	for t in 2:
		var names: Array = NAMES_A if t == 0 else NAMES_B
		for k in maxi(0, want[t] - cnt[t]): r.append({team = t, nick = names[k], peer = 0})
	var ix := [0, 0]
	for q in r:
		q.skin = ix[q.team] % 3 if q.team == 0 else 3 + (1 if ix[1] % 3 == 2 else 0); ix[q.team] += 1; q.nid = r.find(q) + 1
	return r
func other(t: int) -> bool: return t != player.team
func humans() -> Array: return soldiers.filter(func(s): return s.human)
func human_near(p: Vector3) -> Soldier:
	var best: Soldier = player; var bd := 1e9
	for s in soldiers:
		if s.human and s.alive and s.global_position.distance_to(p) < bd: best = s; bd = s.global_position.distance_to(p)
	return best

func start(w: World, m: int, cfg := {}, n: Node = null) -> void:
	net = n; master = net == null or net.hosting; waiting = net != null
	if net: net.game = self
	world = w; mode = m; diff = cfg.get("diff", Settings.diff); skill = SKILL[diff]
	los_q = PhysicsRayQueryParameters3D.new(); los_q.collision_mask = 1
	fx = FX.new(); add_child(fx); rp = Replay.new(); rp.g = self; add_child(rp)
	var me = net.me() if net else 1; var list: Array = cfg.roster if cfg.has("roster") else roster(mode, {1: "Du"}, false, [int(cfg.get("rules", {}).get("mates", 5)) + 1, int(cfg.get("rules", {}).get("foes", 6))])
	player = Player.new(); player.game = self; player.team = list.filter(func(q): return q.peer == me)[0].team; add_child(player)
	for q in list:
		var s: Soldier
		if q.peer == me: s = player; s.nick = q.nick; soldiers.append(s)
		else: s = _bot(q.team, q.nick, q.skin, q.get("look", []))
		s.nid = q.nid; s.peer = q.peer; s.human = q.peer != 0; s.puppet = s != player and (s.human or not master); by_id[s.nid] = s
	hud = HUD.new(); hud.game = self; add_child(hud)
	limit = [50, 150, 0, 15, 20, 30, 150, Modes.LADDER.size(), 0][mode]; time_left = [600.0, 720.0, 0.0, 600.0, 600.0, 600.0, 600.0, 720.0, 0.0][mode]; mx = Modes.new(); add_child(mx)
	var ru: Dictionary = cfg.get("rules", {}); day = cfg.get("daily", ""); wait_k = [0.0, 1.0, 2.0][ru.get("wait", 1)]
	if not mode in [2, 7, 8]: limit = maxi(1, int(limit * [0.5, 1.0, 2.0][ru.get("lim", 1)])); time_left *= [0.5, 1.0, 2.0][ru.get("time", 1)]
	mt = Mut.new(); add_child(mt); mt.setup(self, cfg.get("mu", []) if mode != CAMP else []); mu = mt.on; mx.setup(self)
	if mode == 2: sv = Survival.new(); add_child(sv); sv.setup(self)
	if mode == 1:
		for i in 3: flags.append({pos = world.flags[i], own = -1, prog = 0.0, name = "ABC"[i], node = _flag_node(world.flags[i]), was = -1})
	sx = Special.new(); add_child(sx); sx.setup(self)
	if mode == CAMP: cp = Campaign.new(); add_child(cp); cp.setup(self, cfg.get("mission", 0)); cp.begin()
	elif master:
		for s in soldiers:
			if mode != 2 or s.human: _spawn(s, true)
		if sv and (net == null or cfg.get("squad", false)): _first_squad()     # mit Freunden nur auf Wunsch
	amb = AudioStreamPlayer.new(); amb.stream = Lib.snd("ambience").duplicate(); (amb.stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD; (amb.stream as AudioStreamWAV).loop_end = 16 * 44100; amb.volume_db = -14; amb.bus = "SFX"; add_child(amb); amb.play()
	if not cp: hud.banner(MODES[mode], ["Schalte 50 Gegner aus", "Erobere und halte A, B und C", "Verdiene Geld und kaufe an den Stationen ein", "Wer zuerst 15 Abschüsse hat, gewinnt", "Jeder gegen jeden, 20 Abschüsse", "Sammle die Marken gefallener Gegner ein", "Halte den Stützpunkt, er wechselt jede Minute", "Jeder Abschuss bringt die nächste Waffe"][mode], 4.5)
	if mu: hud.toast("SPIELVARIANTE", Mut.names(mu.keys()), "", HUD.GOLD)
	if net: net.loaded.call_deferred()
var diff := 1

func _bot(t: int, n: String, sk: int, look := []) -> Bot:
	var b := Bot.new(); add_child(b); b.setup(self, t, n, sk, look); b.skill = clampf((skill if t != player.team else ALLY[diff]) + randf_range(-0.08, 0.08), 0.05, 1); bots.append(b); soldiers.append(b); return b

func bot_weapon(b: Bot) -> String:
	if mu.has("pistole") or mu.has("scharf"): return mt.gun_for("m4", true)
	if b.kind >= 0: return Survival.KINDS[b.kind].w.pick_random()
	if mode == Modes.GG: return mx.bot_gun(b)
	var p := ["m4", "kr74", "mp9", "kr47", "br17", "pp19", "m870", "vx10", "sg12", "svk", "sk5", "mk16", "rk74", "lm60", "dm14", "sd9"]
	return p[randi() % p.size()] if randf() < 0.55 else p[0 if b.team % 2 == 0 else 1]
const SKILL := [0.12, 0.34, 0.58, 0.90]     # Rekrut, Soldat, Veteran, Elite
const ALLY := [0.42, 0.46, 0.56, 0.68]
func bot_dmg() -> float: return [0.36, 0.52, 0.72, 1.0][diff]

# ---------------------------------------------------------------- Welt-Abfragen
func ray(a: Vector3, b: Vector3, mask := 5) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, mask))
func los(a: Vector3, b: Vector3) -> bool:
	los_q.from = a; los_q.to = b
	return get_world_3d().direct_space_state.intersect_ray(los_q).is_empty()
func nav_point(p: Vector3) -> Vector3: return NavigationServer3D.map_get_closest_point(get_world_3d().navigation_map, p)
func surface(r: Dictionary) -> String:
	if r.collider == world.body: return world.kinds[r.shape] if r.shape < world.kinds.size() else "concrete"
	return "metal" if r.collider is Node and r.collider.is_in_group("barrel") else "concrete"
func friend_in_line(b: Bot, o: Vector3, d: Vector3, dist: float) -> bool:
	for s in soldiers:
		if s != b and s.team == b.team and s.alive:
			var v := s.chest() - o; var t := v.dot(d)
			if t > 0.3 and t < dist and (v - d * t).length() < 0.55: return true
	return false

## Schuss mit Durchschlag. Rückgabe: Bit0 Treffer, Bit1 Kopf, Bit2 Kill
func shoot(from: Soldier, o: Vector3, d: Vector3, w: Dictionary, id: String, mz: Vector3, trace: bool) -> int:
	var out := 0; var pos := o; var left := 320.0; var pen := 1.0; var ex: Array[RID] = []; var end := o + d * 320.0
	ex.append(from.get_rid()); var done: Array[Soldier] = [from]
	for i in 6:
		var q := PhysicsRayQueryParameters3D.create(pos, pos + d * left, 1 | (2 if from != player else 0)); q.exclude = ex
		var r := get_world_3d().direct_space_state.intersect_ray(q)
		while not r.is_empty() and r.collider is Bot:
			ex.append(r.collider.get_rid()); q.exclude = ex; r = get_world_3d().direct_space_state.intersect_ray(q)
		var reach := left if r.is_empty() else pos.distance_to(r.position)
		var s: Soldier = null; var part := "chest"; var hp_ := Vector3.ZERO
		for b in bots:
			if not b.alive or b.team == from.team or done.has(b): continue
			var h: Dictionary = b.hit_ray(pos, d, reach)
			if not h.is_empty(): s = b; part = h.part; hp_ = h.pos; reach = maxf(h.t, 0.001)
		if s == null and not r.is_empty() and r.collider is Player:
			var pl: Player = r.collider; ex.append(pl.get_rid())
			if done.has(pl) or pl.team == from.team or not pl.alive: continue
			s = pl; hp_ = r.position; part = "head" if r.position.y > pl.global_position.y + pl.cap.height - 0.27 else "chest"
		if s:
			end = hp_; done.append(s); if s is Player: ex.append(s.get_rid())
			var dm: float = Weapons.damage_at(w, o.distance_to(hp_)) * pen * (w.head if part == "head" else (Bot.MULT[part] as float))
			fx.impact("flesh", hp_, -d)
			if s is Bot: s.flinch(d, part, dm)
			out |= 1 | (2 if part == "head" else 0)
			var bh := ray(hp_ + d * 0.4, hp_ + d * 2.6, 1)
			if bh: fx.decal("blood", bh.position, bh.normal, randf_range(0.5, 1.1))
			if from == player: pierced = pen < 1.0
			if deal(s, dm, from, part, d, w.name, hp_): out |= 4
			if from == player: hud.dmg_num(hp_, dm, part == "head", s)
			pen *= 0.6; left -= pos.distance_to(hp_); pos = hp_
			if w.dmg < 35 or w.has("pellets"): break
			continue
		if r.is_empty(): break
		end = r.position; var c: Object = r.collider
		if c is Node and c.is_in_group("barrel"): barrel_hit(c, w.dmg, from)
		if from == player or randf() < 0.6 or r.position.distance_to(player.global_position) < 12: fx.impact(surface(r), r.position, r.normal)
		# dünnes Material durchschlagen
		if pen == 1.0 and not w.has("pellets") and w.dmg >= 24:
			var back := ray(r.position + d * 0.32, r.position, 1)
			if back and back.position.distance_to(r.position) > 0.005: pen *= 0.5; pos = back.position + d * 0.02; left = 80; continue
		break
	if mu and out | int(end.distance_to(o) < 319.0): mt.bullet(from, end - d * 0.15)
	if trace: fx.tracer(mz, end, 260.0, Record.tracer() if from == player else Color(0, 0, 0, 0)); rp.shot(from, end, w.has("supp"))
	if net and fired.get(from, -1) != Engine.get_process_frames() * 1000 + Engine.get_physics_frames() % 1000:
		fired[from] = Engine.get_process_frames() * 1000 + Engine.get_physics_frames() % 1000; net.tell("fire", [from.nid, o, d, w.has("supp")])
	if from != player and player and player.alive and from.team != player.team:
		var v := player.eye() - o; var t := v.dot(d)
		if t > 2.0 and t < o.distance_to(end) + 3.0:
			var cp := o + d * t
			if cp.distance_to(player.eye()) < 1.6 and randf() < 0.7: Lib.play3d(self, "whiz_%d" % (randi() % 4), cp, 0, 14); player.add_shake(0.05)
	return out

var fired := {}

## Schaden an der richtigen Stelle abrechnen: jede Figur gehört genau einem PC.
func deal(s: Soldier, dm: float, from: Soldier, part: String, dir: Vector3, wn: String, pos: Vector3) -> bool:
	if rp.on or (s.team == (from.team if from else -1) and s != from): return false
	if sv and from and from.human and s.team == 1 and sv.ev.insta > 0.0: dm = 9999.0 if (s as Bot).kind != Survival.JUGG else dm * 3.0
	if mu: dm = mt.damage(dm, s, from, part, wn)
	if mu and dm <= 0.0: return false
	if not s.puppet: return s.hurt(dm, from, part, dir, wn, pos)
	s.last_hurt = now_()
	net.send_dmg(s, from, dm, part, dir, wn, pos); return false
func now_() -> float: return Soldier.clock

# Anzeige von Ereignissen anderer PCs
func net_fire(n: int, o: Vector3, d: Vector3, quiet := false) -> void:
	var s: Bot = by_id.get(n) as Bot
	if s == null or not s.alive: return
	var mz: Vector3 = s.gun.global_transform * s.muzzle; s.shot_fx(mz, quiet); heard(s, 14 if quiet else (60 if s.human else 38), quiet)
	var r := ray(o, o + d * 320, 1); var e: Vector3 = r.position if r else o + d * 320
	for b in bots:
		if b.alive and b.team != s.team:
			var h: Dictionary = b.hit_ray(o, d, o.distance_to(e))
			if h: e = h.pos; r = {}; fx.impact("flesh", e, -d)
	if r: fx.impact(surface(r), r.position, r.normal)
	fx.tracer(mz, e); rp.shot(s, e, quiet)
func net_boom(pos: Vector3, rad: float, big: float) -> void: _boom(pos, rad, big)
func net_nade(n: int, k: String, pos: Vector3, vel: Vector3, t: float) -> void:
	if by_id.has(n): Grenade.throw(self, by_id[n], k, pos, vel, t, true)
func net_uav(t: int, d: float) -> void: uav[t] = d
func net_spec(n: int, id: String, at: Vector3) -> void: if by_id.has(n) and id in ["schock", "lock"]: sx.fire(by_id[n], id, at)
func net_sve(what: String, id: int, at: Vector3, s: String) -> void: if sv and not master: sv.ev.go(what, id, at, s)
func net_jet(p: Vector3, d: Vector3) -> void: _jet_fx(p, d)
func _boom(pos: Vector3, rad: float, big: float) -> void:
	fx.explosion(pos, big); rp.boom(pos, rad, big)
	if player: player.add_shake(clampf(1.0 - player.global_position.distance_to(pos) / (rad * 4.0), 0, 1) * 0.95)
	for b in bots:
		if not b.alive and b.sim.active and b.global_position.distance_to(pos) < rad:
			for pb in b.bones: pb.apply_central_impulse((pb.global_position - pos).normalized() * 25 + Vector3.UP * 12)

func explode(pos: Vector3, rad: float, dmg: float, from: Soldier, wn: String, big := 1.0) -> void:
	_boom(pos, rad, big)
	if net: net.tell("boom", [pos, rad, big])
	var o := pos + Vector3.UP * 0.4; var hitp := false; var kill := false
	for s in soldiers.duplicate():
		if not s.alive or (from and s.team == from.team and s != from): continue
		var d: float = s.chest().distance_to(o)
		if d < rad and (los(o, s.chest()) or los(o, s.eye())):
			var k: bool = deal(s, dmg * pow(1.0 - d / rad, 0.7) * (0.7 if s == from else 1.0), from, "chest", ((s.chest() - o).normalized() + Vector3.UP * 0.5).normalized(), wn, s.chest())
			if from == player and s != player: hitp = true; kill = kill or k
	if hitp: hud.hit(kill, false)
	for b in world.barrels.duplicate():
		if is_instance_valid(b) and b.global_position.distance_to(pos) < rad * 0.8: get_tree().create_timer(randf_range(0.1, 0.3)).timeout.connect(_chain.bind(b.get_instance_id(), from.get_instance_id() if from else 0))

func _chain(id: int, fr: int) -> void:
	if is_instance_id_valid(id): barrel_hit(instance_from_id(id), 200, instance_from_id(fr) as Soldier if fr and is_instance_id_valid(fr) else null)

func barrel_index(i: int, dm: float, k: Soldier) -> void:
	for b in world.barrels: if is_instance_valid(b) and b.get_meta("i") == i: barrel_hit(b, dm, k); return
func barrel_remove(i: int) -> void:
	for b in world.barrels: if is_instance_valid(b) and b.get_meta("i") == i: world.barrels.erase(b); b.get_parent().queue_free(); return

func barrel_hit(b: Node, dmg: float, from: Soldier) -> void:
	if not master: net.barrel.rpc_id(1, b.get_meta("i"), dmg, from.nid if from else 0); return
	var h: float = b.get_meta("hp") - dmg; b.set_meta("hp", h)
	if h <= 0 and world.barrels.has(b):
		if net: net.barrel_gone.rpc(b.get_meta("i"))
		world.barrels.erase(b); var p: Vector3 = b.global_position; b.get_parent().queue_free(); explode(p, 6.5, 170, from, "Explosives Fass", 1.15)

func heard(who: Soldier, r: float, quiet := false) -> void:
	if not quiet or who == player: who.last_shot = who.now()
	if not master: return
	for b in bots:
		if b.calm:
			if not quiet and b.alive and b.team != who.team and b.global_position.distance_to(who.global_position) < r * 0.7: cp.raise(b)
			continue
		if b.alive and b.team != who.team and not b.visible_now and b.lost_t > 2.5 and b.global_position.distance_to(who.global_position) < r and randf() < 0.16:
			b.target = who; b.last_known = nav_point(who.global_position + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4))); b.lost_t = 2.6; b.repath = 0

# ---------------------------------------------------------------- Punkte und Tod
func died(v: Soldier, k: Soldier, weapon: String, head: bool) -> void:
	if net:
		if master: net._died.rpc(v.nid, k.nid if k else 0, weapon, head, v.hit_dir, v.hit_dmg, v.hit_pos)
		elif v == player and not told: told = true; net._i_died.rpc_id(1, k.nid if k else 0, weapon, head, v.hit_dir, v.hit_dmg); return
		if v == player: told = false
	var v_streak := v.streak; v.deaths += 1; v.streak = 0
	if v == player and k and k != v: nemesis = k; row_deaths += 1
	if k and k != v and k.team != v.team:
		k.kills += 1; k.streak += 1; k.score += 100; var first_blood := not blood; blood = true
		if mode in [0, 3, 4] and not over and master: teams[k.team] += 1
		if k == player and v.puppet: hud.hit(true, head)
		if k == player:
			Settings.total_kills += 1
			var rev := nemesis == v; var pts := 100; var lines := ["GEGNER AUSGESCHALTET"]
			if head: pts += 50; lines.append("KOPFSCHUSS")
			var d := k.global_position.distance_to(v.global_position)
			best_streak = maxi(best_streak, k.streak); far = maxf(far, d)
			if head: heads += 1
			if nemesis == v: pts += 50; lines.append("RACHE"); nemesis = null
			if v_streak >= 4: pts += 50; lines.append("SERIE BEENDET")
			if first_blood: pts += 50; lines.append("ERSTER ABSCHUSS")
			if d > 45: pts += 50; lines.append("DISTANZSCHUSS %d M" % int(d))
			if player.now() - multi_t < 3.5: multi += 1
			else: multi = 1
			multi_t = player.now()
			if multi > 1: pts += 50 * (multi - 1); lines.append(["", "", "DOPPELKILL", "DREIFACHKILL", "VIERFACHKILL", "MASSAKER"][mini(multi, 5)])
			k.score += pts - 100; Settings.xp += pts; hud.points(pts, lines); Orders.kill(self, weapon, head, d, multi, k.streak); Record.kill(self, v, weapon, head, d, multi, first_blood, rev, v_streak); pierced = false; sx.kill()
			if sv and player.alive and player.jug <= 0.0: player.hp = minf(player.max_hp, player.hp + 7.0 * sv.ev.lvl("raub"))
			Lib.play2d(self, "headshot" if head else "kill", -5)
			for i in 3:
				if k.streak == STREAKS[i][1] and mode in SERIES: have[i] += 1; hud.banner(STREAKS[i][0] + " BEREIT", "Taste %d drücken" % (i + 3), 2.6); Lib.play2d(self, "streak", -4)
		elif master and not k.human and k.streak == 5 and mode in SERIES:
			uav[k.team] = 18.0
			if net: net.tell("uav", [k.team, 18.0])
	rp.died(v, k, weapon, head); hud.feed(k, v, weapon, head); mx.on_died(v, k, weapon)
	if mu: mt.died(v, k)
	if cp: cp.on_died(v); return
	if mode == 2 and v.team == 1:
		wave_left -= 1
		if master:
			sv.on_died(v, k, head)
			if wave_left <= 0 and not over: sv.cleared()
			if wave_left <= 0 and net: net._sync.rpc(sync_data())
		return
	if v.human and mode == 2:
		# Im Team geht es weiter, solange noch ein Mensch steht. Gefallene kommen mit der nächsten Welle zurück.
		if master and not humans().any(func(s): return s.alive): _end_team(1)
		return
	if mode == 2: return
	respawn[v] = 4.0 * wait_k if v.human else randf_range(3.0, 5.5)
	if master and mode in [0, 3, 4]:
		for t in teams.size():
			if teams[t] >= limit: _end_team(t)
const Record := preload("res://scripts/record.gd")
var got := {}                # Medaillen in diesem Gefecht
var row_deaths := 0
var boom_t := -9.0
var pierced := false
var played := 0.0
var multi := 0
var blood := false
var nemesis: Soldier
var best_streak := 0
var heads := 0
var far := 0.0
var told := false
var multi_t := -9.0

func _spawn(s: Soldier, first := false, at := Vector3.INF) -> void:
	var pts: Array = world.spawns[s.team % 2] if not Modes.solo(mode) else world.spawns[0] + world.spawns[1] + world.zones.slice(1); var best: Vector3 = pts[soldiers.find(s) % pts.size()]
	if at != Vector3.INF: best = at
	elif not first or mode == 2 or Modes.solo(mode):
		var cand := pts.duplicate()
		if mode != 2 and not first:
			for i in 14: cand.append(nav_point(Vector3(randf_range(-33, 33), 0.1, randf_range(-41, 41))))
		elif s.team == 1:
			for i in 10: cand.append(nav_point(Vector3((-1 if randf() < 0.5 else 1) * randf_range(28, 34), 0.1, randf_range(-40, 40))))
		var bs := -1e9
		for p: Vector3 in cand:
			var sc := randf() * 4.0
			if p.y > 1.0 or p.distance_to(Vector3(p.x, 0.1, p.z)) > 0.6: continue
			for o in soldiers:
				if o == s or not o.alive: continue
				var d := o.global_position.distance_to(p)
				if o.team != s.team:
					sc -= maxf(0, 26 - d) * 2.0
					if d < 45 and los(o.eye(), p + Vector3.UP * 1.3): sc -= 30
				else: sc += maxf(0, 18 - d) * 0.35 - (40.0 if d < 1.4 else 0.0)
			if sc > bs: bs = sc; best = p
	var c := Vector3(0, 0, 0) - best
	if first and mode != 2 and not Modes.solo(mode): c = Vector3(0, 0, -best.z)
	var fc := atan2(-c.x, -c.z); var id := bot_weapon(s) if not s.human else (s.wid_now() if s is Bot else Settings.primary)
	s.life += 1; s.spawn(best, fc, id)
	if net and not waiting: net.r_spawn.rpc(s.nid, best, fc, id, s.life, s.kind if s is Bot else -1, s.max_hp)

func objective(b: Bot) -> Vector3:
	if cp: return cp.objective(b)
	if mode == 2 and b.team == 1: return nav_point(human_near(b.global_position).global_position + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3)))
	if mode == 2: return nav_point(human_near(b.global_position).global_position + Vector3(randf_range(-9, 9), 0, randf_range(-9, 9)))
	if mode == 1 and randf() < 0.85:
		var best := Vector3.ZERO; var bs := 1e9
		for f in flags:
			var sc: float = b.global_position.distance_to(f.pos) * randf_range(0.6, 1.5) + (45.0 if f.own == b.team else 0.0)
			if sc < bs: bs = sc; best = f.pos
		return nav_point(best + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3)))
	var mo := mx.objective(b)
	if mo != Vector3.INF: return mo
	var e := Vector3.ZERO; var n := 0
	for s in soldiers:
		if s.team != b.team and s.alive: e += s.global_position; n += 1
	if n and randf() < 0.6: return nav_point(e / n + Vector3(randf_range(-20, 20), randf_range(0, 3.6), randf_range(-16, 16)))
	return nav_point(Vector3(randf_range(-34, 34), randf_range(0, 4), randf_range(-36, 36)))

func _process(dt: float) -> void:
	if paused: return
	Soldier.clock += dt
	if waiting: return
	if countdown > 0.0:
		var o := ceili(countdown); countdown -= dt
		if ceili(countdown) != o and countdown > 0 and countdown < 3: Lib.play2d(self, "beep", -10)
		if countdown <= 0.0: frozen = false; Lib.play2d(self, "beep", -6, 1.5)
		return
	if over: return
	played += dt; _scavenge()
	for i in uav.size(): uav[i] = maxf(0, uav[i] - dt)
	if respawn.has(player) and player.just("use"):
		if master: respawn[player] = 0.0
		else: net.want_spawn.rpc_id(1)
	for s in respawn.keys():
		respawn[s] -= dt
		if not master: continue
		if respawn[s] <= 0.0 and (s.human or s.dead_t > 2.5): respawn.erase(s); _spawn(s)
	if mode == 2: _survival(dt); return
	if cp: cp.tick(dt); return
	time_left -= dt
	if mode == 1: _domination(dt)
	mx.tick(dt)
	if time_left <= 0.0 and master and not over: _end_team(teams.find(teams.max()))

func _end_team(t: int) -> void:
	if over: return
	if net: net.r_end.rpc(t)
	_end(t == player.team)

# Spielstand vom Gastgeber
func sync_data() -> Array:
	var sc := []
	for s in soldiers: sc.append([s.nid, s.score, s.kills, s.deaths, s.money])
	return [teams, time_left, wave, wave_left, wave_t, flags.map(func(f): return [f.own, f.prog]), sc, sv.ready_n if sv else 0, mx.sync(), sv.state() if sv else []]
func apply_sync(d: Array) -> void:
	mx.apply(d[8]); teams = d[0]; time_left = d[1]; wave_left = d[3]; wave_t = d[4]
	if d[2] != wave: wave = d[2]; _wave_start()
	for i in mini(flags.size(), d[5].size()):
		var o: int = flags[i].own; flags[i].own = d[5][i][0]; flags[i].prog = d[5][i][1]
		if flags[i].own != o and flags[i].own >= 0 and mode == 1: _flag_event(flags[i], flags[i].own)
		if mode == Modes.HP and flags[i].own >= 0 and flags[i].own != mx.had: mx._taken(flags[i].own)
	for q in d[6]:
		var s: Soldier = by_id.get(q[0])
		if s: s.score = q[1]; s.kills = q[2]; s.deaths = q[3]; s.money = q[4]
	if sv:
		sv.ready_n = d[7]
		if d.size() > 9: sv.apply_state(d[9])
func peer_gone(id: int) -> void:
	for s in soldiers.duplicate():
		if s.peer == id:
			if net: net.r_gone.rpc(s.nid)
			hud.banner("%s IST WEG" % s.nick.to_upper(), "Verbindung getrennt", 3.0); remove_soldier(s.nid)
			if mode == 3: _end_team(player.team)
			elif mode == 2 and not humans().any(func(h): return h.alive): _end_team(1)
func remove_soldier(n: int) -> void:
	var s: Soldier = by_id.get(n)
	if s == null or s == player: return
	by_id.erase(n); soldiers.erase(s); bots.erase(s); respawn.erase(s); s.alive = false
	for b in bots: if b.target == s: b.target = null; b.visible_now = false
	if s is Bot: s.model.visible = false; s.gun.visible = false if s.gun else false; s.tag.visible = false; s.shape.disabled = true
	s.set_physics_process(false); s.set_process(false)

func _end(win: bool) -> void:
	if over: return
	over = true; frozen = true; var bonus := 0
	if cp: bonus = 300 * cp.stars
	elif mode != 2: bonus = 1000 if win else 400
	else: bonus = wave * 150; record = wave > Settings.best_wave; Settings.best_wave = maxi(Settings.best_wave, wave)
	Settings.xp += bonus
	if win and not cp: Settings.wins += 1
	if win and day: Mut.daily_win(self)
	if win and mode != 2 and not cp: Orders.on(self, "win")
	Record.finish(self, win); Settings.save_cfg(); Lib.play2d(self, "streak", 0, 1.0 if win else 0.6)
	if rp.ready_():
		hud.banner("SIEG" if win else "GEFECHT VORBEI", "", 1.3); await get_tree().create_timer(1.3).timeout
		if rp.ready_(): rp.play(); await rp.done
	hud.result(win, bonus)
	get_tree().create_timer(7.0).timeout.connect(func(): finished.emit())

# ---------------------------------------------------------------- Herrschaft
func _flag_node(p: Vector3, r := 4.5) -> Node3D:
	var n := Node3D.new(); add_child(n); n.global_position = p
	var ring := MeshInstance3D.new(); var t := TorusMesh.new(); t.inner_radius = r - 0.15; t.outer_radius = r; t.rings = 64; t.ring_segments = 6; ring.mesh = t; ring.scale.y = 0.25; ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color.WHITE; m.emission_enabled = true; ring.material_override = m; n.add_child(ring)
	var pole := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = 0.035; c.bottom_radius = 0.045; c.height = 4.2; pole.mesh = c; pole.position.y = 2.1; pole.material_override = world.mats["steel"]; n.add_child(pole)
	var fl := MeshInstance3D.new(); var q := PlaneMesh.new(); q.size = Vector2(1.5, 0.95); q.orientation = PlaneMesh.FACE_Z; q.subdivide_width = 14; fl.mesh = q; fl.position = Vector3(0.78, 3.6, 0)
	var sm := ShaderMaterial.new(); sm.shader = preload("res://shaders/flag.gdshader"); fl.material_override = sm; n.add_child(fl)
	n.set_meta("mat", m); n.set_meta("flag", sm)
	return n
func _domination(dt: float) -> void:
	for f in flags:
		var c := [0, 0]
		for s in soldiers:
			if s.alive and Vector2(s.global_position.x - f.pos.x, s.global_position.z - f.pos.z).length() < 4.5 and absf(s.global_position.y - f.pos.y) < 2.5: c[s.team] += 1
		f.pl = player.alive and player.global_position.distance_to(f.pos) < 4.6
		if not master: pass
		elif (c[0] > 0) != (c[1] > 0):
			var t := 0 if c[0] > 0 else 1; var dir := 1.0 if t == 0 else -1.0
			if f.own != t:
				f.prog = clampf(f.prog + dir * dt * (0.11 + 0.05 * mini(c[t], 4)), -1, 1)
				if f.own >= 0 and signf(f.prog) == dir: f.own = -1
				if absf(f.prog) >= 1.0:
					f.own = t; _flag_event(f, t)
					for s in soldiers:
						if s.human and s.alive and s.team == t and s.global_position.distance_to(f.pos) < 4.6: s.score += 200
		elif c[0] == 0 and f.own >= 0: f.prog = move_toward(f.prog, 1.0 if f.own == 0 else -1.0, dt * 0.2)
		var col := Color(0.8, 0.8, 0.8) if f.own < 0 else (Color(0.2, 0.6, 1.0) if not other(f.own) else Color(1.0, 0.2, 0.13))
		flag_color(f, col)
		if f.own >= 0: teams[f.own] += dt * 0.42
	for i in 2:
		if teams[i] >= limit and master: _end_team(i)
func flag_color(f: Dictionary, col: Color) -> void:
	var m: StandardMaterial3D = f.node.get_meta("mat"); m.albedo_color = col; m.emission = col; m.emission_energy_multiplier = 1.6; (f.node.get_meta("flag") as ShaderMaterial).set_shader_parameter("col", col)
func _flag_event(f: Dictionary, t: int) -> void:
	var us := not other(t); hud.banner("%s EROBERT" % f.name if us else "%s VERLOREN" % f.name, "", 1.8); Lib.play2d(self, "beep", -6, 1.4 if us else 0.7)
	if us and f.get("pl", false): Settings.xp += 200; hud.points(200, ["FLAGGE EROBERT"]); Orders.on(self, "point")

# ---------------------------------------------------------------- Überleben
func _wave_start() -> void:
	hud.banner("WELLE %d" % wave, sv.title(wave) if sv.title(wave) else "%d Gegner" % maxi(wave_left, 0), 3.0); Lib.play2d(self, "beep", -3, 0.7)
	for g in player.guns: var e := Weapons.eff(g.id, g.att); g.res = mini(g.res + e.mag, e.res)
	if wave > 1: Settings.xp += 150; hud.points(150, ["WELLE ÜBERSTANDEN"]); Orders.on(self, "wave")
func _survival(dt: float) -> void:
	sv.tick(dt)
	if master and wave_left > 0: sv.spawn_next(dt)
## Zwei Soldaten sind von Anfang an dabei, weitere gibt es zu kaufen.
func _first_squad() -> void:
	var n := 0
	for b in bots:
		if b.team == 0 and not b.human and n < 2: n += 1; b.mark(Survival.TRUPP, 170); _spawn(b, true)
func net_unit(id: int, kind: String, nid: int, pos: Vector3, yaw: float) -> void: if sv: sv.unit(id, kind, nid, pos, yaw)
func net_ushot(id: int, mz: Vector3, e: Vector3, flesh: bool) -> void: if sv: sv.unit_fx(id, mz, e, flesh)
var to_spawn := 0

# ---------------------------------------------------------------- Abschussserien
func use_streak(p: Player, i: int) -> void:
	if have[i] <= 0 or over or (i == 2 and p.jug > 0.0): return
	match i:
		0:
			uav[p.team] = 30.0
			if net: net.tell("uav", [p.team, 30.0])
			hud.banner("DROHNE AKTIV", "Gegner auf der Karte sichtbar", 2.0)
		1:
			var r := ray(p.cam.global_position, p.cam.global_position - p.cam.global_basis.z * 200, 1)
			if r.is_empty(): hud.banner("KEIN ZIEL", "", 1.0); return
			_airstrike(r.position, p); hud.banner("LUFTSCHLAG UNTERWEGS", "In Deckung bleiben", 2.4)
		3: if not sv.place("turret", p): return
		4: sv.place("heli", p)
		2: p.jug = 30.0; p.max_hp = 350; p.hp = 350; hud.banner("JUGGERNAUT", "Panzerung und Munition für 30 Sekunden", 2.4)
	have[i] -= 1; Lib.play2d(self, "streak", -5, 1.2)

func _airstrike(p: Vector3, from: Soldier) -> void:
	var d := (p - from.global_position); d.y = 0; d = d.normalized().cross(Vector3.UP)
	_jet_fx(p, d)
	if net: net.tell("jet", [p, d])
	for k in 9:
		get_tree().create_timer(2.7 + k * 0.13).timeout.connect(func():
			var q := p + d * (k - 4) * 3.6 + Vector3(randf_range(-2, 2), 0, randf_range(-2, 2)); var r := ray(q + Vector3.UP * 40, q + Vector3.DOWN * 2, 1)
			explode(r.position if r else q, 8.0, 230, from, "Luftschlag", 1.5))

func _jet_fx(p: Vector3, d: Vector3) -> void:
	Lib.play2d(self, "jet", 0)
	var j := _jet(); add_child(j); j.global_position = p - d * 420 + Vector3.UP * 60; j.look_at(p + d * 420 + Vector3.UP * 60)
	var tw := j.create_tween(); tw.tween_property(j, "global_position", p + d * 520 + Vector3.UP * 66, 5.2); tw.tween_callback(j.queue_free)

func _jet() -> Node3D:
	var n := Node3D.new(); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in [[Vector3(0, 0, 0), Vector3(1.5, 1.3, 13)], [Vector3(0, 0, -8), Vector3(0.8, 0.8, 4)], [Vector3(0, 0.6, -4), Vector3(0.9, 0.8, 3)], [Vector3(-1.2, 0, 1), Vector3(1, 1, 8)], [Vector3(1.2, 0, 1), Vector3(1, 1, 8)]]: world.box_mesh(st, Transform3D(Basis(), b[0]), b[1], 0.35)
	for s in [-1.0, 1.0]:
		world.box_mesh(st, Transform3D(Basis(Vector3.UP, -s * 0.45), Vector3(s * 3.6, 0, 2.2)), Vector3(6.5, 0.14, 2.8), 0.05); world.box_mesh(st, Transform3D(Basis(Vector3.UP, -s * 0.5), Vector3(s * 2.2, 0, 6.6)), Vector3(3, 0.12, 1.6), 0.04); world.box_mesh(st, Transform3D(Basis(Vector3.BACK, -s * 0.35), Vector3(s * 1.4, 1.4, 6)), Vector3(0.12, 2.6, 1.9), 0.04)
		var g := MeshInstance3D.new(); var sp := SphereMesh.new(); sp.radius = 0.5; sp.height = 2.4; g.mesh = sp; g.rotation.x = PI / 2; g.position = Vector3(s * 1.2, 0, 6.0); g.material_override = world.glow(Color(1, 0.5, 0.2), 14.0); n.add_child(g)
	var m := MeshInstance3D.new(); m.mesh = st.commit(); var mt := StandardMaterial3D.new(); mt.albedo_color = Color(0.16, 0.18, 0.2); mt.roughness = 0.5; m.material_override = mt; n.add_child(m); n.scale = Vector3.ONE * 1.3
	return n

# ---------------------------------------------------------------- Fallengelassene Waffen
func drop_gun(id: String, camo: int, p: Vector3, att: Array = Weapons.NONE) -> void:
	var rb := RigidBody3D.new(); rb.collision_layer = 8; rb.collision_mask = 1; rb.mass = 3
	var cs := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(0.06, 0.16, 0.7 if not Weapons.LIST[id].has("pistol") else 0.24); cs.shape = b; rb.add_child(cs)
	var g := Lib.gun_model(Weapons.LIST[id].file, camo); Lib.attach(g, Weapons.eff(id, att), camo, false); g.scale = Vector3.ONE * 1.1; rb.add_child(g)
	add_child(rb); rb.global_position = p; rb.rotation = Vector3(randf(), randf() * 6, randf()); rb.linear_velocity = Vector3(randf_range(-1, 1), 1.6, randf_range(-1, 1)); rb.angular_velocity = Vector3(randf_range(-4, 4), randf_range(-4, 4), randf_range(-4, 4))
	pickups.append({n = rb, id = id, camo = camo, att = att, ammo = true})
	if pickups.size() > 14:
		var o: Dictionary = pickups.pop_front()
		if is_instance_valid(o.n): o.n.queue_free()
	get_tree().create_timer(25).timeout.connect(_free.bind(rb.get_instance_id()))
func _free(id: int) -> void:
	if is_instance_id_valid(id): (instance_from_id(id) as Node).queue_free()
## Munition gefallener Soldaten beim Darüberlaufen einsammeln.
func _scavenge() -> void:
	if not player.alive: return
	for q in pickups:
		if not q.ammo or not is_instance_valid(q.n) or q.n.global_position.distance_to(player.global_position + Vector3.UP * 0.3) > 1.5: continue
		var g := player.gun(); var w := player.wd(); var n: int = mini(ceili(w.mag * 0.7), w.res - g.res)
		if n <= 0: continue
		q.ammo = false; g.res += n; hud.note("+%d MUNITION" % n); Lib.play2d(self, "mag_out", -9, 1.15)
func near_pickup() -> Dictionary:
	if mode == Modes.GG: return {}
	for q in pickups:
		if is_instance_valid(q.n) and q.n.global_position.distance_to(player.global_position + Vector3.UP * 0.4) < 1.7: return q
	return {}
func pickup(p: Player) -> void:
	var q := near_pickup()
	if q.is_empty(): return
	pickups.erase(q); var g := p.gun(); var pos: Vector3 = q.n.global_position; q.n.queue_free()
	for h in p.guns:
		if h.id == q.id: var e := Weapons.eff(h.id, h.att); h.res = mini(h.res + e.mag * 2, e.res); Lib.play2d(self, "mag_in", -4); return
	drop_gun(g.id, g.camo, pos + Vector3.UP * 0.5, g.att); pickups[-1].ammo = false; var nw := Weapons.eff(q.id, q.att); p.guns[p.cur] = {id = q.id, mag = nw.mag, res = nw.mag * 2, camo = q.camo, att = q.att}; p.reloading = 0; p.vm.setup(q.id, q.camo, q.att); Lib.play2d(self, "bolt", -4)
