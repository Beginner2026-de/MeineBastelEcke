extends Control
## Einstellungen. Aufbau, Texte und die Auflösungsliste stehen in settings_scren.tscn – hier nur die Logik.
##
## Grafik:
##   - "Anzeige" (Fenster / Maximiert / Vollbild) zeigt immer den echten Zustand des Fensters, auch wenn
##     es über die Fensterknöpfe oder das Betriebssystem maximiert oder verkleinert wurde.
##   - "Auflösung": Einträge im Format "Breite x Höhe" (16:9) aus der Szene; was nicht auf den
##     Bildschirm passt, wird ausgegraut. Passt die Fenstergröße zu keinem Eintrag, ist keiner gewählt.
##   - Fenstergröße und Modus merkt sich FensterAnpassung für den nächsten Start.

## true: über einer App geöffnet (z. B. Gartenplaner) statt als eigener Bildschirm aus dem Hauptmenü.
## Dann deckt ein Hintergrund die App ab und "Zurück" schließt nur die Einstellungen.
var als_fenster: bool = false

## IDs der Einträge von "Anzeigemodus" in der Szene
enum Modus { FENSTER, MAXIMIERT, VOLLBILD }

const GRAFIK: String = "VBoxContainer/MarginContainer/TabContainer/Grafik/MarginContainer/linkebox/"

@onready var _modus: OptionButton = get_node(GRAFIK + "modus-box/Anzeigemodus")
@onready var _aufloesung: OptionButton = get_node(GRAFIK + "auflösung-box/Auflösung-aussuchen")
@onready var _aktuell: Label = get_node(GRAFIK + "AktuelleGroesse")

## Zuletzt angezeigter Zustand; Fenstermanager (z. B. Tiling unter Linux) ändern Größe oder Modus
## manchmal ohne Signal, darum wird zusätzlich regelmäßig verglichen.
var _gezeigt: Array = []
var _seit_pruefung: float = 0.0


func _ready() -> void:
	if als_fenster:
		($Hintergrund as ColorRect).visible = true
		_faerbe_hintergrund()
		ThemeManager.theme_changed.connect(_faerbe_hintergrund.unbind(1))
	# Auf Handy/Tablet bestimmt das System die Fenstergröße
	if TouchAnpassung.aktiv or OS.has_feature("mobile"):
		_modus.disabled = true
		_aufloesung.disabled = true
		_aktuell.text = tr("Auf diesem Gerät bestimmt das System die Fenstergröße.")
		return
	_graue_zu_grosse_aus()
	get_window().size_changed.connect(_zeige_fenster)
	_zeige_fenster()


func _faerbe_hintergrund() -> void:
	($Hintergrund as ColorRect).color = ThemeManager.color_bg_dark


func _process(delta: float) -> void:
	_seit_pruefung += delta
	if _seit_pruefung < 0.5 or _gezeigt.is_empty():
		return
	_seit_pruefung = 0.0
	if _gezeigt != [DisplayServer.window_get_mode(), DisplayServer.window_get_size()]:
		_zeige_fenster()


## "1920 x 1080" -> (1920, 1080); unlesbar -> (0, 0)
func _groesse_von(index: int) -> Vector2i:
	var teile: PackedStringArray = _aufloesung.get_item_text(index).to_lower().replace("×", "x").split("x")
	if teile.size() != 2:
		return Vector2i.ZERO
	return Vector2i(teile[0].strip_edges().to_int(), teile[1].strip_edges().to_int())


func _bildschirm() -> Rect2i:
	return DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())


func _graue_zu_grosse_aus() -> void:
	var platz: Vector2i = _bildschirm().size
	for i: int in range(_aufloesung.item_count):
		var groesse: Vector2i = _groesse_von(i)
		var passt: bool = groesse.x > 0 and groesse.x <= platz.x and groesse.y <= platz.y
		_aufloesung.set_item_disabled(i, not passt)
		_aufloesung.set_item_tooltip(i, "" if passt else tr("Größer als der Bildschirm"))


## Auswahl an das echte Fenster anpassen (beim Öffnen und bei jeder Größenänderung).
func _zeige_fenster() -> void:
	var modus: DisplayServer.WindowMode = DisplayServer.window_get_mode()
	var id: Modus = Modus.FENSTER
	if modus == DisplayServer.WINDOW_MODE_FULLSCREEN or modus == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		id = Modus.VOLLBILD
	elif modus == DisplayServer.WINDOW_MODE_MAXIMIZED:
		id = Modus.MAXIMIERT
	_modus.select(_modus.get_item_index(id))

	var groesse: Vector2i = DisplayServer.window_get_size()
	_gezeigt = [modus, groesse]
	var treffer: int = -1
	for i: int in range(_aufloesung.item_count):
		if _groesse_von(i) == groesse:
			treffer = i
	_aufloesung.select(treffer if id == Modus.FENSTER else -1)
	if _aufloesung.selected < 0:
		_aufloesung.text = tr("Eigene Größe")
	_aktuell.text = tr("Fenster: {b} × {h}").format({"b": groesse.x, "h": groesse.y})


func _on_auflösungaussuchen_item_selected(index: int) -> void:
	var groesse: Vector2i = _groesse_von(index)
	if groesse.x <= 0:
		return
	if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	var bildschirm: Rect2i = _bildschirm()
	groesse = groesse.min(bildschirm.size)
	DisplayServer.window_set_size(groesse)
	DisplayServer.window_set_position(bildschirm.position + (bildschirm.size - groesse) / 2)
	_zeige_fenster.call_deferred()


func _on_anzeigemodus_item_selected(index: int) -> void:
	match _modus.get_item_id(index):
		Modus.VOLLBILD:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		Modus.MAXIMIERT:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)
		_:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	_zeige_fenster.call_deferred()


func _on_scenexit_button_pressed() -> void:
	if als_fenster:
		queue_free()
		return
	get_tree().change_scene_to_file("res://Hauptmenü/hauptmenü.tscn")
