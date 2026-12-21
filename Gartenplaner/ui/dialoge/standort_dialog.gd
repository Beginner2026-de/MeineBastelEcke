class_name StandortDialog
extends ColorRect
## Garten-Einstellungen → Standort: Klimaregion wählen und Pflanzen ein-/ausblenden.
## Aufbau und Texte in szenen/standort_dialog.tscn; Daten und Regeln in GartenStandort.

const MODUS_TEXTE: String = "Automatisch,Immer zeigen,Nie zeigen"

var datenbank: PflanzenDatenbank = null

## Zustand beim Öffnen, für Abbrechen
var _vorher: Dictionary = {}

@onready var _fenster: PanelContainer = $Mitte/Fenster
@onready var _region: OptionButton = $Mitte/Fenster/Spalte/Region
@onready var _region_info: Label = $Mitte/Fenster/Spalte/RegionInfo
@onready var _nur_passende: CheckBox = $Mitte/Fenster/Spalte/NurPassende
@onready var _suche: LineEdit = $Mitte/Fenster/Spalte/Werkzeuge/Suche
@onready var _nur_unpassende: CheckBox = $Mitte/Fenster/Spalte/Werkzeuge/NurUnpassende
@onready var _liste: Tree = $Mitte/Fenster/Spalte/Liste
@onready var _zaehler: Label = $Mitte/Fenster/Spalte/Zaehler
@onready var _zuruecksetzen: Button = $Mitte/Fenster/Spalte/Knoepfe/Zuruecksetzen
@onready var _abbrechen: Button = $Mitte/Fenster/Spalte/Knoepfe/Abbrechen
@onready var _fertig: Button = $Mitte/Fenster/Spalte/Knoepfe/Fertig


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	GartenStandort.lade()
	_vorher = {"region": GartenStandort.region_id, "nur": GartenStandort.nur_passende, "modi": GartenStandort.modi.duplicate()}
	_fenster.custom_minimum_size = GartenTheme.fenster_groesse(_fenster.custom_minimum_size, self)
	# Niedrige Bildschirme (Handy quer): Einleitung weglassen, Liste darf kleiner werden
	if get_viewport_rect().size.y < 700.0:
		($Mitte/Fenster/Spalte/Hinweis as Label).visible = false
		_liste.custom_minimum_size.y = 90.0
		($Mitte/Fenster/Spalte as VBoxContainer).add_theme_constant_override("separation", 6)
	faerbe()
	_fuelle_regionen()
	_nur_passende.set_pressed_no_signal(GartenStandort.nur_passende)
	_liste.set_column_title(0, "Pflanze")
	_liste.set_column_title(1, "Hier")
	_liste.set_column_title(2, "Anzeigen")
	_liste.set_column_expand(0, true)
	_liste.set_column_expand(1, true)
	_liste.set_column_expand_ratio(1, 2)
	_liste.set_column_expand(2, false)
	_liste.set_column_custom_minimum_width(2, int(GartenTheme.schrift(14) * 10.5))

	_region.item_selected.connect(_on_region)
	_nur_passende.toggled.connect(_on_nur_passende)
	_suche.text_changed.connect(_fuelle_liste.unbind(1))
	_nur_unpassende.toggled.connect(_fuelle_liste.unbind(1))
	_liste.item_edited.connect(_on_modus_geaendert)
	_zuruecksetzen.pressed.connect(_on_zuruecksetzen)
	_abbrechen.pressed.connect(_on_abbrechen)
	_fertig.pressed.connect(_on_fertig)
	_zeige_region()
	_fuelle_liste()


func faerbe() -> void:
	_fenster.add_theme_stylebox_override("panel", GartenTheme.schatten_box(GartenTheme.panel_farbe(), GartenTheme.rand_farbe(), 14, 24, 22, 20))
	GartenTheme.style_label($Mitte/Fenster/Spalte/Titel as Label, 20)
	GartenTheme.style_label($Mitte/Fenster/Spalte/Hinweis as Label, 13, true)
	for titel: String in ["RegionTitel", "PflanzenTitel"]:
		GartenTheme.style_label(get_node("Mitte/Fenster/Spalte/" + titel) as Label, 13, false, GartenTheme.akzent())
	GartenTheme.style_label(_region_info, 13)
	GartenTheme.style_label(_zaehler, 12, true)
	GartenTheme.style_button(_region, "neutral", 7, 10, 6, 14)
	GartenTheme.style_input(_suche, 10, 7, 14)
	for cb: CheckBox in [_nur_passende, _nur_unpassende]:
		cb.add_theme_font_size_override("font_size", GartenTheme.schrift(13))
		for farbe_name: String in ["font_color", "font_pressed_color", "font_hover_color", "font_hover_pressed_color"]:
			cb.add_theme_color_override(farbe_name, GartenTheme.text_primaer())
	_liste.add_theme_font_size_override("font_size", GartenTheme.schrift(14))
	_liste.add_theme_font_size_override("title_button_font_size", GartenTheme.schrift(12))
	_liste.add_theme_color_override("font_color", GartenTheme.text_primaer())
	_liste.add_theme_color_override("title_button_color", GartenTheme.text_sekundaer())
	_liste.add_theme_constant_override("v_separation", GartenTheme.tipp_polster(14, 6))
	_liste.add_theme_stylebox_override("panel", GartenTheme.box(GartenTheme.karte_farbe(), GartenTheme.rand_farbe(), 8, 1, 6, 6))
	GartenTheme.style_button(_zuruecksetzen, "ghost", 6, 12, 7, 13)
	GartenTheme.style_button(_abbrechen, "neutral", 6, 12, 7, 14)
	GartenTheme.style_button(_fertig, "primaer", 6, 12, 7, 14)


func _input(event: InputEvent) -> void:
	var taste: InputEventKey = event as InputEventKey
	if taste == null or not taste.pressed or taste.echo:
		return
	if taste.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_on_abbrechen()
	elif (taste.keycode == KEY_ENTER or taste.keycode == KEY_KP_ENTER) and not _suche.has_focus():
		get_viewport().set_input_as_handled()
		_on_fertig()


# --- Region ---

func _fuelle_regionen() -> void:
	_region.clear()
	var gruppe: String = ""
	for r: Array in GartenStandort.REGIONEN:
		if String(r[1]) != gruppe:
			gruppe = String(r[1])
			_region.add_separator(gruppe)
		_region.add_item(String(r[2]))
		_region.set_item_metadata(_region.item_count - 1, String(r[0]))
		if String(r[0]) == GartenStandort.region_id:
			_region.select(_region.item_count - 1)


func _on_region(index: int) -> void:
	GartenStandort.region_id = String(_region.get_item_metadata(index))
	_zeige_region()
	_fuelle_liste()


func _zeige_region() -> void:
	var r: Array = GartenStandort.region(GartenStandort.region_id)
	_region_info.text = "Winter bis %d °C  ·  Sommer um %d °C" % [int(r[3]), int(r[4])] if not r.is_empty() else ""


func _on_nur_passende(an: bool) -> void:
	GartenStandort.nur_passende = an
	_fuelle_liste()


# --- Pflanzenliste ---

func _fuelle_liste() -> void:
	_liste.clear()
	var wurzel: TreeItem = _liste.create_item()
	var text: String = _suche.text.strip_edges().to_lower()
	for e: PflanzeEintrag in datenbank.sortierte_eintraege():
		var grund: String = GartenStandort.grund(e)
		if _nur_unpassende.button_pressed and grund.is_empty():
			continue
		if not text.is_empty() and not e.pflanzen_name.to_lower().contains(text):
			continue
		var item: TreeItem = _liste.create_item(wurzel)
		item.set_text(0, e.pflanzen_name)
		item.set_custom_color(0, GartenTheme.text_primaer() if GartenStandort.zeigen(e) else GartenTheme.text_sekundaer())
		item.set_text(1, "passt" if grund.is_empty() else grund)
		item.set_tooltip_text(1, item.get_text(1))
		item.set_custom_color(1, GartenTheme.akzent() if grund.is_empty() else GartenTheme.lesbar(GartenTheme.AKZENT_GEFAHR))
		item.set_cell_mode(2, TreeItem.CELL_MODE_RANGE)
		item.set_text(2, MODUS_TEXTE)
		item.set_range(2, GartenStandort.modus(e.id))
		item.set_editable(2, true)
		item.set_metadata(0, e.id)
	_zeige_zaehler()


func _zeige_zaehler() -> void:
	var ausgeblendet: int = 0
	for e: PflanzeEintrag in datenbank.eintraege:
		if not GartenStandort.zeigen(e):
			ausgeblendet += 1
	_zaehler.text = "%d von %d Pflanzen ausgeblendet" % [ausgeblendet, datenbank.eintraege.size()]


func _on_modus_geaendert() -> void:
	var item: TreeItem = _liste.get_edited()
	if item == null:
		return
	var pid: String = String(item.get_metadata(0))
	GartenStandort.setze_modus(pid, int(item.get_range(2)) as GartenStandort.Modus)
	# Nicht die ganze Liste neu bauen (Scrollposition bliebe nicht erhalten), nur Farbe und Zähler
	var e: PflanzeEintrag = datenbank.finde_nach_id(pid)
	item.set_custom_color(0, GartenTheme.text_primaer() if e != null and GartenStandort.zeigen(e) else GartenTheme.text_sekundaer())
	_zeige_zaehler()


func _on_zuruecksetzen() -> void:
	GartenStandort.modi.clear()
	_fuelle_liste()


func _on_abbrechen() -> void:
	GartenStandort.region_id = String(_vorher["region"])
	GartenStandort.nur_passende = bool(_vorher["nur"])
	GartenStandort.modi = (_vorher["modi"] as Dictionary).duplicate()
	queue_free()


func _on_fertig() -> void:
	GartenStandort.speichere()
	queue_free()
