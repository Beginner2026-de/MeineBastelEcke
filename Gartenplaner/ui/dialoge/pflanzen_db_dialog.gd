class_name PflanzenDbDialog
extends ColorRect
## Dialog zum Bearbeiten der Garten-Datenbank: Pflanzen und Deko-Katalog (oben umschalten).
##
## Pflanzen: links die gefilterte Liste, rechts Reiter für die gewählte Pflanze:
##   Allgemein | Merkmale | Standort | Wuchs | Zeiten | Beziehungen
## Deko-Katalog: siehe DekoKatalogAnsicht.
## Alle Änderungen werden erst mit "Änderungen speichern" in die Datenbank übernommen.
## Beziehungen gelten in beide Richtungen: "Tomate – Basilikum: gut" sieht man auch beim Basilikum.

signal datenbank_geaendert()
signal geschlossen()

## Einträge der Beziehungs-Auswahl. Index 0 = keine Beziehung, danach PflanzenBeziehung.Art + 1.
const BEZIEHUNG_AUSWAHL: Array[String] = ["–", "Gut", "Neutral", "Schlecht"]
const KEINE_BEZIEHUNG: int = -1
const ZEIT_REIHEN: Array[String] = ["vorzucht", "aussaat", "ernte", "bluete"]
## So viele Pflanzen zeigt die Liste auf einmal.
const SEITE: int = 50
## So viele Zeilen zeigt der Reiter "Beziehungen" höchstens.
const MAX_BEZIEHUNGS_ZEILEN: int = 40

## Filter der Liste bleibt beim nächsten Öffnen erhalten.
static var _filter: PflanzenFilter = PflanzenFilter.new()

var datenbank: PflanzenDatenbank = null
## Mit dem Deko-Katalog statt den Pflanzen starten.
var start_mit_deko: bool = false

var _angezeigt: int = SEITE
var _pflanzen_bereich: Control
var _deko_ansicht: DekoKatalogAnsicht
var _modus_knoepfe: Array[Button] = []
var _titel_lbl: Label
var _untertitel_lbl: Label

var _ausgewaehlte_id: String = ""
var _ist_neu: bool = false
var _aktueller_bild_pfad: String = ""
## Partner-ID -> {"art": int (KEINE_BEZIEHUNG oder PflanzenBeziehung.Art), "grund": String}
var _akt_beziehungen: Dictionary = {}

# Liste links
var _liste_vbox: VBoxContainer
var _treffer_lbl: Label
var _status_lbl: Label

# Reiter "Allgemein"
var _bild_preview: TextureRect
var _bild_pfad_lbl: Label
var _name_input: LineEdit
var _familie_input: LineEdit
var _farbe_picker: ColorPickerButton
var _art_auswahl: OptionButton
var _beschreibung_input: TextEdit
var _wiki_input: LineEdit

# Reiter "Merkmale": Merkmal-ID -> CheckBox
var _merkmal_checks: Dictionary = {}

# Reiter "Standort"
var _licht_auswahl: OptionButton
var _wasser_auswahl: OptionButton
var _naehrstoff_auswahl: OptionButton
var _temp_min_spin: SpinBox
var _temp_max_spin: SpinBox
var _frost_check: CheckBox
var _winterhart_spin: SpinBox
var _mehrjaehrig_check: CheckBox
var _invasiv_auswahl: OptionButton
var _invasiv_grund_input: TextEdit

# Reiter "Wuchs"
var _hoehe_spin: SpinBox
var _breite_spin: SpinBox
var _wurzel_breite_spin: SpinBox
var _wurzel_tiefe_spin: SpinBox
var _keimrate_spin: SpinBox
var _abstand_ergebnis_lbl: Label

# Reiter "Zeiten": Reihe -> Array der 12 Monatsknöpfe
var _monat_knoepfe: Dictionary = {}
var _kalender_bar: JahresKalenderBar

# Reiter "Beziehungen"
var _beziehung_suche: LineEdit
var _beziehung_summe: Label
var _beziehung_liste: VBoxContainer
## Partner-ID -> PanelContainer der Zeile (zum Einfärben und Filtern)
var _beziehung_zeilen: Dictionary = {}

var _loeschen_btn: Button
var _duplizieren_btn: Button
var _file_dialog: FileDialog


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color(0.02, 0.04, 0.03, 0.68)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_baue_ui()
	_aktualisiere_liste()
	if datenbank != null and not datenbank.eintraege.is_empty():
		_waehle_eintrag(datenbank.sortierte_eintraege()[0].id)
	else:
		_neue_pflanze_starten()
	_zeige_modus(start_mit_deko)


func oeffne_mit_pflanze(pflanze_id: String) -> void:
	if not pflanze_id.is_empty() and datenbank != null and datenbank.finde_nach_id(pflanze_id) != null:
		_waehle_eintrag(pflanze_id)


# =====================================================================
#  AUFBAU
# =====================================================================

func _baue_ui() -> void:
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var modal: PanelContainer = PanelContainer.new()
	modal.custom_minimum_size = GartenTheme.fenster_groesse(Vector2(1100.0, 700.0), self)
	modal.add_theme_stylebox_override("panel", GartenTheme.schatten_box(GartenTheme.panel_farbe(), GartenTheme.rand_farbe(), 10, 28, 0, 0))
	center.add_child(modal)

	var root_vbox: VBoxContainer = VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 0)
	modal.add_child(root_vbox)
	root_vbox.add_child(_baue_kopf())

	var body_margin: MarginContainer = MarginContainer.new()
	body_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for seite: String in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		body_margin.add_theme_constant_override(seite, 16)
	root_vbox.add_child(body_margin)

	_deko_ansicht = DekoKatalogAnsicht.new()
	_deko_ansicht.datenbank = datenbank
	_deko_ansicht.datenbank_geaendert.connect(datenbank_geaendert.emit)
	body_margin.add_child(_deko_ansicht)

	var split: HBoxContainer = HBoxContainer.new()
	split.add_theme_constant_override("separation", 18)
	body_margin.add_child(split)
	_pflanzen_bereich = split
	split.add_child(_baue_liste())
	split.add_child(VSeparator.new())

	var rechts: VBoxContainer = VBoxContainer.new()
	rechts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rechts.add_theme_constant_override("separation", 12)
	split.add_child(rechts)

	var tabs: TabContainer = TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	GartenTheme.style_tabs(tabs, 13, 14, 8, 14)
	tabs.add_child(_baue_reiter_allgemein())
	tabs.add_child(_baue_reiter_merkmale())
	tabs.add_child(_baue_reiter_standort())
	tabs.add_child(_baue_reiter_wuchs())
	tabs.add_child(_baue_reiter_zeiten())
	tabs.add_child(_baue_reiter_beziehungen())
	rechts.add_child(tabs)
	rechts.add_child(_baue_aktionen())

	_file_dialog = FileDialog.new()
	_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_file_dialog.title = "Pflanzenbild auswählen"
	_file_dialog.filters = PackedStringArray(["*.png, *.jpg, *.jpeg, *.webp, *.svg ; Bilddateien"])
	_file_dialog.file_selected.connect(_on_bild_datei_gewaehlt)
	add_child(_file_dialog)


func _baue_kopf() -> PanelContainer:
	var kopf: PanelContainer = PanelContainer.new()
	kopf.add_theme_stylebox_override("panel", GartenTheme.box(GartenTheme.karte_farbe(), GartenTheme.rand_farbe(), 8, 0, 22, 14))
	var zeile: HBoxContainer = HBoxContainer.new()
	zeile.add_theme_constant_override("separation", 12)
	kopf.add_child(zeile)

	var texte: VBoxContainer = VBoxContainer.new()
	texte.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_titel_lbl = GartenTheme.mache_label("Pflanzen-Datenbank", 21)
	texte.add_child(_titel_lbl)
	# Bricht um statt das Fenster zu verbreitern (auf dem Handy sonst rechts abgeschnitten)
	_untertitel_lbl = GartenTheme.mache_hinweis("")
	texte.add_child(_untertitel_lbl)
	zeile.add_child(texte)

	_modus_knoepfe.clear()
	for paar: Array in [["Pflanzen", false], ["Deko-Katalog", true]]:
		var knopf: Button = GartenTheme.mache_button(String(paar[0]), "neutral", 14)
		knopf.pressed.connect(_zeige_modus.bind(bool(paar[1])))
		zeile.add_child(knopf)
		_modus_knoepfe.append(knopf)
	zeile.add_child(VSeparator.new())

	var schliessen: Button = GartenTheme.mache_button("Schließen", "neutral", 14)
	schliessen.pressed.connect(_on_schliessen)
	zeile.add_child(schliessen)
	return kopf


func _baue_liste() -> VBoxContainer:
	var spalte: VBoxContainer = VBoxContainer.new()
	spalte.custom_minimum_size = Vector2(290.0, 0.0)
	spalte.add_theme_constant_override("separation", 10)

	var neu: Button = GartenTheme.mache_button("+ Neue Pflanze anlegen", "primaer", 14)
	neu.pressed.connect(_neue_pflanze_starten)
	spalte.add_child(neu)

	var filter_leiste: PflanzenFilterLeiste = PflanzenFilterLeiste.new()
	spalte.add_child(filter_leiste)
	filter_leiste.zeige(_filter, "Pflanze oder Familie suchen...")
	filter_leiste.geaendert.connect(_on_filter_geaendert)
	_treffer_lbl = GartenTheme.mache_label("", 11, true)
	spalte.add_child(_treffer_lbl)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	spalte.add_child(scroll)
	_liste_vbox = VBoxContainer.new()
	_liste_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_liste_vbox.add_theme_constant_override("separation", 8)
	scroll.add_child(_liste_vbox)
	return spalte


func _neuer_reiter(titel: String) -> VBoxContainer:
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.name = titel
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var inhalt: VBoxContainer = VBoxContainer.new()
	inhalt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inhalt.add_theme_constant_override("separation", 10)
	scroll.add_child(inhalt)
	return inhalt


## Fügt Titel + Feld als kleine Spalte in eine Zeile ein.
func _feld(zeile: Container, titel: String, feld: Control) -> void:
	var spalte: VBoxContainer = VBoxContainer.new()
	spalte.add_theme_constant_override("separation", 4)
	spalte.add_child(GartenTheme.mache_sektion_titel(titel))
	spalte.add_child(feld)
	zeile.add_child(spalte)


func _baue_reiter_allgemein() -> ScrollContainer:
	var reiter: VBoxContainer = _neuer_reiter("Allgemein")

	var oben: HBoxContainer = HBoxContainer.new()
	oben.add_theme_constant_override("separation", 16)
	reiter.add_child(oben)

	var bild_box: PanelContainer = PanelContainer.new()
	bild_box.custom_minimum_size = Vector2(138.0, 138.0)
	bild_box.add_theme_stylebox_override("panel", GartenTheme.box(GartenTheme.karte_farbe(), GartenTheme.rand_farbe(), 8, 1, 8, 8))
	_bild_preview = GartenTheme.mache_vorschaubild(120.0, "")
	bild_box.add_child(_bild_preview)
	oben.add_child(bild_box)

	var meta: VBoxContainer = VBoxContainer.new()
	meta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta.add_theme_constant_override("separation", 8)
	oben.add_child(meta)
	meta.add_child(GartenTheme.mache_sektion_titel("Name der Pflanze"))
	_name_input = GartenTheme.mache_eingabe("", "z. B. Tomate, Zucchini, Lavendel...", 16)
	meta.add_child(_name_input)

	var bild_knoepfe: HBoxContainer = HBoxContainer.new()
	bild_knoepfe.add_theme_constant_override("separation", 8)
	var waehlen: Button = GartenTheme.mache_button("Bild wählen...")
	waehlen.pressed.connect(_file_dialog_oeffnen)
	bild_knoepfe.add_child(waehlen)
	var entfernen: Button = GartenTheme.mache_button("Entfernen", "ghost")
	entfernen.pressed.connect(_on_bild_entfernen)
	bild_knoepfe.add_child(entfernen)
	meta.add_child(bild_knoepfe)
	_bild_pfad_lbl = GartenTheme.mache_label("", 11, true)
	_bild_pfad_lbl.clip_text = true
	meta.add_child(_bild_pfad_lbl)

	var zeile: HBoxContainer = HBoxContainer.new()
	zeile.add_theme_constant_override("separation", 16)
	reiter.add_child(zeile)
	_familie_input = GartenTheme.mache_eingabe("", "z. B. Kürbisgewächse")
	_familie_input.custom_minimum_size = Vector2(220.0, 0.0)
	_feld(zeile, "Pflanzenfamilie", _familie_input)
	_art_auswahl = GartenTheme.mache_auswahl(PflanzenMerkmale.ART_TEXT, 0)
	_art_auswahl.custom_minimum_size = Vector2(150.0, 0.0)
	_feld(zeile, "Art", _art_auswahl)
	_farbe_picker = ColorPickerButton.new()
	_farbe_picker.custom_minimum_size = Vector2(120.0, 34.0)
	_farbe_picker.tooltip_text = "Akzentfarbe der Pflanze wählen"
	_farbe_picker.accessibility_name = _farbe_picker.tooltip_text
	_farbe_picker.edit_alpha = false
	_feld(zeile, "Akzentfarbe", _farbe_picker)

	reiter.add_child(GartenTheme.mache_sektion_titel("Beschreibung & Pflegehinweise"))
	_beschreibung_input = TextEdit.new()
	_beschreibung_input.custom_minimum_size = Vector2(0.0, 110.0)
	_beschreibung_input.placeholder_text = "Boden, Pflege, Besonderheiten..."
	_beschreibung_input.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	GartenTheme.style_input(_beschreibung_input, 10, 8, 14)
	reiter.add_child(_beschreibung_input)

	reiter.add_child(GartenTheme.mache_sektion_titel("Mehr Infos (Link)"))
	var link_zeile: HBoxContainer = HBoxContainer.new()
	link_zeile.add_theme_constant_override("separation", 8)
	reiter.add_child(link_zeile)
	_wiki_input = GartenTheme.mache_eingabe("", "z. B. https://de.wikipedia.org/wiki/Tomate")
	_wiki_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	link_zeile.add_child(_wiki_input)
	var oeffnen: Button = GartenTheme.mache_button("Öffnen", "neutral")
	oeffnen.tooltip_text = "Link im Browser öffnen"
	oeffnen.pressed.connect(func() -> void: PflanzenWiki.oeffne(_wiki_input.text))
	link_zeile.add_child(oeffnen)
	return reiter.get_parent() as ScrollContainer


func _baue_reiter_merkmale() -> ScrollContainer:
	var reiter: VBoxContainer = _neuer_reiter("Merkmale")
	reiter.add_child(GartenTheme.mache_hinweis("Wofür ist die Pflanze gut? Danach kannst du in allen Pflanzenlisten filtern. "
		+ "Bienenweide, Schmetterlings- und Nützlingsfreundlich zählen automatisch auch als insektenfreundlich."))
	_merkmal_checks.clear()
	var gruppe: String = ""
	for m: Dictionary in PflanzenMerkmale.MERKMALE:
		if String(m["gruppe"]) != gruppe:
			gruppe = String(m["gruppe"])
			reiter.add_child(GartenTheme.mache_sektion_titel(gruppe))
		var check: CheckBox = GartenTheme.mache_checkbox("%s – %s" % [String(m["text"]), String(m["info"])])
		check.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		reiter.add_child(check)
		_merkmal_checks[String(m["id"])] = check
	return reiter.get_parent() as ScrollContainer


func _baue_reiter_standort() -> ScrollContainer:
	var reiter: VBoxContainer = _neuer_reiter("Standort")
	reiter.add_child(GartenTheme.mache_hinweis("Diese Werte erscheinen im Steckbrief und in den Tooltips."))

	var zeile: HBoxContainer = HBoxContainer.new()
	zeile.add_theme_constant_override("separation", 16)
	reiter.add_child(zeile)
	_licht_auswahl = GartenTheme.mache_auswahl(PflanzeEintrag.LICHT_TEXT, 1)
	_feld(zeile, "Licht", _licht_auswahl)
	_wasser_auswahl = GartenTheme.mache_auswahl(PflanzeEintrag.WASSER_TEXT, 1)
	_feld(zeile, "Wasserbedarf", _wasser_auswahl)
	_naehrstoff_auswahl = GartenTheme.mache_auswahl(PflanzeEintrag.NAEHRSTOFF_TEXT, 1)
	_feld(zeile, "Nährstoffbedarf", _naehrstoff_auswahl)

	var temp: HBoxContainer = HBoxContainer.new()
	temp.add_theme_constant_override("separation", 16)
	reiter.add_child(temp)
	_temp_min_spin = _mache_temperatur_spin()
	_feld(temp, "Temperatur von", _temp_min_spin)
	_temp_max_spin = _mache_temperatur_spin()
	_feld(temp, "bis", _temp_max_spin)
	_winterhart_spin = _mache_temperatur_spin()
	_winterhart_spin.tooltip_text = "Tiefste Wintertemperatur, die die Pflanze im Freien übersteht.\nWird mit dem Standort verglichen (Garten-Einstellungen → Standort)."
	_feld(temp, "Winterhart bis", _winterhart_spin)

	_frost_check = GartenTheme.mache_checkbox("Frostempfindlich (erst nach den Eisheiligen ins Freie)")
	reiter.add_child(_frost_check)

	_mehrjaehrig_check = GartenTheme.mache_checkbox("Mehrjährig (bleibt mehrere Jahre am selben Platz)")
	reiter.add_child(_mehrjaehrig_check)

	# Eigene Kategorie, unabhängig von Art und Merkmalen
	reiter.add_child(HSeparator.new())
	reiter.add_child(GartenTheme.mache_sektion_titel("Invasivität (Mitteleuropa)"))
	reiter.add_child(GartenTheme.mache_hinweis("Invasiv = breitet sich in der freien Natur aus und verdrängt heimische Arten. "
		+ "Wuchern im Beet (z. B. Minze) zählt nicht. " + PflanzenInvasiv.QUELLE))
	_invasiv_auswahl = GartenTheme.mache_auswahl(PflanzeEintrag.INVASIV_TEXT, 0)
	reiter.add_child(_invasiv_auswahl)
	_invasiv_grund_input = TextEdit.new()
	_invasiv_grund_input.custom_minimum_size = Vector2(0.0, 70.0)
	_invasiv_grund_input.placeholder_text = "Begründung / Hinweis (wo verwildert sie, was hilft?)"
	_invasiv_grund_input.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	GartenTheme.style_input(_invasiv_grund_input, 10, 8, 13)
	reiter.add_child(_invasiv_grund_input)
	return reiter.get_parent() as ScrollContainer


func _baue_reiter_wuchs() -> ScrollContainer:
	var reiter: VBoxContainer = _neuer_reiter("Wuchs")
	reiter.add_child(GartenTheme.mache_hinweis("Werte für eine ausgewachsene Pflanze. Daraus berechnet der Planer den Pflanzabstand "
		+ "und das automatische Sortieren im Beet: Die Hauptwurzelbereiche dürfen sich nicht berühren, "
		+ "die Blätter höchstens um 10 % überlappen."))

	var oben: HBoxContainer = HBoxContainer.new()
	oben.add_theme_constant_override("separation", 16)
	reiter.add_child(oben)
	_hoehe_spin = _mache_wuchs_spin(1.0, 400.0)
	_feld(oben, "Wuchshöhe", _hoehe_spin)
	_breite_spin = _mache_wuchs_spin(2.0, 300.0)
	_feld(oben, "Wuchsbreite (Blätter)", _breite_spin)

	var unten: HBoxContainer = HBoxContainer.new()
	unten.add_theme_constant_override("separation", 16)
	reiter.add_child(unten)
	_wurzel_breite_spin = _mache_wuchs_spin(2.0, 300.0)
	_feld(unten, "Hauptwurzelbereich (Breite)", _wurzel_breite_spin)
	_wurzel_tiefe_spin = _mache_wuchs_spin(2.0, 300.0)
	_feld(unten, "Wurzeltiefe", _wurzel_tiefe_spin)

	var keim: HBoxContainer = HBoxContainer.new()
	keim.add_theme_constant_override("separation", 16)
	reiter.add_child(keim)
	_keimrate_spin = GartenTheme.mache_cm_spin(75.0, 5.0, 100.0, 5.0)
	_keimrate_spin.suffix = " %"
	_keimrate_spin.custom_minimum_size = Vector2(150.0, 34.0)
	_keimrate_spin.size_flags_horizontal = Control.SIZE_FILL
	_keimrate_spin.tooltip_text = "Wie viele Samen keimen (bei Steckzwiebeln, Knollen und Ablegern: wie viele anwachsen).\n" \
		+ "Damit berechnet die Anbau-Übersicht, wie viele Pflanzen du vorziehen oder säen solltest."
	_feld(keim, "Keimrate", _keimrate_spin)

	var karte: PanelContainer = PanelContainer.new()
	karte.add_theme_stylebox_override("panel", GartenTheme.box(GartenTheme.karte_farbe(), GartenTheme.rand_farbe(), 8, 1, 12, 10))
	_abstand_ergebnis_lbl = GartenTheme.mache_label("", 14)
	_abstand_ergebnis_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	karte.add_child(_abstand_ergebnis_lbl)
	reiter.add_child(karte)

	for spin: SpinBox in [_breite_spin, _wurzel_breite_spin]:
		spin.value_changed.connect(_aktualisiere_abstand_ergebnis.unbind(1))
	return reiter.get_parent() as ScrollContainer


func _mache_wuchs_spin(min_wert: float, max_wert: float) -> SpinBox:
	var spin: SpinBox = GartenTheme.mache_cm_spin(30.0, min_wert, max_wert, 1.0)
	spin.custom_minimum_size = Vector2(150.0, 34.0)
	spin.size_flags_horizontal = Control.SIZE_FILL
	return spin


## Zeigt den Pflanzabstand, der sich aus Blatt- und Wurzelbreite ergibt.
func _aktualisiere_abstand_ergebnis() -> void:
	var probe: PflanzeEintrag = PflanzeEintrag.new()
	probe.wuchs_breite_cm = float(_breite_spin.value)
	probe.wurzel_breite_cm = float(_wurzel_breite_spin.value)
	var wurzeln: float = probe.wurzel_breite_cm
	var blaetter: float = probe.wuchs_breite_cm * (1.0 - PflanzeEintrag.BLATT_UEBERLAPPUNG)
	var grund: String = "die Wurzeln" if wurzeln >= blaetter else "die Blätter"
	_abstand_ergebnis_lbl.text = "Pflanzabstand zur gleichen Sorte: %d cm (Mitte zu Mitte, bestimmt durch %s)" % [
		int(roundf(probe.pflanzabstand_cm())), grund]


func _mache_temperatur_spin() -> SpinBox:
	var spin: SpinBox = GartenTheme.mache_cm_spin(15.0, -50.0, 45.0, 1.0)
	spin.suffix = " °C"
	spin.custom_minimum_size = Vector2(130.0, 34.0)
	spin.size_flags_horizontal = Control.SIZE_FILL
	return spin


func _baue_reiter_zeiten() -> ScrollContainer:
	var reiter: VBoxContainer = _neuer_reiter("Zeiten")
	reiter.add_child(GartenTheme.mache_hinweis("Monate anklicken, in denen vorgezogen, gesät bzw. gepflanzt, geerntet wird oder die Pflanze blüht. "
		+ "Bei Bäumen, Sträuchern und gekauften Stauden steht \"Aussaat\" für die Pflanzzeit."))

	var raster: GridContainer = GridContainer.new()
	raster.columns = 13
	raster.add_theme_constant_override("h_separation", 4)
	raster.add_theme_constant_override("v_separation", 6)
	reiter.add_child(raster)

	raster.add_child(Control.new())
	for monat: String in PflanzeEintrag.MONAT_KURZ:
		var lbl: Label = GartenTheme.mache_label(monat, 11, true)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		raster.add_child(lbl)

	var titel: Dictionary = {"vorzucht": "Vorzucht", "aussaat": "Aussaat", "ernte": "Ernte", "bluete": "Blüte"}
	for reihe: String in ZEIT_REIHEN:
		var farbe: Color = _reihen_farbe(reihe)
		var name_lbl: HBoxContainer = GartenTheme.mache_punkt_label(String(titel[reihe]), farbe)
		name_lbl.custom_minimum_size = Vector2(90.0, 0.0)
		raster.add_child(name_lbl)
		var knoepfe: Array[Button] = []
		for i: int in range(12):
			var knopf: Button = Button.new()
			knopf.toggle_mode = true
			knopf.custom_minimum_size = Vector2(36.0, 28.0)
			knopf.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			# 12 Monate nebeneinander: auf dem Handy nur höher, nicht 48 dp breit (sonst zu breit fürs Fenster)
			knopf.set_meta(TouchAnpassung.META_FREIE_BREITE, true)
			knopf.tooltip_text = "%s im %s" % [String(titel[reihe]), PflanzeEintrag.MONAT_KURZ[i]]
			_stil_monatsknopf(knopf, farbe)
			knopf.toggled.connect(_aktualisiere_kalender_vorschau.unbind(1))
			raster.add_child(knopf)
			knoepfe.append(knopf)
		_monat_knoepfe[reihe] = knoepfe

	var karte: PanelContainer = PanelContainer.new()
	karte.add_theme_stylebox_override("panel", GartenTheme.box(GartenTheme.karte_farbe(), GartenTheme.rand_farbe(), 8, 1, 12, 10))
	var spalte: VBoxContainer = VBoxContainer.new()
	spalte.add_theme_constant_override("separation", 6)
	karte.add_child(spalte)
	spalte.add_child(GartenTheme.mache_sektion_titel("Jahreskalender-Vorschau"))
	_kalender_bar = JahresKalenderBar.new()
	spalte.add_child(_kalender_bar)
	reiter.add_child(karte)
	return reiter.get_parent() as ScrollContainer


func _reihen_farbe(reihe: String) -> Color:
	match reihe:
		"vorzucht":
			return GartenTheme.AKZENT_VORZUCHT
		"aussaat":
			return GartenTheme.AKZENT_AUSSAAT
		"bluete":
			return GartenTheme.AKZENT_BLUETE
	return GartenTheme.AKZENT_ERNTE


func _stil_monatsknopf(knopf: Button, farbe: Color) -> void:
	var aus: StyleBoxFlat = GartenTheme.box(GartenTheme.karte_farbe(), GartenTheme.rand_farbe(), 4, 1, 2, 2)
	var aus_hover: StyleBoxFlat = GartenTheme.box(GartenTheme.karte_hover_farbe(), farbe, 4, 1, 2, 2)
	var an: StyleBoxFlat = GartenTheme.box(farbe, farbe.darkened(0.2), 4, 1, 2, 2)
	var an_hover: StyleBoxFlat = GartenTheme.box(farbe.lightened(0.12), farbe, 4, 1, 2, 2)
	knopf.add_theme_stylebox_override("normal", aus)
	knopf.add_theme_stylebox_override("hover", aus_hover)
	knopf.add_theme_stylebox_override("pressed", an)
	knopf.add_theme_stylebox_override("hover_pressed", an_hover)
	knopf.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	knopf.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func _baue_reiter_beziehungen() -> ScrollContainer:
	var reiter: VBoxContainer = _neuer_reiter("Beziehungen")
	reiter.add_child(GartenTheme.mache_hinweis(
		"Lege fest, ob eine andere Pflanze ein guter, neutraler oder schlechter Nachbar ist. "
		+ "Eine Beziehung gilt in beide Richtungen und steht nur einmal in der Datenbank. "
		+ "Angezeigt werden die gesetzten Beziehungen; für eine neue nach der Pflanze suchen."))

	var kopf: HBoxContainer = HBoxContainer.new()
	kopf.add_theme_constant_override("separation", 12)
	reiter.add_child(kopf)
	_beziehung_suche = GartenTheme.mache_eingabe("", "Pflanze in der Liste suchen...", 13)
	_beziehung_suche.clear_button_enabled = true
	_beziehung_suche.custom_minimum_size = Vector2(240.0, 0.0)
	_beziehung_suche.text_changed.connect(_baue_beziehungs_zeilen.unbind(1))
	kopf.add_child(_beziehung_suche)
	_beziehung_summe = GartenTheme.mache_label("", 12, true)
	_beziehung_summe.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_beziehung_summe.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	kopf.add_child(_beziehung_summe)

	_beziehung_liste = VBoxContainer.new()
	_beziehung_liste.add_theme_constant_override("separation", 5)
	reiter.add_child(_beziehung_liste)
	return reiter.get_parent() as ScrollContainer


func _baue_aktionen() -> HBoxContainer:
	var leiste: HBoxContainer = HBoxContainer.new()
	leiste.add_theme_constant_override("separation", 10)

	var speichern: Button = GartenTheme.mache_button("Änderungen speichern", "primaer", 14)
	speichern.pressed.connect(_on_speichern)
	leiste.add_child(speichern)
	_duplizieren_btn = GartenTheme.mache_button("Duplizieren", "neutral", 14)
	_duplizieren_btn.pressed.connect(_on_duplizieren)
	leiste.add_child(_duplizieren_btn)
	_loeschen_btn = GartenTheme.mache_button("Löschen", "gefahr", 14)
	_loeschen_btn.pressed.connect(_on_loeschen)
	leiste.add_child(_loeschen_btn)

	_status_lbl = GartenTheme.mache_label("", 13)
	_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	leiste.add_child(_status_lbl)
	return leiste


# =====================================================================
#  LISTE LINKS
# =====================================================================

func _on_filter_geaendert() -> void:
	_angezeigt = SEITE
	_aktualisiere_liste()


func _mehr_anzeigen() -> void:
	_angezeigt += SEITE
	_aktualisiere_liste()


func _aktualisiere_liste() -> void:
	GartenTheme.leere(_liste_vbox)
	if datenbank == null:
		return
	var treffer: Array[PflanzeEintrag] = _filter.filtere(datenbank.sortierte_eintraege())
	_treffer_lbl.text = "%d von %d Pflanzen" % [treffer.size(), datenbank.eintraege.size()]
	if treffer.size() > _angezeigt:
		var mehr: Button = GartenTheme.mache_button("%d weitere anzeigen" % (treffer.size() - _angezeigt), "ghost", 12)
		mehr.pressed.connect(_mehr_anzeigen)
		_liste_vbox.add_child(mehr)
		# Der Knopf soll unten stehen
		_liste_vbox.move_child.call_deferred(mehr, -1)
	for i: int in range(mini(treffer.size(), _angezeigt)):
		var eintrag: PflanzeEintrag = treffer[i]
		var aktiv: bool = not _ist_neu and eintrag.id == _ausgewaehlte_id
		var akz: Color = GartenTheme.akzent()
		var karte: PanelContainer = PanelContainer.new()
		karte.add_theme_stylebox_override("panel", GartenTheme.box(Color(akz, 0.16) if aktiv else GartenTheme.karte_farbe(), akz if aktiv else GartenTheme.rand_farbe(), 8, 1, 10, 8))
		karte.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		karte.tooltip_text = MischkulturService.mache_tooltip_fuer_pflanze(eintrag)
		karte.gui_input.connect(_on_karte_eingabe.bind(eintrag.id))

		var zeile: HBoxContainer = HBoxContainer.new()
		zeile.add_theme_constant_override("separation", 10)
		zeile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		karte.add_child(zeile)
		zeile.add_child(GartenTheme.mache_vorschaubild(44.0, eintrag.bild_pfad))

		var texte: VBoxContainer = VBoxContainer.new()
		texte.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		texte.mouse_filter = Control.MOUSE_FILTER_IGNORE
		zeile.add_child(texte)
		var name_lbl: Label = GartenTheme.mache_label(eintrag.pflanzen_name if not eintrag.pflanzen_name.is_empty() else "Unbenannt", 14)
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		name_lbl.clip_text = true
		texte.add_child(name_lbl)
		var art_lbl: Label = GartenTheme.mache_label(eintrag.art_text(), 10, false, PflanzenMerkmale.art_farbe(eintrag.art))
		art_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		texte.add_child(art_lbl)
		var kalender: JahresKalenderBar = JahresKalenderBar.new()
		kalender.mouse_filter = Control.MOUSE_FILTER_IGNORE
		kalender.zeige_pflanze(eintrag, true)
		texte.add_child(kalender)
		_liste_vbox.add_child(karte)


func _on_karte_eingabe(ereignis: InputEvent, pflanze_id: String) -> void:
	var maus: InputEventMouseButton = ereignis as InputEventMouseButton
	if maus != null and maus.pressed and maus.button_index == MOUSE_BUTTON_LEFT:
		_waehle_eintrag(pflanze_id)


# =====================================================================
#  FORMULAR FÜLLEN
# =====================================================================

func _waehle_eintrag(pflanze_id: String) -> void:
	var e: PflanzeEintrag = datenbank.finde_nach_id(pflanze_id) if datenbank != null else null
	if e == null:
		return
	_ist_neu = false
	_ausgewaehlte_id = e.id
	_fuelle_formular(e)
	_zeige_status("", false)


func _neue_pflanze_starten() -> void:
	_ist_neu = true
	_ausgewaehlte_id = GartenDatenbankService.generiere_id("pflanze")
	var leer: PflanzeEintrag = PflanzeEintrag.new()
	leer.farbe = GartenTheme.akzent()
	_fuelle_formular(leer)
	_zeige_status("Neue Pflanze – Daten eingeben & speichern", false)
	_name_input.grab_focus()


func _fuelle_formular(e: PflanzeEintrag) -> void:
	_aktueller_bild_pfad = e.bild_pfad
	_name_input.text = e.pflanzen_name
	_familie_input.text = e.familie
	_art_auswahl.selected = e.art
	_farbe_picker.color = e.farbe
	for m_id: Variant in _merkmal_checks:
		(_merkmal_checks[m_id] as CheckBox).button_pressed = e.merkmale.has(String(m_id))
	_hoehe_spin.value = e.wuchs_hoehe_cm
	_breite_spin.value = e.wuchs_breite_cm
	_wurzel_breite_spin.value = e.wurzel_breite_cm
	_wurzel_tiefe_spin.value = e.wurzel_tiefe_cm
	_keimrate_spin.value = roundf(e.keimrate * 100.0)
	_aktualisiere_abstand_ergebnis()
	_beschreibung_input.text = e.beschreibung
	_wiki_input.text = e.wiki_link

	_licht_auswahl.selected = e.licht
	_wasser_auswahl.selected = e.wasserbedarf
	_naehrstoff_auswahl.selected = e.naehrstoffbedarf
	_temp_min_spin.value = e.temperatur_min
	_temp_max_spin.value = e.temperatur_max
	_frost_check.button_pressed = e.frostempfindlich
	_winterhart_spin.value = e.winterhaerte()
	_mehrjaehrig_check.button_pressed = e.mehrjaehrig
	_invasiv_auswahl.selected = e.invasiv
	_invasiv_grund_input.text = e.invasiv_grund

	_setze_monate("vorzucht", e.vorzucht_monate)
	_setze_monate("aussaat", e.aussaat_monate)
	_setze_monate("ernte", e.ernte_monate)
	_setze_monate("bluete", e.bluete_monate)

	_lade_beziehungen(e.id)
	_aktualisiere_bild_vorschau()
	_aktualisiere_kalender_vorschau()
	_loeschen_btn.disabled = _ist_neu
	_duplizieren_btn.disabled = _ist_neu
	_aktualisiere_liste()


func _setze_monate(reihe: String, monate: Array[int]) -> void:
	var knoepfe: Array[Button] = []
	knoepfe.assign(_monat_knoepfe[reihe])
	for i: int in range(12):
		knoepfe[i].set_pressed_no_signal(monate.has(i + 1))


func _lies_monate(reihe: String) -> Array[int]:
	var monate: Array[int] = []
	var knoepfe: Array[Button] = []
	knoepfe.assign(_monat_knoepfe[reihe])
	for i: int in range(12):
		if knoepfe[i].button_pressed:
			monate.append(i + 1)
	return monate


func _aktualisiere_kalender_vorschau() -> void:
	_kalender_bar.setze_monate(_lies_monate("vorzucht"), _lies_monate("aussaat"), _lies_monate("ernte"), false, _lies_monate("bluete"))


func _aktualisiere_bild_vorschau() -> void:
	_bild_preview.texture = GartenDatenbankService.lade_textur(_aktueller_bild_pfad)
	_bild_pfad_lbl.text = "Kein Bild (Farbkreis mit Anfangsbuchstabe)" if _aktueller_bild_pfad.is_empty() else _aktueller_bild_pfad.get_file()


# =====================================================================
#  BEZIEHUNGEN (gepuffert bis zum Speichern)
# =====================================================================

func _lade_beziehungen(pflanze_id: String) -> void:
	_akt_beziehungen.clear()
	for partner: PflanzeEintrag in datenbank.eintraege:
		if partner.id == pflanze_id:
			continue
		var bez: PflanzenBeziehung = datenbank.beziehung(pflanze_id, partner.id)
		_akt_beziehungen[partner.id] = {
			"art": bez.art if bez != null else KEINE_BEZIEHUNG,
			"grund": bez.grund if bez != null else "",
		}
	_baue_beziehungs_zeilen()


## Zeigt die gesetzten Beziehungen und, wenn gesucht wird, die passenden Pflanzen (höchstens MAX_BEZIEHUNGS_ZEILEN).
func _baue_beziehungs_zeilen() -> void:
	GartenTheme.leere(_beziehung_liste)
	_beziehung_zeilen.clear()
	var suche: String = _beziehung_suche.text.to_lower().strip_edges()
	var gezeigt: int = 0
	var ausgelassen: int = 0
	for partner: PflanzeEintrag in datenbank.sortierte_eintraege():
		if not _akt_beziehungen.has(partner.id):
			continue
		var daten: Dictionary = _akt_beziehungen[partner.id]
		var gesetzt: bool = int(daten["art"]) != KEINE_BEZIEHUNG
		var gesucht: bool = not suche.is_empty() and partner.pflanzen_name.to_lower().contains(suche)
		if suche.is_empty() and not gesetzt:
			continue
		if not suche.is_empty() and not gesucht:
			continue
		if gezeigt >= MAX_BEZIEHUNGS_ZEILEN:
			ausgelassen += 1
			continue
		gezeigt += 1
		var karte: PanelContainer = PanelContainer.new()
		var zeile: HBoxContainer = HBoxContainer.new()
		zeile.add_theme_constant_override("separation", 8)
		karte.add_child(zeile)

		zeile.add_child(GartenTheme.mache_vorschaubild(26.0, partner.bild_pfad))
		var name_lbl: Label = GartenTheme.mache_label(partner.pflanzen_name, 13)
		name_lbl.custom_minimum_size = Vector2(120.0, 0.0)
		name_lbl.clip_text = true
		zeile.add_child(name_lbl)

		var auswahl: OptionButton = GartenTheme.mache_auswahl(BEZIEHUNG_AUSWAHL, int(daten["art"]) + 1, 12)
		auswahl.custom_minimum_size = Vector2(110.0, 0.0)
		auswahl.item_selected.connect(_on_beziehung_art.bind(partner.id))
		zeile.add_child(auswahl)

		var grund: LineEdit = GartenTheme.mache_eingabe(String(daten["grund"]), "Begründung (erscheint beim Hovern)", 12)
		grund.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grund.text_changed.connect(_on_beziehung_grund.bind(partner.id))
		zeile.add_child(grund)

		_beziehung_liste.add_child(karte)
		_beziehung_zeilen[partner.id] = karte
		_faerbe_zeile(partner.id)
	if gezeigt == 0:
		_beziehung_liste.add_child(GartenTheme.mache_hinweis(
			"Noch keine Beziehungen. Oben nach einer Pflanze suchen, um eine festzulegen." if suche.is_empty() else "Keine Pflanze gefunden."))
	if ausgelassen > 0:
		_beziehung_liste.add_child(GartenTheme.mache_hinweis("... und %d weitere. Suche genauer, um sie zu sehen." % ausgelassen))
	_aktualisiere_beziehungs_summe()


func _on_beziehung_art(index: int, partner_id: String) -> void:
	(_akt_beziehungen[partner_id] as Dictionary)["art"] = index - 1
	_faerbe_zeile(partner_id)
	_aktualisiere_beziehungs_summe()
	_zeige_status("Beziehung geändert – Speichern nicht vergessen", false)


func _on_beziehung_grund(text: String, partner_id: String) -> void:
	(_akt_beziehungen[partner_id] as Dictionary)["grund"] = text


func _faerbe_zeile(partner_id: String) -> void:
	var art: int = int((_akt_beziehungen[partner_id] as Dictionary)["art"])
	var farbe: Color = GartenTheme.rand_farbe()
	var deckkraft: float = 0.0
	if art != KEINE_BEZIEHUNG:
		var status: String = MischkulturService.status_von(art as PflanzenBeziehung.Art)
		farbe = GartenTheme.text_sekundaer() if status == MischkulturService.STATUS_NEUTRAL else GartenTheme.status_farbe(status)
		deckkraft = 0.14
	var karte: PanelContainer = _beziehung_zeilen[partner_id] as PanelContainer
	karte.add_theme_stylebox_override("panel", GartenTheme.box(Color(farbe, deckkraft), Color(farbe, 0.6), 6, 1, 8, 5))


func _aktualisiere_beziehungs_summe() -> void:
	var anzahl: Array[int] = [0, 0, 0]
	for daten: Variant in _akt_beziehungen.values():
		var art: int = int((daten as Dictionary)["art"])
		if art != KEINE_BEZIEHUNG:
			anzahl[art] += 1
	_beziehung_summe.text = "%d gut · %d neutral · %d schlecht" % [anzahl[0], anzahl[1], anzahl[2]]


# =====================================================================
#  AKTIONEN
# =====================================================================

func _file_dialog_oeffnen() -> void:
	_file_dialog.popup_centered_ratio(0.65)


func _on_bild_datei_gewaehlt(pfad: String) -> void:
	_aktueller_bild_pfad = GartenDatenbankService.importiere_bild(pfad)
	GartenDatenbankService.cache_leeren(_aktueller_bild_pfad)
	_aktualisiere_bild_vorschau()
	_zeige_status("Bild geladen – Speichern nicht vergessen", false)


func _on_bild_entfernen() -> void:
	_aktueller_bild_pfad = ""
	_aktualisiere_bild_vorschau()


func _on_speichern() -> void:
	if datenbank == null:
		return
	var p_name: String = _name_input.text.strip_edges()
	if p_name.is_empty():
		_zeige_status("Bitte einen Pflanzennamen eingeben!", true)
		_name_input.grab_focus()
		return
	if _temp_min_spin.value > _temp_max_spin.value:
		_zeige_status("Temperatur: \"von\" muss kleiner als \"bis\" sein.", true)
		return

	var e: PflanzeEintrag = datenbank.finde_nach_id(_ausgewaehlte_id)
	if e == null:
		e = PflanzeEintrag.new()
		e.id = _ausgewaehlte_id
	e.pflanzen_name = p_name
	e.familie = _familie_input.text.strip_edges()
	e.art = _art_auswahl.selected as PflanzenMerkmale.Art
	var merkmale: Array[String] = []
	for m_id: Variant in _merkmal_checks:
		if (_merkmal_checks[m_id] as CheckBox).button_pressed:
			merkmale.append(String(m_id))
	e.merkmale = merkmale
	e.bild_pfad = _aktueller_bild_pfad
	e.farbe = _farbe_picker.color
	e.wuchs_hoehe_cm = float(_hoehe_spin.value)
	e.wuchs_breite_cm = float(_breite_spin.value)
	e.wurzel_breite_cm = float(_wurzel_breite_spin.value)
	e.wurzel_tiefe_cm = float(_wurzel_tiefe_spin.value)
	e.keimrate = float(_keimrate_spin.value) / 100.0
	e.beschreibung = _beschreibung_input.text.strip_edges()
	e.wiki_link = _wiki_input.text.strip_edges()
	e.licht = _licht_auswahl.selected as PflanzeEintrag.Licht
	e.wasserbedarf = _wasser_auswahl.selected as PflanzeEintrag.Wasser
	e.naehrstoffbedarf = _naehrstoff_auswahl.selected as PflanzeEintrag.Naehrstoff
	e.temperatur_min = int(_temp_min_spin.value)
	e.temperatur_max = int(_temp_max_spin.value)
	e.frostempfindlich = _frost_check.button_pressed
	e.mehrjaehrig = _mehrjaehrig_check.button_pressed
	e.invasiv = _invasiv_auswahl.selected as PflanzeEintrag.Invasiv
	e.invasiv_grund = _invasiv_grund_input.text.strip_edges()
	# Nur eintragen, wenn vom geschätzten Wert abweichend geändert (sonst bleibt die Schätzung beweglich)
	if int(_winterhart_spin.value) != e.winterhaerte():
		e.winterhaerte_c = int(_winterhart_spin.value)
	e.vorzucht_monate = _lies_monate("vorzucht")
	e.aussaat_monate = _lies_monate("aussaat")
	e.ernte_monate = _lies_monate("ernte")
	e.bluete_monate = _lies_monate("bluete")
	# Erst die Pflanze, dann die Beziehungen (beide Seiten müssen in der Datenbank stehen)
	datenbank.aktualisiere_oder_hinzufuegen(e)
	_speichere_beziehungen(e.id)

	var fehler: Error = GartenDatenbankService.speichere_datenbank(datenbank)
	_ist_neu = false
	_loeschen_btn.disabled = false
	_duplizieren_btn.disabled = false
	_zeige_status(SaveManager.meldung(fehler), fehler != OK)
	_aktualisiere_liste()
	datenbank_geaendert.emit()


func _speichere_beziehungen(pflanze_id: String) -> void:
	for partner_id: Variant in _akt_beziehungen:
		var daten: Dictionary = _akt_beziehungen[partner_id]
		var art: int = int(daten["art"])
		if art == KEINE_BEZIEHUNG:
			datenbank.entferne_beziehung(pflanze_id, String(partner_id))
		else:
			datenbank.setze_beziehung(pflanze_id, String(partner_id), art as PflanzenBeziehung.Art, String(daten["grund"]).strip_edges())


func _on_duplizieren() -> void:
	if datenbank == null or _ist_neu:
		return
	var quelle: PflanzeEintrag = datenbank.finde_nach_id(_ausgewaehlte_id)
	if quelle == null:
		return
	var kopie: PflanzeEintrag = quelle.duplizieren_mit_id(GartenDatenbankService.generiere_id("pflanze"))
	kopie.pflanzen_name = quelle.pflanzen_name + " (Kopie)"
	datenbank.eintraege.append(kopie)
	datenbank.kopiere_beziehungen(quelle.id, kopie.id)
	var fehler: Error = GartenDatenbankService.speichere_datenbank(datenbank)
	_waehle_eintrag(kopie.id)
	_zeige_status("Pflanze dupliziert" if fehler == OK else SaveManager.meldung(fehler), fehler != OK)
	datenbank_geaendert.emit()


func _on_loeschen() -> void:
	if datenbank == null or _ist_neu:
		return
	if not datenbank.entferne_nach_id(_ausgewaehlte_id):
		return
	var fehler: Error = GartenDatenbankService.speichere_datenbank(datenbank)
	datenbank_geaendert.emit()
	if datenbank.eintraege.is_empty():
		_neue_pflanze_starten()
	else:
		_waehle_eintrag(datenbank.sortierte_eintraege()[0].id)
	_zeige_status("Pflanze und ihre Beziehungen gelöscht" if fehler == OK else SaveManager.meldung(fehler), fehler != OK)


## false = Pflanzen, true = Deko-Katalog
func _zeige_modus(deko: bool) -> void:
	_pflanzen_bereich.visible = not deko
	_deko_ansicht.visible = deko
	_titel_lbl.text = "Deko-Katalog" if deko else "Pflanzen-Datenbank"
	_untertitel_lbl.text = "Möbel, Spielgeräte, Wasser und Tierhilfen für den Garten." if deko \
		else "Alle Pflanzen mit Art, Merkmalen, Standort, Zeiten und Beziehungen. Alles im Garten liest von hier."
	for i: int in range(_modus_knoepfe.size()):
		GartenTheme.style_button(_modus_knoepfe[i], "werkzeug_aktiv" if (i == 1) == deko else "neutral", 6, 12, 7, 14)


func _zeige_status(text: String, ist_fehler: bool) -> void:
	_status_lbl.text = text
	GartenTheme.style_label(_status_lbl, 13, false, GartenTheme.AKZENT_GEFAHR if ist_fehler else GartenTheme.akzent())


## Esc schließt das Fenster – aber erst, wenn kein Auswahlmenü o. Ä. mehr offen ist (das schließt Esc zuerst).
func _unhandled_key_input(event: InputEvent) -> void:
	var taste: InputEventKey = event as InputEventKey
	if taste != null and taste.pressed and not taste.echo and taste.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_on_schliessen()


func _on_schliessen() -> void:
	geschlossen.emit()
	queue_free()
