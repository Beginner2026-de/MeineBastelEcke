class_name GartenKopfleiste
extends PanelContainer
## Obere Leiste: Zurück, Gartenname, Rückgängig, Ansicht (Zoom, Fang, Maße) und Datei-Aktionen.
## Zeigt nur an und meldet Klicks per Signal – entschieden wird im Controller.
##
## Am PC passt sich die Leiste der Fensterbreite an (_passe_an_breite_an):
##   breit:   alles sichtbar
##   mittel:  ohne "Gartenplaner"-Titel, kurze Beschriftungen ("Anbau", "Datenbank")
##   schmal:  Fang und Maße wandern ins Menü "Ansicht"
## Auf Handy/Tablet gibt es eine eigene kompakte Leiste (_baue_kompakt).

signal zurueck_gedrueckt()
signal einstellungen_gedrueckt()
signal zoom_gedrueckt(faktor: float)
signal einpassen_gedrueckt()
signal fang_geaendert(cm: float)
signal masse_umgeschaltet(an: bool)
signal datenbank_gedrueckt()
signal uebersicht_gedrueckt()
signal neu_gedrueckt()
signal laden_gedrueckt()
signal speichern_gedrueckt()
signal speichern_unter_gedrueckt()
## Nur am PC: Garten als Datei irgendwo auf dem Rechner speichern bzw. von dort öffnen
signal datei_speichern_gedrueckt()
signal datei_oeffnen_gedrueckt()
signal rueckgaengig_gedrueckt()
signal wiederholen_gedrueckt()

const FANG_STUFEN_CM: Array[int] = [0, 1, 5, 10, 25, 50]
const FANG_STANDARD_CM: int = 10
## Feature-Tag der eigenständigen Gartenplaner-App (Export-Vorlage → Features → Benutzerdefiniert).
const FEATURE_EIGENE_APP: String = "gartenplaner"
const SYMBOL_RUECKGAENGIG: String = "res://Gartenplaner/assets/ui/rueckgaengig.svg"
const SYMBOL_WIEDERHOLEN: String = "res://Gartenplaner/assets/ui/wiederholen.svg"
const SYMBOL_EINSTELLUNGEN: String = "res://Gartenplaner/assets/ui/einstellungen.svg"
## Menü-IDs: Ansicht (1 Maße, 100 + cm = Fang) und Datei
const ID_MASSE: int = 1
const ID_FANG: int = 100
const ID_NEU: int = 0
const ID_LADEN: int = 1
const ID_SPEICHERN_UNTER: int = 2
const ID_DATEI_SPEICHERN: int = 3
const ID_DATEI_OEFFNEN: int = 4

var _zeile: HBoxContainer
var _titel_lbl: Label
var _groesse_lbl: Label
var _zoom_lbl: Label
var _rueck_knopf: Button
var _vor_knopf: Button

# Zustand der Ansicht – in Knöpfen und Menü gleich angezeigt
var _masse_an: bool = true
var _fang_cm: int = FANG_STANDARD_CM

# Nur PC: Teile, die je nach Breite ein-/ausgeblendet oder umbenannt werden
var _app_titel: Control = null
var _app_trenner: Control = null
var _ansicht_knoepfe: HBoxContainer = null
var _fang_auswahl: OptionButton = null
var _masse_knopf: Button = null
var _ansicht_menue: MenuButton = null
var _anbau_knopf: Button = null
var _db_knopf: Button = null
## Höchstbreite des Gartennamens je Stufe (breit, mittel, schmal) – längere Namen enden mit "…"
const TITEL_MAX_BREITE: Array[float] = [260.0, 170.0, 60.0]


func _ready() -> void:
	custom_minimum_size = Vector2(0.0, 58.0)
	add_theme_stylebox_override("panel", GartenTheme.box(GartenTheme.panel_farbe(), GartenTheme.rand_farbe(), 0, 1, 14, 8))

	_zeile = HBoxContainer.new()
	_zeile.add_theme_constant_override("separation", 10)
	add_child(_zeile)

	# Links: Zurück (bzw. Beenden in der eigenen App) + Name des Gartens
	var zurueck_text: String = "✕ Beenden" if ist_eigene_app() else "← Menü"
	_zeile.add_child(_knopf(zurueck_text, "ghost", zurueck_gedrueckt.emit))
	# Sprache und Theme – als eigene App gibt es kein Hauptmenü, über das man sie erreicht
	_zeile.add_child(_symbol_knopf(SYMBOL_EINSTELLUNGEN, "Einstellungen (Sprache, Theme)", einstellungen_gedrueckt.emit))
	if TouchAnpassung.aktiv:
		_baue_kompakt(_zeile)
	else:
		_baue_breit(_zeile)
		get_viewport().size_changed.connect(_passe_an_breite_an)
		_passe_an_breite_an.call_deferred()


## true, wenn der Gartenplaner als eigene App läuft (ohne Hauptmenü der BastelEcke).
static func ist_eigene_app() -> bool:
	return OS.has_feature(FEATURE_EIGENE_APP)


## PC: Maus und Tastatur, viel Platz. Seltenes (Neu, Laden, Speichern unter) steckt im Menü "Datei".
func _baue_breit(zeile: HBoxContainer) -> void:
	_app_trenner = VSeparator.new()
	zeile.add_child(_app_trenner)
	_app_titel = GartenTheme.mache_label("Gartenplaner", 17)
	zeile.add_child(_app_titel)
	_titel_lbl = GartenTheme.mache_label("", 13, true)
	_titel_lbl.clip_text = true
	_titel_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_titel_lbl.custom_minimum_size = Vector2(60.0, 0.0)
	zeile.add_child(_titel_lbl)
	_groesse_lbl = GartenTheme.mache_label("", 12, false, GartenTheme.akzent())
	zeile.add_child(_als_pille(_groesse_lbl))
	_fuege_verlauf_knoepfe_hinzu(zeile)
	zeile.add_child(_platzhalter())

	# Mitte: Ansicht
	zeile.add_child(_knopf("−", "neutral", zoom_gedrueckt.emit.bind(1.0 / 1.25), "Verkleinern (Strg+−)"))
	_zoom_lbl = GartenTheme.mache_label("100%", 12)
	_zoom_lbl.custom_minimum_size = Vector2(48.0, 0.0)
	_zoom_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	zeile.add_child(_zoom_lbl)
	zeile.add_child(_knopf("+", "neutral", zoom_gedrueckt.emit.bind(1.25), "Vergrößern (Strg++)"))
	zeile.add_child(_knopf("Einpassen", "neutral", einpassen_gedrueckt.emit, "Ganzen Garten bzw. ganzes Beet zeigen (Strg+0)"))

	_ansicht_knoepfe = HBoxContainer.new()
	_ansicht_knoepfe.add_theme_constant_override("separation", 10)
	zeile.add_child(_ansicht_knoepfe)
	_fang_auswahl = _mache_fang_auswahl()
	_ansicht_knoepfe.add_child(_fang_auswahl)
	_masse_knopf = _umschalter("Maße", "Maßlinien ein-/ausblenden", _setze_masse)
	_ansicht_knoepfe.add_child(_masse_knopf)
	_ansicht_menue = _mache_ansicht_menue(false)
	_ansicht_menue.visible = false
	zeile.add_child(_ansicht_menue)
	zeile.add_child(_platzhalter())

	# Rechts: Datenbank & Datei
	_anbau_knopf = _knopf("Anbau-Übersicht", "werkzeug_aktiv", uebersicht_gedrueckt.emit, "Was wann vorziehen, säen, pflanzen und ernten")
	zeile.add_child(_anbau_knopf)
	_db_knopf = _knopf("Pflanzen-Datenbank", "werkzeug_aktiv", datenbank_gedrueckt.emit, "Pflanzen und Deko verwalten")
	zeile.add_child(_db_knopf)
	zeile.add_child(_mache_datei_menue(false))
	zeile.add_child(_knopf("Speichern", "primaer", speichern_gedrueckt.emit, "Speichern (Strg+S)"))
	_zeige_ansicht_zustand()


## Handy/Tablet: wenig Platz. Zoomen geht mit zwei Fingern, Maße/Fang und Neu/Laden stecken in Menüs.
func _baue_kompakt(zeile: HBoxContainer) -> void:
	_titel_lbl = GartenTheme.mache_label("", 15)
	_titel_lbl.clip_text = true
	_titel_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_titel_lbl.custom_minimum_size = Vector2(80.0, 0.0)
	_titel_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	zeile.add_child(_titel_lbl)
	_fuege_verlauf_knoepfe_hinzu(zeile)

	zeile.add_child(_knopf("Einpassen", "neutral", einpassen_gedrueckt.emit))
	_ansicht_menue = _mache_ansicht_menue(true)
	zeile.add_child(_ansicht_menue)
	zeile.add_child(_knopf("Anbau", "werkzeug_aktiv", uebersicht_gedrueckt.emit))
	zeile.add_child(_knopf("Datenbank", "werkzeug_aktiv", datenbank_gedrueckt.emit))
	zeile.add_child(_mache_datei_menue(true))
	zeile.add_child(_knopf("Speichern", "primaer", speichern_gedrueckt.emit))
	_zeige_ansicht_zustand()


## PC: so viel zeigen, wie in die Fensterbreite passt (Stufen siehe Kopf der Datei).
func _passe_an_breite_an() -> void:
	if not is_inside_tree() or _app_titel == null:
		return
	var platz: float = get_viewport_rect().size.x - 30.0
	for stufe: int in range(3):
		_setze_titel_breite(TITEL_MAX_BREITE[stufe])
		_app_titel.visible = stufe == 0
		_app_trenner.visible = stufe == 0
		_anbau_knopf.text = "Anbau-Übersicht" if stufe == 0 else "Anbau"
		_db_knopf.text = "Pflanzen-Datenbank" if stufe == 0 else "Datenbank"
		_ansicht_knoepfe.visible = stufe < 2
		_ansicht_menue.visible = stufe == 2
		if _zeile.get_combined_minimum_size().x <= platz:
			return


func _mache_ansicht_menue(gross: bool) -> MenuButton:
	var menue: MenuButton = _menue_knopf("Ansicht", gross)
	menue.tooltip_text = "Maße und Fang"
	var popup: PopupMenu = menue.get_popup()
	popup.add_check_item("Maße", ID_MASSE)
	popup.add_separator("Fang")
	for cm: int in FANG_STUFEN_CM:
		popup.add_radio_check_item("Fang aus" if cm == 0 else "Fang %d cm" % cm, ID_FANG + cm)
	popup.id_pressed.connect(_on_ansicht_menue)
	return menue


func _mache_datei_menue(gross: bool) -> MenuButton:
	var datei: MenuButton = _menue_knopf("Datei", gross)
	datei.tooltip_text = "Neu, Laden, Speichern unter"
	var popup: PopupMenu = datei.get_popup()
	if gross:
		popup.add_item("Neuer Garten…", ID_NEU)
		popup.add_item("Garten laden…", ID_LADEN)
		popup.add_item("Speichern unter…", ID_SPEICHERN_UNTER)
	else:
		# Am PC zeigt das Menü die Tastenkürzel rechts neben dem Eintrag (Strg bzw. ⌘ auf dem Mac)
		var strg: int = KEY_MASK_CMD_OR_CTRL
		popup.add_item("Neuer Garten…", ID_NEU, (strg | KEY_N) as Key)
		popup.add_item("Garten laden…", ID_LADEN, (strg | KEY_O) as Key)
		popup.add_separator()
		popup.add_item("Speichern unter…", ID_SPEICHERN_UNTER, (strg | KEY_MASK_SHIFT | KEY_S) as Key)
		# Die Kürzel stehen nur zur Anzeige im Menü – ausgeführt werden sie im Controller
		# (der sie z. B. bei offenen Dialogen sperrt). Darum reagiert das Menü nur bei Fokus in der Leiste.
		datei.shortcut_context = self
	# Am PC: Gartenpläne auch als Datei irgendwo auf dem Rechner (z. B. zum Weitergeben oder Sichern)
	if GartenDatei.verfuegbar():
		popup.add_separator()
		popup.add_item("Als Datei speichern…", ID_DATEI_SPEICHERN)
		popup.add_item("Datei öffnen…", ID_DATEI_OEFFNEN)
		datei.tooltip_text = "Neu, Laden, Speichern unter, als Datei speichern oder öffnen"
	popup.id_pressed.connect(_on_datei_menue)
	return datei


## gross: Einträge für Finger (Handy/Tablet), sonst normale Desktop-Menügröße.
func _menue_knopf(text: String, gross: bool) -> MenuButton:
	var knopf: MenuButton = MenuButton.new()
	knopf.text = text
	knopf.flat = false
	GartenTheme.style_button(knopf, "neutral", 7, 10, 6, 13)
	var popup: PopupMenu = knopf.get_popup()
	popup.add_theme_font_size_override("font_size", 16 if gross else 14)
	popup.add_theme_font_size_override("font_separator_size", 13)
	popup.add_theme_constant_override("v_separation", 18 if gross else 10)
	return knopf


func _on_ansicht_menue(id: int) -> void:
	if id == ID_MASSE:
		_setze_masse(not _masse_an)
	elif id >= ID_FANG:
		_setze_fang(id - ID_FANG)


func _on_datei_menue(id: int) -> void:
	match id:
		ID_NEU:
			neu_gedrueckt.emit()
		ID_LADEN:
			laden_gedrueckt.emit()
		ID_SPEICHERN_UNTER:
			speichern_unter_gedrueckt.emit()
		ID_DATEI_SPEICHERN:
			datei_speichern_gedrueckt.emit()
		ID_DATEI_OEFFNEN:
			datei_oeffnen_gedrueckt.emit()


# --- Ansicht-Zustand: eine Quelle, zwei Darstellungen (Knöpfe und Menü) ---

func _setze_masse(an: bool) -> void:
	_masse_an = an
	_zeige_ansicht_zustand()
	masse_umgeschaltet.emit(an)


func _setze_fang(cm: int) -> void:
	_fang_cm = cm
	_zeige_ansicht_zustand()
	fang_geaendert.emit(float(cm))


func _zeige_ansicht_zustand() -> void:
	if _masse_knopf != null:
		_zeige_umschalter(_masse_knopf, _masse_an)
		_fang_auswahl.select(FANG_STUFEN_CM.find(_fang_cm))
	if _ansicht_menue != null:
		var popup: PopupMenu = _ansicht_menue.get_popup()
		for i: int in range(popup.item_count):
			var id: int = popup.get_item_id(i)
			if id == ID_MASSE:
				popup.set_item_checked(i, _masse_an)
			elif id >= ID_FANG:
				popup.set_item_checked(i, id - ID_FANG == _fang_cm)


func zeige_plan(plan: GartenPlan) -> void:
	if _groesse_lbl == null:
		_titel_lbl.text = plan.plan_name
		return
	_titel_lbl.text = "·  " + plan.plan_name
	_titel_lbl.tooltip_text = plan.plan_name
	_groesse_lbl.text = "%d × %d cm" % [int(roundf(plan.breite_cm)), int(roundf(plan.laenge_cm))]
	_passe_an_breite_an()


## Der Name bekommt so viel Platz, wie er braucht – höchstens max_breite.
func _setze_titel_breite(max_breite: float) -> void:
	var schrift: Font = _titel_lbl.get_theme_font("font")
	var groesse: int = _titel_lbl.get_theme_font_size("font_size")
	var noetig: float = schrift.get_string_size(_titel_lbl.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, groesse).x + 4.0
	_titel_lbl.custom_minimum_size.x = minf(noetig, max_breite)


## Rückgängig/Wiederholen nur anklickbar, wenn es etwas zurückzunehmen gibt.
func zeige_verlauf(kann_rueckgaengig: bool, kann_wiederholen: bool) -> void:
	if _rueck_knopf != null:
		_rueck_knopf.disabled = not kann_rueckgaengig
		_vor_knopf.disabled = not kann_wiederholen


func zeige_zoom(zoom_wert: float) -> void:
	if _zoom_lbl != null:
		_zoom_lbl.text = "%d%%" % int(roundf(zoom_wert * 100.0))


# --- Bausteine ---

func _knopf(text: String, typ: String, aktion: Callable, tooltip: String = "") -> Button:
	var btn: Button = GartenTheme.mache_button(text, typ)
	btn.tooltip_text = tooltip
	btn.pressed.connect(aktion)
	return btn


func _fuege_verlauf_knoepfe_hinzu(zeile: HBoxContainer) -> void:
	_rueck_knopf = _symbol_knopf(SYMBOL_RUECKGAENGIG, "Rückgängig (Strg+Z)", rueckgaengig_gedrueckt.emit)
	_vor_knopf = _symbol_knopf(SYMBOL_WIEDERHOLEN, "Wiederholen (Strg+Y oder Strg+Umschalt+Z)", wiederholen_gedrueckt.emit)
	zeile.add_child(_rueck_knopf)
	zeile.add_child(_vor_knopf)
	zeige_verlauf(false, false)


## Knopf nur mit Symbol (Text steht im Tooltip). Das Symbol folgt der Textfarbe des Themas.
func _symbol_knopf(pfad: String, tooltip: String, aktion: Callable) -> Button:
	var btn: Button = GartenTheme.mache_button("", "ghost")
	btn.icon = load(pfad) as Texture2D
	btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn.custom_minimum_size = Vector2(40.0, 0.0)
	btn.tooltip_text = tooltip
	var farbe: Color = GartenTheme.text_primaer()
	btn.add_theme_color_override("icon_normal_color", farbe)
	btn.add_theme_color_override("icon_hover_color", GartenTheme.akzent())
	btn.add_theme_color_override("icon_pressed_color", GartenTheme.akzent())
	btn.add_theme_color_override("icon_focus_color", farbe)
	btn.add_theme_color_override("icon_disabled_color", Color(farbe, 0.3))
	# Ausgegraut ohne eigenen Hintergrund – nur das blasse Symbol zeigt den Zustand
	btn.add_theme_stylebox_override("disabled", btn.get_theme_stylebox("normal"))
	btn.pressed.connect(aktion)
	return btn


## Knopf zum An/Aus-Schalten, der beim Umschalten seine Farbe wechselt.
func _umschalter(text: String, tooltip: String, aktion: Callable) -> Button:
	var btn: Button = GartenTheme.mache_button(text, "werkzeug_aktiv")
	btn.toggle_mode = true
	btn.tooltip_text = tooltip
	btn.toggled.connect(aktion)
	return btn


func _zeige_umschalter(btn: Button, an: bool) -> void:
	btn.set_pressed_no_signal(an)
	GartenTheme.style_button(btn, "werkzeug_aktiv" if an else "neutral", 7, 10, 6, 13)


func _mache_fang_auswahl() -> OptionButton:
	var auswahl: OptionButton = OptionButton.new()
	auswahl.tooltip_text = "Fang: Objekte rasten beim Ziehen auf dieses Maß ein"
	for cm: int in FANG_STUFEN_CM:
		auswahl.add_item("Fang: Aus" if cm == 0 else "Fang: %d cm" % cm, cm)
	GartenTheme.style_button(auswahl, "neutral", 7, 10, 6, 13)
	auswahl.item_selected.connect(func(index: int) -> void: _setze_fang(auswahl.get_item_id(index)))
	return auswahl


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
