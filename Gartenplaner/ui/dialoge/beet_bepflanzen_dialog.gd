class_name BeetBepflanzenDialog
extends ColorRect
## Dialog "Bepflanzung planen" (Rechtsklick auf ein Beet oder lange drücken auf dem Handy):
## Pflanzen wählen, Abstand nach Wurzelbreite oder feste Anzahl, Anordnung Reihen/Raster/Gemischt,
## horizontal/vertikal. Rechnen macht BeetBepflanzer, übernehmen der Controller (Signal bepflanzen).
## Aufbau, Texte und Größen stehen in szenen/beet_bepflanzen_dialog.tscn; hier nur Logik und Farben.

signal bepflanzen(beet_id: String, pflanzen: Array[Dictionary], ersetzen: bool)

const ZEILE_SZENE: PackedScene = preload("res://Gartenplaner/ui/szenen/beet_bepflanzen_zeile.tscn")
## Wie viele Treffer die Suchliste höchstens zeigt
const MAX_TREFFER: int = 60

var beet: Dictionary = {}
var datenbank: PflanzenDatenbank = null
var hindernisse: Array[Rect2] = []

var _ergebnis: Dictionary = {}

@onready var _fenster: PanelContainer = $Mitte/Fenster
@onready var _titel: Label = $Mitte/Fenster/Spalte/Titel
@onready var _untertitel: Label = $Mitte/Fenster/Spalte/Untertitel
@onready var _einst: VBoxContainer = $Mitte/Fenster/Spalte/Inhalt/Links/Einstellungen
@onready var _suche: LineEdit = $Mitte/Fenster/Spalte/Inhalt/Links/Einstellungen/Suche
@onready var _treffer: ItemList = $Mitte/Fenster/Spalte/Inhalt/Links/Einstellungen/Treffer
@onready var _gewaehlt: VBoxContainer = $Mitte/Fenster/Spalte/Inhalt/Links/Einstellungen/Gewaehlt
@onready var _leer: Label = $Mitte/Fenster/Spalte/Inhalt/Links/Einstellungen/Leer
@onready var _abstand: OptionButton = $Mitte/Fenster/Spalte/Inhalt/Links/Einstellungen/Abstand
@onready var _anordnung: OptionButton = $Mitte/Fenster/Spalte/Inhalt/Links/Einstellungen/Anordnung
@onready var _richtung: OptionButton = $Mitte/Fenster/Spalte/Inhalt/Links/Einstellungen/Richtung
@onready var _ersetzen: CheckBox = $Mitte/Fenster/Spalte/Inhalt/Links/Einstellungen/Ersetzen
@onready var _vorschau: BeetVorschau = $Mitte/Fenster/Spalte/Inhalt/Rechts/Vorschau
@onready var _zusammenfassung: Label = $Mitte/Fenster/Spalte/Inhalt/Rechts/Zusammenfassung
@onready var _abbrechen: Button = $Mitte/Fenster/Spalte/Knoepfe/Abbrechen
@onready var _bepflanzen_knopf: Button = $Mitte/Fenster/Spalte/Knoepfe/Bepflanzen


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	# Auf kleinen Bildschirmen nicht größer als das Fenster
	_fenster.custom_minimum_size = GartenTheme.fenster_groesse(_fenster.custom_minimum_size, self)
	faerbe()
	var gr: Vector2 = beet.get("groesse", Vector2.ZERO) as Vector2
	_untertitel.text = "%s · %d × %d cm" % [String(beet.get("name", "Beet")), int(roundf(gr.x)), int(roundf(gr.y))]
	_vorschau.beet = beet
	_vorschau.datenbank = datenbank
	_vorschau.hindernisse = hindernisse

	_suche.text_changed.connect(_fuelle_treffer.unbind(1))
	_suche.text_submitted.connect(_on_suche_enter.unbind(1))
	_treffer.item_activated.connect(_on_treffer)
	_treffer.item_clicked.connect(_on_treffer_geklickt)
	_abstand.item_selected.connect(_aktualisiere.unbind(1))
	_anordnung.item_selected.connect(_aktualisiere.unbind(1))
	_richtung.item_selected.connect(_aktualisiere.unbind(1))
	_ersetzen.toggled.connect(_aktualisiere.unbind(1))
	_abbrechen.pressed.connect(queue_free)
	_bepflanzen_knopf.pressed.connect(_on_bepflanzen)

	# Längliche Beete: Reihen entlang der langen Seite vorschlagen
	_richtung.selected = 1 if gr.y > gr.x else 0
	_uebernimm_vorhandene()
	_fuelle_treffer()
	_aktualisiere()
	_suche.grab_focus()


## Farben aus dem aktuellen Theme; Texte und Aufbau kommen aus der Szene.
func faerbe() -> void:
	_fenster.add_theme_stylebox_override("panel", GartenTheme.schatten_box(GartenTheme.panel_farbe(), GartenTheme.rand_farbe(), 14, 24, 22, 20))
	GartenTheme.style_label(_titel, 20)
	GartenTheme.style_label(_untertitel, 13, true)
	for name_titel: String in ["PflanzenTitel", "AbstandTitel", "AnordnungTitel"]:
		var lbl: Label = _einst.get_node(name_titel) as Label
		GartenTheme.style_label(lbl, 13, false, GartenTheme.akzent())
	GartenTheme.style_label($Mitte/Fenster/Spalte/Inhalt/Rechts/VorschauTitel as Label, 13, false, GartenTheme.akzent())
	GartenTheme.style_label(_leer, 12, true)
	GartenTheme.style_label(_zusammenfassung, 13, true)
	GartenTheme.style_input(_suche, 10, 7, 14)
	_treffer.add_theme_font_size_override("font_size", GartenTheme.schrift(14))
	_treffer.add_theme_color_override("font_color", GartenTheme.text_primaer())
	_treffer.add_theme_stylebox_override("panel", GartenTheme.box(GartenTheme.karte_farbe(), GartenTheme.rand_farbe(), 8, 1, 6, 6))
	_treffer.add_theme_constant_override("v_separation", GartenTheme.tipp_polster(14, 6))
	for ob: OptionButton in [_abstand, _anordnung, _richtung]:
		GartenTheme.style_button(ob, "neutral", 7, 10, 6, 13)
	_ersetzen.add_theme_font_size_override("font_size", GartenTheme.schrift(13))
	_ersetzen.add_theme_color_override("font_color", GartenTheme.text_primaer())
	_ersetzen.add_theme_color_override("font_pressed_color", GartenTheme.text_primaer())
	_ersetzen.add_theme_color_override("font_hover_color", GartenTheme.text_primaer())
	GartenTheme.style_button(_abbrechen, "neutral", 6, 12, 7, 14)
	GartenTheme.style_button(_bepflanzen_knopf, "primaer", 6, 12, 7, 14)


## Esc = Abbrechen, Enter = Bepflanzen (außer im Suchfeld: dort fügt Enter den ersten Treffer hinzu).
func _input(event: InputEvent) -> void:
	var taste: InputEventKey = event as InputEventKey
	if taste == null or not taste.pressed or taste.echo:
		return
	if taste.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		queue_free()
	elif (taste.keycode == KEY_ENTER or taste.keycode == KEY_KP_ENTER) and not _suche.has_focus():
		get_viewport().set_input_as_handled()
		_on_bepflanzen()


# --- Pflanzen wählen ---

func _uebernimm_vorhandene() -> void:
	var zaehler: Dictionary = {}
	var reihenfolge: Array[String] = []
	for item: Variant in beet.get("pflanzen", []):
		var pid: String = String((item as Dictionary).get("pflanze_id", ""))
		if not zaehler.has(pid):
			reihenfolge.append(pid)
			zaehler[pid] = 0
		zaehler[pid] = int(zaehler[pid]) + 1
	for pid: String in reihenfolge:
		var e: PflanzeEintrag = datenbank.finde_nach_id(pid)
		if e != null:
			_fuege_hinzu(e, int(zaehler[pid]), false)


func _fuelle_treffer() -> void:
	_treffer.clear()
	var text: String = _suche.text.strip_edges().to_lower()
	for e: PflanzeEintrag in datenbank.sortierte_eintraege():
		if _ist_gewaehlt(e.id) or not GartenStandort.zeigen(e):
			continue
		if not text.is_empty() and not e.pflanzen_name.to_lower().contains(text):
			continue
		var idx: int = _treffer.add_item("%s  ·  %s" % [e.pflanzen_name, PflanzeEintrag.laenge_text(e.pflanzabstand_cm())])
		_treffer.set_item_metadata(idx, e.id)
		_treffer.set_item_icon_modulate(idx, e.farbe)
		if _treffer.item_count >= MAX_TREFFER:
			break


func _on_suche_enter() -> void:
	if _treffer.item_count > 0:
		_on_treffer(0)


## Ein Tipp genügt (auf dem Handy gibt es keinen Doppelklick).
func _on_treffer_geklickt(index: int, _pos: Vector2, taste: int) -> void:
	if taste == MOUSE_BUTTON_LEFT:
		_on_treffer(index)


func _on_treffer(index: int) -> void:
	var e: PflanzeEintrag = datenbank.finde_nach_id(String(_treffer.get_item_metadata(index)))
	if e == null:
		return
	_fuege_hinzu(e, 6, true)


func _fuege_hinzu(e: PflanzeEintrag, anzahl: int, neu_rechnen: bool) -> void:
	var zeile: BeetBepflanzenZeile = ZEILE_SZENE.instantiate() as BeetBepflanzenZeile
	zeile.setze(e, anzahl)
	_gewaehlt.add_child(zeile)
	zeile.geaendert.connect(_aktualisiere)
	zeile.entfernen_gedrueckt.connect(_entferne.bind(zeile))
	if neu_rechnen:
		_suche.clear()
		_fuelle_treffer()
		_aktualisiere()


func _entferne(zeile: BeetBepflanzenZeile) -> void:
	_gewaehlt.remove_child(zeile)
	zeile.queue_free()
	_fuelle_treffer()
	_aktualisiere()


func _ist_gewaehlt(pflanze_id: String) -> bool:
	for zeile: Node in _gewaehlt.get_children():
		if (zeile as BeetBepflanzenZeile).eintrag.id == pflanze_id:
			return true
	return false


# --- Rechnen und Vorschau ---

func _feste_anzahl() -> bool:
	return _abstand.get_selected_id() == 1


func _aktualisiere() -> void:
	var wahl: Array[Dictionary] = []
	for zeile: Node in _gewaehlt.get_children():
		var z: BeetBepflanzenZeile = zeile as BeetBepflanzenZeile
		z.zeige_anzahl(_feste_anzahl())
		wahl.append({"eintrag": z.eintrag, "anzahl": z.anzahl()})
	_leer.visible = wahl.is_empty()

	var bleibende: Array[Dictionary] = []
	var vorhandene: Array[Dictionary] = []
	if not _ersetzen.button_pressed:
		for item: Variant in beet.get("pflanzen", []):
			var p: Dictionary = item as Dictionary
			var e: PflanzeEintrag = datenbank.finde_nach_id(String(p.get("pflanze_id", "")))
			bleibende.append({"pflanze_id": String(p.get("pflanze_id", "")), "pos": p.get("pos", Vector2.ZERO)})
			if e != null:
				vorhandene.append({"eintrag": e, "pos": p.get("pos", Vector2.ZERO)})

	var anordnung: BeetBepflanzer.Anordnung = _anordnung.get_selected_id() as BeetBepflanzer.Anordnung
	var abstand: BeetBepflanzer.Abstand = BeetBepflanzer.Abstand.ANZAHL if _feste_anzahl() else BeetBepflanzer.Abstand.WURZEL
	_ergebnis = BeetBepflanzer.plane(beet, wahl, anordnung, abstand, _richtung.get_selected_id() == 1, hindernisse, vorhandene)
	var neue: Array[Dictionary] = _ergebnis["pflanzen"]
	_vorschau.bleibende = bleibende
	_vorschau.neue = neue
	_vorschau.queue_redraw()

	if wahl.is_empty():
		_zusammenfassung.text = "Wähle links mindestens eine Pflanze."
	elif neue.is_empty():
		_zusammenfassung.text = "Keine Pflanze passt mit dem nötigen Abstand ins Beet."
	else:
		_zusammenfassung.text = "%d Pflanzen: %s" % [neue.size(), BeetBepflanzer.zusammenfassung(_ergebnis, datenbank)]
	_bepflanzen_knopf.disabled = neue.is_empty()


func _on_bepflanzen() -> void:
	var neue: Array[Dictionary] = _ergebnis.get("pflanzen", [] as Array[Dictionary])
	if neue.is_empty():
		return
	bepflanzen.emit(String(beet.get("id", "")), neue, _ersetzen.button_pressed)
	queue_free()
