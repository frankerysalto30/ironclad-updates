extends Node
func T(n: String, f: Callable) -> void:
	var r := []
	for i in 4: var t := Time.get_ticks_usec(); f.call(); r.append(snappedf((Time.get_ticks_usec() - t) / 1000.0, 0.1))
	print(n, " ms ", r)
func _ready():
	var vm := ViewModel.new(); add_child(vm)
	T("vm.setup m4", func(): vm.setup("m4"))
	T("vm.setup abw", func(): vm.setup("m4"); vm.setup("p9"))
	T("gun_model", func(): Lib.gun_model("Rifle_Battle_East").free())
	T("load ak", func(): Lib.snd("fire_ak_0"))
	T("bot model", func(): (load("res://assets/chars/Military_Male_04.glb") as PackedScene).instantiate().free())
	get_tree().quit()
