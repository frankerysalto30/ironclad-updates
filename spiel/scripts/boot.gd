extends Control
## Startprogramm: sucht eine neuere Fassung, prüft sie und startet dann das Spiel.
## Darf keine anderen Spielskripte benutzen, damit Updates alles ersetzen können.

const VERSION := 18
const PATCH := "user://patch.pck"
const INFO := "user://patch.json"
const TRY := "user://patch.try"
# Gilt, wenn neben der EXE keine update.txt mit einer eigenen Adresse liegt.
const SOURCE := "https://raw.githubusercontent.com/frankerysalto30/ironclad-updates/main/version.json"

var label: Label
var bar: ProgressBar
var req: HTTPRequest
var note := ""   # Ergebnis der Suche, steht im Hauptmenü unter der Version

func _ready() -> void:
	var bg := ColorRect.new(); bg.color = Color(0.02, 0.025, 0.03); add_child(bg); bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	label = Label.new(); label.add_theme_font_size_override("font_size", 30); label.position = Vector2(110, 900); add_child(label)
	bar = ProgressBar.new(); bar.position = Vector2(110, 950); bar.size = Vector2(700, 8); bar.show_percentage = false; bar.visible = false; add_child(bar)
	var dir := OS.get_executable_path().get_base_dir()
	var base := dir.path_join("IRONCLAD.pck")
	if not ResourceLoader.exists("res://assets/font/BarlowCondensed-Bold.ttf"):
		if not FileAccess.file_exists(base) or not ProjectSettings.load_resource_pack(base, false):
			label.text = "IRONCLAD.pck fehlt. Bitte diese Datei in denselben Ordner wie das Spiel legen."; return
	var info := _json(INFO)
	# Ist ein Update zweimal nicht bis ins Menü gekommen, wird es verworfen.
	var tries := int(FileAccess.get_file_as_string(TRY)) if FileAccess.file_exists(TRY) else 0
	if tries >= 2 and info.get("version", 0) > 0:
		info = {bad = info.version}; _write(INFO, JSON.stringify(info)); DirAccess.remove_absolute(PATCH); DirAccess.remove_absolute(TRY); tries = 0
	var url := FileAccess.get_file_as_string(dir.path_join("update.txt")).strip_edges() if FileAccess.file_exists(dir.path_join("update.txt")) else ""
	if not url.begins_with("https://"): url = SOURCE
	await _check(url, info)
	info = _json(INFO); var cur := VERSION
	if int(info.get("version", 0)) > VERSION and FileAccess.file_exists(PATCH) and FileAccess.get_sha256(PATCH) == info.get("sha256", ""):
		_write(TRY, str(tries + 1))
		if ProjectSettings.load_resource_pack(PATCH, true): cur = int(info.version)
	Engine.set_meta("version", cur); Engine.set_meta("update_note", note)
	await get_tree().process_frame
	get_tree().change_scene_to_file("res://main.tscn")

func _check(url: String, info: Dictionary) -> void:
	label.text = "Suche nach Updates"
	var d: Variant = JSON.parse_string((await _get_file(url, "", 5.0)).get_string_from_utf8())
	if not d is Dictionary: note = "Update-Suche fehlgeschlagen, keine Verbindung zu GitHub"; return
	note = "aktuell"
	var v := int(d.get("version", 0)); var u := str(d.get("url", "")); var h := str(d.get("sha256", ""))
	if v == int(info.get("bad", 0)): note = "Update %d ließ sich nicht starten" % v; return
	if v <= maxi(VERSION, int(info.get("version", 0))) or not u.begins_with("https://"): return
	label.text = "Update %d wird geladen" % v; bar.visible = true
	await _get_file(u, PATCH + ".neu", 600.0)
	if FileAccess.file_exists(PATCH + ".neu") and FileAccess.get_sha256(PATCH + ".neu") == h:
		DirAccess.remove_absolute(PATCH); DirAccess.rename_absolute(PATCH + ".neu", PATCH); DirAccess.remove_absolute(TRY); _write(INFO, JSON.stringify({version = v, sha256 = h}))
	else: note = "Update %d konnte nicht geladen werden" % v

func _get_file(url: String, to: String, limit: float) -> PackedByteArray:
	req = HTTPRequest.new(); req.timeout = limit; req.download_file = to; add_child(req)
	if req.request(url) != OK: req.queue_free(); req = null; return PackedByteArray()
	var r: Array = await req.request_completed; req.queue_free(); req = null
	return r[3] if r[0] == HTTPRequest.RESULT_SUCCESS and r[1] == 200 else PackedByteArray()

func _process(_dt: float) -> void:
	if req and req.get_body_size() > 0: bar.value = 100.0 * req.get_downloaded_bytes() / req.get_body_size()

func _json(p: String) -> Dictionary:
	if not FileAccess.file_exists(p): return {}
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(p)); return d if d is Dictionary else {}
func _write(p: String, s: String) -> void:
	var f := FileAccess.open(p, FileAccess.WRITE)
	if f: f.store_string(s)
