class_name FensterAnpassung
extends Node
## Fenster am PC (Windows, Linux, macOS) – das Gegenstück zu TouchAnpassung:
##   - Kleinere Fenster als 1920 × 1080 werden nicht mehr verkleinert dargestellt, sondern die Oberfläche
##     ordnet sich neu (Schrift bleibt lesbar). Größere Fenster/4K vergrößern alles wie bisher.
##   - Mindestgröße, damit nichts abgeschnitten wird.
##   - Größe, Position, "maximiert" und "Vollbild" werden beim Beenden gemerkt und beim nächsten Start wiederhergestellt.
## Auf Handy/Tablet, im Editor-Spielfenster und ohne Bildschirm (headless) passiert nichts.

const ENTWURF_GROESSE: Vector2 = Vector2(1920.0, 1080.0)
## Kleinste sinnvolle Fenstergröße (Skill ui-design-pc: ab hier passt die Kopfleiste des Gartenplaners)
const MIN_GROESSE: Vector2i = Vector2i(1024, 640)
const DATEI: String = "user://fenster.cfg"

var _letzte_normale_groesse: Vector2i = Vector2i.ZERO
var _letzte_normale_position: Vector2i = Vector2i.ZERO


static func einrichten(baum: SceneTree) -> void:
	if TouchAnpassung.aktiv or OS.has_feature("mobile") or DisplayServer.get_name() == "headless":
		return
	var knoten: FensterAnpassung = FensterAnpassung.new()
	knoten.name = "FensterAnpassung"
	baum.root.add_child.call_deferred(knoten)


func _ready() -> void:
	var root: Window = get_tree().root
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	root.min_size = Vector2i(Vector2(MIN_GROESSE) * DisplayServer.screen_get_scale())
	if not Engine.is_embedded_in_editor():
		_stelle_wieder_her()
	_passe_skalierung_an()
	root.size_changed.connect(_on_groesse_geaendert)


## Wie groß alles gezeichnet wird: nie kleiner als 1:1, auf großen Bildschirmen wie für 1920 × 1080 entworfen.
func _passe_skalierung_an() -> void:
	var fenster: Vector2 = Vector2(DisplayServer.window_get_size())
	if fenster.x < 1.0 or fenster.y < 1.0:
		return
	var faktor: float = clampf(minf(fenster.x / ENTWURF_GROESSE.x, fenster.y / ENTWURF_GROESSE.y), 1.0, 4.0)
	faktor = maxf(faktor, DisplayServer.screen_get_scale())
	var ziel: Vector2i = Vector2i((fenster / faktor).round())
	if get_tree().root.content_scale_size != ziel:
		get_tree().root.content_scale_size = ziel


func _on_groesse_geaendert() -> void:
	_passe_skalierung_an()
	if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_WINDOWED:
		_letzte_normale_groesse = DisplayServer.window_get_size()
		_letzte_normale_position = DisplayServer.window_get_position()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_EXIT_TREE:
		_speichere()


func _speichere() -> void:
	if Engine.is_embedded_in_editor():
		return
	var modus: DisplayServer.WindowMode = DisplayServer.window_get_mode()
	if modus == DisplayServer.WINDOW_MODE_WINDOWED:
		_letzte_normale_groesse = DisplayServer.window_get_size()
		_letzte_normale_position = DisplayServer.window_get_position()
	if _letzte_normale_groesse == Vector2i.ZERO:
		return
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value("fenster", "groesse", _letzte_normale_groesse)
	cfg.set_value("fenster", "position", _letzte_normale_position)
	cfg.set_value("fenster", "maximiert", modus == DisplayServer.WINDOW_MODE_MAXIMIZED)
	cfg.set_value("fenster", "vollbild", modus == DisplayServer.WINDOW_MODE_FULLSCREEN or modus == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
	cfg.save(DATEI)


func _stelle_wieder_her() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(DATEI) != OK:
		return
	var groesse: Vector2i = cfg.get_value("fenster", "groesse", Vector2i.ZERO)
	var position: Vector2i = cfg.get_value("fenster", "position", Vector2i.ZERO)
	if groesse.x >= MIN_GROESSE.x and groesse.y >= MIN_GROESSE.y:
		# Nur auf einen Bildschirm legen, den es noch gibt (z. B. wenn ein zweiter Monitor fehlt)
		var bildschirm: Rect2i = _bildschirm_bei(position)
		if bildschirm.has_area():
			groesse = groesse.min(bildschirm.size)
			DisplayServer.window_set_size(groesse)
			DisplayServer.window_set_position(position.clamp(bildschirm.position, bildschirm.end - groesse))
			_letzte_normale_groesse = groesse
			_letzte_normale_position = DisplayServer.window_get_position()
	if bool(cfg.get_value("fenster", "vollbild", false)):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	elif bool(cfg.get_value("fenster", "maximiert", false)):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)


static func _bildschirm_bei(position: Vector2i) -> Rect2i:
	for i: int in range(DisplayServer.get_screen_count()):
		var r: Rect2i = DisplayServer.screen_get_usable_rect(i)
		if r.grow(-40).has_point(position + Vector2i(40, 40)):
			return r
	return Rect2i()
