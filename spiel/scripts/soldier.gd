class_name Soldier
extends CharacterBody3D
## Gemeinsame Basis für Spieler und Bots.
var game: Game
var team := 0
var nick := ""
var hp := 100.0
var max_hp := 100.0
var alive := false
var kills := 0
var deaths := 0
var score := 0
var streak := 0
var money := 0             # nur im Überlebensmodus
var last_hurt := -99.0
var last_shot := -99.0
var spawn_t := 0.0
var is_player := false

func eye() -> Vector3: return global_position + Vector3.UP * 1.6
func chest() -> Vector3: return global_position + Vector3.UP * 1.2
func hurt(_dmg: float, _from: Soldier, _part: String, _dir: Vector3, _weapon: String, _pos: Vector3) -> bool: return false
# Mehrspieler
var nid := 0
var peer := 0            # 0 = Bot, sonst Verbindungsnummer des Menschen
var human := false
var puppet := false      # wird auf einem anderen PC gerechnet
var life := 0
var face := 0.0
var hit_dir := Vector3.FORWARD
var hit_dmg := 30.0
var hit_pos := Vector3.ZERO
func look() -> Vector3: return Vector3.FORWARD
func wid_now() -> String: return "m4"
func net_flags() -> int: return 1
func spawn(_pos: Vector3, _face: float, _id := "") -> void: pass
static var clock := 0.0   # Spielzeit, steht bei Pause still
func now() -> float: return clock
