extends RefCounted
## Kartenliste für Menü, Mehrspieler und Tests. Der Index geht über das Netz, neue Karten also hinten anfügen.
const LIST := [
	{name = "Hafenterminal", path = "res://scripts/world.gd", times = ["Abendsonne", "Regennacht"]},
	{name = "Altstadt", path = "res://scripts/map_town.gd", times = ["Mittagssonne", "Mondnacht"]},
	{name = "Frostlager", path = "res://scripts/map_frost.gd", times = ["Wintermorgen", "Schneenacht"]},
]
static func make(i: int) -> World: return (load(LIST[clampi(i, 0, LIST.size() - 1)].path) as GDScript).new()
