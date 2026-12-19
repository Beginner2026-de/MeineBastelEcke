class_name GartenKopfleiste
extends PanelContainer
## Obere Leiste: Zurück, Gartenname, Ansicht (Zoom, Fang, Raster, Maße) und Datei-Aktionen.
## Zeigt nur an und meldet Klicks per Signal – entschieden wird im Controller.

signal zurueck_gedrueckt()
signal zoom_gedrueckt(faktor: float)
signal einpassen_gedrueckt()
signal fang_geaendert(cm: float)
signal raster_umgeschaltet(an: bool)
signal masse_umgeschaltet(an: bool)
signal datenbank_gedrueckt()
signal uebersicht_gedrueckt()
signal neu_gedrueckt()
signal laden_gedrueckt()
signal speichern_gedrueckt()

const FANG_STUFEN_CM: Array[int] = [0, 1, 5, 10, 25, 50]
const FANG_STANDARD_CM: int = 10
## Feature-Tag der eigenständigen Gartenplaner-App (Export-Vorlage → Features → Benutzerdefiniert).
const FEATURE_EIGENE_APP: String = "gartenplaner"

var _titel_lbl: Label
var _groesse_lbl: Label
var _zoom_lbl: Label


func _ready() -> void:
	custom_minimum_size = Vector2(0.0, 58.0)
	add_theme_stylebox_override("panel", GartenTheme.box(GartenTheme.panel_farbe(), GartenTheme.rand_farbe(), 0, 1, 14, 8))

	var zeile: HBoxContainer = HBoxContainer.new()
	zeile.add_theme_constant_override("separation", 10)
	add_child(zeile)

	# Links: Zurück (bzw. Beenden in der eigenen App) + Name des Gartens
	var zurueck_text: String = "✕ Beenden" if ist_eigene_app() else "← Menü"
	zeile.add_child(_knopf(zurueck_text, "ghost", zurueck_gedrueckt.emit))
	if TouchAnpassung.aktiv:
		_baue_kompakt(zeile)
		return
	zeile.add_child(VSeparator.new())
	zeile.add_child(GartenTheme.mache_label("Gartenplaner", 17))
	_titel_lbl = GartenTheme.mache_label("", 13, true)
	zeile.add_child(_titel_lbl)
	_groesse_lbl = GartenTheme.mache_label("", 12, false, GartenTheme.akzent())
	zeile.add_child(_als_pille(_groesse_lbl))
	zeile.add_child(_platzhalter())

	# Mitte: Ansicht
	zeile.add_child(_knopf("−", "neutral", zoom_gedrueckt.emit.bind(1.0 / 1.25)))
	_zoom_lbl = GartenTheme.mache_label("100%", 12)
	_zoom_lbl.custom_minimum_size = Vector2(48.0, 0.0)
	_zoom_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	zeile.add_child(_zoom_lbl)
	zeile.add_child(_knopf("+", "neutral", zoom_gedrueckt.emit.bind(1.25)))
	zeile.add_child(_knopf("Einpassen", "neutral", einpassen_gedrueckt.emit))
	zeile.add_child(_mache_fang_auswahl())
	zeile.add_child(_umschalter("Raster", raster_umgeschaltet))
	zeile.add_child(_umschalter("Maße", masse_umgeschaltet))
	zeile.add_child(_platzhalter())

	# Rechts: Datenbank & Datei
	zeile.add_child(_knopf("Anbau-Übersicht", "werkzeug_aktiv", uebersicht_gedrueckt.emit))
	zeile.add_child(_knopf("Pflanzen-Datenbank", "werkzeug_aktiv", datenbank_gedrueckt.emit))
	zeile.add_child(_knopf("Neu", "neutral", neu_gedrueckt.emit))
	zeile.add_child(_knopf("Laden", "neutral", laden_gedrueckt.emit))
	zeile.add_child(_knopf("Speichern", "primaer", speichern_gedrueckt.emit))


## true, wenn der Gartenplaner als eigene App läuft (ohne Hauptmenü der BastelEcke).
static func ist_eigene_app() -> bool:
	return OS.has_feature(FEATURE_EIGENE_APP)


## Handy/Tablet: wenig Platz. Zoomen geht mit zwei Fingern, Raster/Maße/Fang und Neu/Laden stecken in Menüs.
func _baue_kompakt(zeile: HBoxContainer) -> void:
	_titel_lbl = GartenTheme.mache_label("", 15)
	_titel_lbl.clip_text = true
	_titel_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_titel_lbl.custom_minimum_size = Vector2(80.0, 0.0)
	_titel_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	zeile.add_child(_titel_lbl)

	zeile.add_child(_knopf("Einpassen", "neutral", einpassen_gedrueckt.emit))
	var ansicht: MenuButton = _menue_knopf("Ansicht")
	var popup: PopupMenu = ansicht.get_popup()
	popup.add_check_item("Raster", 0)
	popup.set_item_checked(0, true)
	popup.add_check_item("Maße", 1)
	popup.set_item_checked(1, true)
	popup.add_separator("Fang")
	for cm: int in FANG_STUFEN_CM:
		popup.add_radio_check_item("Fang aus" if cm == 0 else "Fang %d cm" % cm, 100 + cm)
		popup.set_item_checked(popup.item_count - 1, cm == FANG_STANDARD_CM)
	popup.id_pressed.connect(_on_ansicht_menue.bind(popup))
	zeile.add_child(ansicht)

	zeile.add_child(_knopf("Anbau", "werkzeug_aktiv", uebersicht_gedrueckt.emit))
	zeile.add_child(_knopf("Datenbank", "werkzeug_aktiv", datenbank_gedrueckt.emit))
	var datei: MenuButton = _menue_knopf("Datei")
	datei.get_popup().add_item("Neuer Garten", 0)
	datei.get_popup().add_item("Garten laden", 1)
	datei.get_popup().id_pressed.connect(func(id: int) -> void: (neu_gedrueckt if id == 0 else laden_gedrueckt).emit())
	zeile.add_child(datei)
	zeile.add_child(_knopf("Speichern", "primaer", speichern_gedrueckt.emit))


func _menue_knopf(text: String) -> MenuButton:
	var knopf: MenuButton = MenuButton.new()
	knopf.text = text
	knopf.flat = false
	GartenTheme.style_button(knopf, "neutral", 7, 10, 6, 13)
	var popup: PopupMenu = knopf.get_popup()
	popup.add_theme_font_size_override("font_size", 16)
	popup.add_theme_font_size_override("font_separator_size", 13)
	popup.add_theme_constant_override("v_separation", 18)
	return knopf


func _on_ansicht_menue(id: int, popup: PopupMenu) -> void:
	var index: int = popup.get_item_index(id)
	if id < 100:
		var an: bool = not popup.is_item_checked(index)
		popup.set_item_checked(index, an)
		(raster_umgeschaltet if id == 0 else masse_umgeschaltet).emit(an)
		return
	for i: int in range(popup.item_count):
		if popup.get_item_id(i) >= 100:
			popup.set_item_checked(i, i == index)
	fang_geaendert.emit(float(id - 100))


func zeige_plan(plan: GartenPlan) -> void:
	if _groesse_lbl == null:
		_titel_lbl.text = plan.plan_name
		return
	_titel_lbl.text = "·  " + plan.plan_name
	_groesse_lbl.text = "%d × %d cm" % [int(roundf(plan.breite_cm)), int(roundf(plan.laenge_cm))]


func zeige_zoom(zoom_wert: float) -> void:
	if _zoom_lbl != null:
		_zoom_lbl.text = "%d%%" % int(roundf(zoom_wert * 100.0))


# --- Bausteine ---

func _knopf(text: String, typ: String, aktion: Callable) -> Button:
	var btn: Button = GartenTheme.mache_button(text, typ)
	btn.pressed.connect(aktion)
	return btn


## Knopf zum An/Aus-Schalten, der beim Umschalten seine Farbe wechselt.
func _umschalter(text: String, meldung: Signal) -> Button:
	var btn: Button = GartenTheme.mache_button(text, "werkzeug_aktiv")
	btn.toggle_mode = true
	btn.button_pressed = true
	btn.toggled.connect(_on_umgeschaltet.bind(btn, meldung))
	return btn


func _on_umgeschaltet(an: bool, btn: Button, meldung: Signal) -> void:
	GartenTheme.style_button(btn, "werkzeug_aktiv" if an else "neutral", 7, 10, 6, 13)
	meldung.emit(an)


func _mache_fang_auswahl() -> OptionButton:
	var auswahl: OptionButton = OptionButton.new()
	for cm: int in FANG_STUFEN_CM:
		auswahl.add_item("Fang: Aus" if cm == 0 else "Fang: %d cm" % cm, cm)
	auswahl.selected = FANG_STUFEN_CM.find(FANG_STANDARD_CM)
	GartenTheme.style_button(auswahl, "neutral", 7, 10, 6, 13)
	auswahl.item_selected.connect(_on_fang_gewaehlt.bind(auswahl))
	return auswahl


func _on_fang_gewaehlt(index: int, auswahl: OptionButton) -> void:
	fang_geaendert.emit(float(auswahl.get_item_id(index)))


func _als_pille(inhalt: Control) -> PanelContainer:
	var pille: PanelContainer = PanelContainer.new()
	pille.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pille.add_theme_stylebox_override("panel", GartenTheme.box(GartenTheme.karte_farbe(), GartenTheme.rand_farbe(), 99, 1, 10, 4))
	pille.add_child(inhalt)
	return pille


func _platzhalter() -> Control:
	var c: Control = Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return c
