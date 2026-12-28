extends Node
# Mehrspielerraum: passt alles ins Bild? Prüft Gastgeber mit 1 bis 4 Spielern, alle Modi und Varianten, und die Ansicht des Gastes. pic=1 speichert Bilder.
var m: Node
var bad := 0
func w(n: int) -> void:
	for i in n: await get_tree().process_frame
func all(n: Node, a: Array) -> void:
	for c in n.get_children():
		if c is Control and c.is_visible_in_tree() and (c is Button or (c is Label and c.text)): a.append(c)
		all(c, a)
func look(n: String) -> void:
	await w(3); var a := []; all(m.page, a); var S: Vector2 = get_viewport().get_visible_rect().size; var s := []
	for c in a:
		var r: Rect2 = c.get_global_rect(); if r.position.x < 0 or r.position.y < 0 or r.end.x > S.x + 1 or r.end.y > S.y + 1: s.append("außerhalb: %s %s" % [c.text.left(28), r])
	for i in a.size():
		for j in range(i + 1, a.size()):
			if a[i].is_ancestor_of(a[j]) or a[j].is_ancestor_of(a[i]): continue
			var q: Rect2 = a[i].get_global_rect().intersection(a[j].get_global_rect()); if q.size.x > 3 and q.size.y > 3: s.append("überdeckt: %s / %s" % [a[i].text.left(24), a[j].text.left(24)])
	if OS.get_cmdline_user_args().has("mass=1"): print(n, " ", S, " unterste Kante ", a.reduce(func(q, c): return maxf(q, c.get_global_rect().end.y), 0.0), " Elemente ", a.size())
	if s: bad += 1; print("FEHLER ", n, " ", s.slice(0, 4))
func pic(n: String) -> void:
	if not OS.get_cmdline_user_args().has("pic=1"): return
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("res://.ausgabe/raum_%s.jpg" % n, 0.92); print("shot ", n)
func _ready():
	get_window().size = Vector2i(1920, 1080); if not OS.get_cmdline_user_args().has("pic=1"): RenderingServer.render_loop_enabled = false
	get_viewport().disable_3d = true; m = load("res://scripts/main.gd").new(); add_child(m)
	while m.page == null: await w(1)
	var net = m.net; net.hosting = true; net.code = "K7M2QX"; net.status = "Warte auf Mitspieler"; net.players = {1: "Gastgeber"}; m._open("mp"); await look("allein"); await pic("allein")
	net.active = true; net.status = ""
	for k in [2, 3, 4]:
		net.players[k] = "WWWWWWWWWWWWWW" if k == 4 else "Mitspieler %d" % k
		for mo in 8:
			for v in m.Mut.LIST.size() + 1:
				if v and v < m.Mut.LIST.size() and mo and k < 4: continue
				net.cfg.mode = mo; net.cfg.mu = [m.Mut.LIST[v - 1][0]] if v else []; m._open("mp"); await look("%d Spieler, Modus %d, Variante %s" % [k, mo, net.cfg.mu])
		net.cfg.mode = 0; net.cfg.mu = ["geist"]; m._open("mp"); await w(3); await pic("%d" % k)
	var sb := []; all(m.page, sb); sb = sb.filter(func(c): return c is Button and c.text == "GEFECHT STARTEN"); if sb.size() != 1 or sb[0].disabled: bad += 1; print("FEHLER Startknopf fehlt oder ist gesperrt")
	net.hosting = false; m._open("mp"); await look("Gast"); await pic("gast"); net.active = false; net.players = {}; m._open("mp"); await look("Eingang")
	print("RAUM fertig, Fehler: ", bad); get_tree().quit()
