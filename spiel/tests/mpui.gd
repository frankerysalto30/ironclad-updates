extends Node
func w(n: int) -> void:
	for i in n: await get_tree().process_frame
func shot(n: String) -> void: await w(3); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("res://.ausgabe/ui_%s.jpg" % n)
func _ready():
	get_viewport().disable_3d = true; var m: Node = load("res://scripts/main.gd").new(); m.name = "Main"; add_child(m)
	while m.page == null: await w(1)
	m.net.broker = "http://127.0.0.1:8098"; m.net.STUN = [["localhost", 3478]]; await shot("main"); m._open("mp"); await shot("mp")
	m.net.join("FALSCH"); await get_tree().create_timer(1.5).timeout; print("falscher Code: ", m.net.status)
	m.net.host(); while m.net.status != "Warte auf Mitspieler": await w(1)
	m.net.players[77] = "Kollege"; m._open("mp"); await shot("room"); get_tree().quit()
