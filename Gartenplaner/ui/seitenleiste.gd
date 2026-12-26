class_name GartenSeitenleiste
extends Container
## Seitenleiste links oder rechts neben der Zeichenfläche, mit Griff an der Innenkante:
## Griff antippen = zum Bildschirmrand einklappen bzw. wieder aufklappen, Griff ziehen = Breite einstellen.
## Die Leiste ist so breit, wie der Nutzer sie zieht, mindestens so breit, wie ihr Inhalt braucht,
## aber nie breiter als max_anteil der Fensterbreite (dann wird Inhalt abgeschnitten statt die Leiste breiter). Aufbau steht in szenen/seitenleiste.tscn, hier nur Logik und Farben.

## Leiste aufgeklappt (true) oder eingeklappt (false) – durch Antippen, Ziehen oder per Code.
signal umgeschaltet(offen: bool)

## Seite, an der die Leiste liegt: "links" oder "rechts" (bestimmt, wo der Griff sitzt).
@export_enum("links", "rechts") var seite: String = "links"
## Breite beim ersten Öffnen (logische Pixel), solange der Nutzer sie nicht selbst zieht.
@export var breite_standard: float = 270.0
## Schmaler darf man die Leiste nie ziehen (braucht der Inhalt mehr, gilt das); deutlich schmaler
## gezogen klappt sie ein.
@export var min_breite: float = 190.0
## Höchstens dieser Anteil der Fensterbreite (1/3).
@export_range(0.1, 0.9, 0.01) var max_anteil: float = 1.0 / 3.0
## Name der Leiste, senkrecht auf dem Griff (auch eingeklappt sichtbar), z. B. "Werkzeuge" oder "Details".
@export var titel: String = "":
	set(wert):
		titel = wert
		if is_node_ready():
			_griff.tooltip_text = _griff_tooltip()
			_griff.queue_redraw()
## Zustand beim allerersten Anzeigen (danach gilt, was der Nutzer eingestellt hat).
@export var start_offen: bool = true
## Griffbreite am PC (logische Pixel); auf Handy/Tablet die Hälfte des Mindest-Tippziels.
@export var griff_breite_pc: float = 20.0

## Eingestellte Breite und Zustand je Seite – bleiben erhalten, wenn die Oberfläche neu gebaut wird.
static var _breiten: Dictionary = {}
static var _zu: Dictionary = {}

@onready var _rahmen: PanelContainer = $Rahmen
@onready var _griff: Control = $Griff
## Hier kommt der Inhalt der Leiste hinein.
@onready var inhalt: VBoxContainer = $Rahmen/Scroll/Inhalt

## Gerade beim Ziehen: Breite, die angezeigt wird (< 0 = nicht am Ziehen).
var _zieh_breite: float = -1.0
var _gedrueckt: bool = false
var _bewegt: bool = false
var _start_x: float = 0.0
var _start_breite: float = 0.0


func _ready() -> void:
	clip_contents = true
	if not _breiten.has(seite):
		_breiten[seite] = breite_standard
	if not _zu.has(seite):
		_zu[seite] = not start_offen
	_griff.gui_input.connect(_griff_eingabe)
	_griff.draw.connect(_zeichne_griff)
	_griff.mouse_exited.connect(_griff.queue_redraw)
	_griff.tooltip_text = _griff_tooltip()
	_rahmen.visible = offen
	get_viewport().size_changed.connect(update_minimum_size)
	faerbe()


## Farben aus dem aktuellen Theme.
func faerbe() -> void:
	var stil: StyleBoxFlat = GartenTheme.box(GartenTheme.panel_farbe(), GartenTheme.rand_farbe(), 0, 1, 12, 12)
	# Nur die Kante zur Zeichenfläche bekommt einen Rand; dort sitzt der Griff
	stil.set_border_width_all(0)
	_rahmen.add_theme_stylebox_override("panel", stil)
	_griff.queue_redraw()


var offen: bool:
	get:
		return not bool(_zu.get(seite, false))
	set(wert):
		if wert == offen:
			return
		_zu[seite] = not wert
		if is_node_ready():
			_rahmen.visible = wert
			update_minimum_size()
			_griff.queue_redraw()
		umgeschaltet.emit(wert)


## Breite, die die Leiste gerade hat (eingeklappt = nur der Griff).
func aktuelle_breite() -> float:
	var griff: float = griff_breite()
	if _zieh_breite >= 0.0:
		return clampf(_zieh_breite, griff, max_breite())
	if not offen:
		return griff
	return clampf(maxf(float(_breiten.get(seite, breite_standard)), noetige_breite()), griff, max_breite())


## Breite, die der Inhalt mindestens braucht (mit Rand und Griff), nie unter min_breite.
func noetige_breite() -> float:
	if _rahmen == null:
		return min_breite
	return maxf(_rahmen.get_combined_minimum_size().x + griff_breite(), min_breite)


func max_breite() -> float:
	return maxf(get_viewport_rect().size.x * max_anteil, griff_breite())


func griff_breite() -> float:
	return roundf(TouchAnpassung.min_tipp() * 0.5) if TouchAnpassung.aktiv else griff_breite_pc


func _get_minimum_size() -> Vector2:
	# Nur die eigene Breite – der Inhalt darf die Leiste nicht breiter drücken
	return Vector2(aktuelle_breite(), 0.0)


func _notification(was: int) -> void:
	if was != NOTIFICATION_SORT_CHILDREN:
		return
	var g: float = griff_breite()
	var rest: float = maxf(size.x - g, 0.0)
	if seite == "links":
		fit_child_in_rect(_rahmen, Rect2(0.0, 0.0, rest, size.y))
		fit_child_in_rect(_griff, Rect2(rest, 0.0, g, size.y))
	else:
		fit_child_in_rect(_griff, Rect2(0.0, 0.0, g, size.y))
		fit_child_in_rect(_rahmen, Rect2(g, 0.0, rest, size.y))


# ---------------------------------------------------------------------
#  Griff: tippen = ein-/ausklappen, ziehen = Breite
# ---------------------------------------------------------------------

func _griff_eingabe(ereignis: InputEvent) -> void:
	var taste: InputEventMouseButton = ereignis as InputEventMouseButton
	if taste != null and taste.button_index == MOUSE_BUTTON_LEFT:
		if taste.pressed:
			_gedrueckt = true
			_bewegt = false
			_start_x = taste.global_position.x
			_start_breite = aktuelle_breite()
		elif _gedrueckt:
			_gedrueckt = false
			_loslassen()
		_griff.accept_event()
		_griff.queue_redraw()
		return
	var bewegung: InputEventMouseMotion = ereignis as InputEventMouseMotion
	if bewegung == null or not _gedrueckt:
		return
	var dx: float = bewegung.global_position.x - _start_x
	if seite == "rechts":
		dx = -dx
	if not _bewegt and absf(dx) < _zieh_schwelle():
		return
	_bewegt = true
	_zieh_breite = _start_breite + dx
	_rahmen.visible = _zieh_breite > griff_breite() + 8.0
	update_minimum_size()
	_griff.accept_event()


func _loslassen() -> void:
	if not _bewegt:
		offen = not offen
		return
	var ende: float = _zieh_breite
	_zieh_breite = -1.0
	if ende < minf(noetige_breite(), max_breite()) * 0.6:
		offen = false
	else:
		_breiten[seite] = clampf(ende, griff_breite(), max_breite())
		offen = true
	_rahmen.visible = offen
	update_minimum_size()


func _griff_tooltip() -> String:
	var aktion: String = "Antippen: ein- oder ausklappen · Ziehen: Breite ändern"
	return aktion if titel.is_empty() else "%s – %s" % [titel, aktion]


func _zieh_schwelle() -> float:
	return 10.0 * TouchAnpassung.px_pro_dp() if TouchAnpassung.aktiv else 4.0


func _zeichne_griff() -> void:
	var r: Rect2 = Rect2(Vector2.ZERO, _griff.size)
	_griff.draw_rect(r, GartenTheme.panel_farbe())
	# Trennlinie zur Zeichenfläche
	var kante_x: float = r.size.x - 0.5 if seite == "links" else 0.5
	_griff.draw_line(Vector2(kante_x, 0.0), Vector2(kante_x, r.size.y), GartenTheme.rand_farbe(), 1.0)
	var farbe: Color = GartenTheme.akzent() if _gedrueckt else GartenTheme.text_sekundaer()
	var mitte_x: float = r.size.x * 0.5
	# Oben ein Pfeil in die Richtung, in die ein Tipp die Leiste bewegt
	var nach_links: bool = (seite == "links") == offen
	var w: float = clampf(r.size.x * 0.22, 4.0, 8.0)
	var spitze: float = -w if nach_links else w
	var oben: Vector2 = Vector2(mitte_x, 14.0 + w)
	var dicke: float = maxf(2.0, r.size.x * 0.08)
	_griff.draw_polyline(PackedVector2Array([oben + Vector2(-spitze * 0.5, -w), oben + Vector2(spitze * 0.5, 0.0),
		oben + Vector2(-spitze * 0.5, w)]), farbe, dicke, true)
	if titel.is_empty():
		return
	# Name senkrecht (von unten nach oben lesbar), mittig im Griff
	var schrift: Font = _griff.get_theme_default_font()
	var groesse: int = GartenTheme.schrift(12)
	var breite: float = schrift.get_string_size(titel, HORIZONTAL_ALIGNMENT_LEFT, -1.0, groesse).x
	var hoehe: float = schrift.get_height(groesse)
	var mitte_y: float = maxf(r.size.y * 0.5, oben.y + w + 12.0 + breite * 0.5)
	_griff.draw_set_transform(Vector2(mitte_x, mitte_y), -PI * 0.5)
	_griff.draw_string(schrift, Vector2(-breite * 0.5, schrift.get_ascent(groesse) - hoehe * 0.5), titel,
		HORIZONTAL_ALIGNMENT_LEFT, -1.0, groesse, farbe)
	_griff.draw_set_transform(Vector2.ZERO)
