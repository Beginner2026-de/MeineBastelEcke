class_name DekoKatalogAnsicht
extends HBoxContainer
## Teil des Datenbank-Dialogs: Deko-Katalog bearbeiten (links Liste, rechts Formular mit Vorschau).

signal datenbank_geaendert()

## Kategorie-Filter der Liste (-1 = alle), bleibt beim nächsten Öffnen erhalten.
static var _kategorie_filter: int = -1

var datenbank: PflanzenDatenbank = null

var _ausgewaehlte_id: String = ""
var _ist_neu: bool = false

var _suche_input: LineEdit
var _liste_vbox: VBoxContainer
var _name_input: LineEdit
var _kategorie_auswahl: OptionButton
var _stil_auswahl: OptionButton
var _farbe_picker: ColorPickerButton
var _breite_spin: SpinBox
var _tiefe_spin: SpinBox
var _hoehe_spin: SpinBox
var _beschreibung_input: TextEdit
var _vorschau: DekoVorschau
var _merkmal_checks: Dictionary = {}
var _loeschen_btn: Button
var _duplizieren_btn: Button
var _status_lbl: Label


func _ready() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 18)
	add_child(_baue_liste())
	add_child(VSeparator.new())
	add_child(_baue_formular())
	_aktualisiere_liste()
	var alle: Array[DekoEintrag] = datenbank.sortierte_deko() if datenbank != null else ([] as Array[DekoEintrag])
	if alle.is_empty():
		_neu_starten()
	else:
		_waehle(alle[0].id)


# =====================================================================
#  AUFBAU
# =====================================================================

func _baue_liste() -> VBoxContainer:
	var spalte: VBoxContainer = VBoxContainer.new()
	spalte.custom_minimum_size = Vector2(290.0, 0.0)
	spalte.add_theme_constant_override("separation", 10)

	var neu: Button = GartenTheme.mache_button("+ Neues Deko-Objekt", "primaer", 14)
	neu.pressed.connect(_neu_starten)
	spalte.add_child(neu)

	_suche_input = GartenTheme.mache_eingabe("", "Deko suchen...")
	_suche_input.clear_button_enabled = true
	_suche_input.text_changed.connect(_aktualisiere_liste.unbind(1))
	spalte.add_child(_suche_input)

	var kategorien: Array[String] = ["Alle Kategorien"]
	kategorien.append_array(DekoEintrag.KATEGORIE_TEXT)
	var filter: OptionButton = GartenTheme.mache_auswahl(kategorien, _kategorie_filter + 1)
	filter.item_selected.connect(_on_kategorie_filter)
	spalte.add_child(filter)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	spalte.add_child(scroll)
	_liste_vbox = VBoxContainer.new()
	_liste_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_liste_vbox.add_theme_constant_override("separation", 6)
	scroll.add_child(_liste_vbox)
	return spalte


func _baue_formular() -> VBoxContainer:
	var rechts: VBoxContainer = VBoxContainer.new()
	rechts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rechts.add_theme_constant_override("separation", 12)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rechts.add_child(scroll)
	var inhalt: VBoxContainer = VBoxContainer.new()
	inhalt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inhalt.add_theme_constant_override("separation", 10)
	scroll.add_child(inhalt)

	var oben: HBoxContainer = HBoxContainer.new()
	oben.add_theme_constant_override("separation", 16)
	inhalt.add_child(oben)

	var bild_box: PanelContainer = PanelContainer.new()
	bild_box.custom_minimum_size = Vector2(150.0, 150.0)
	bild_box.add_theme_stylebox_override("panel", GartenTheme.box(GartenTheme.canvas_bg(), GartenTheme.rand_farbe(), 8, 1, 8, 8))
	_vorschau = DekoVorschau.new()
	_vorschau.custom_minimum_size = Vector2(132.0, 132.0)
	bild_box.add_child(_vorschau)
	oben.add_child(bild_box)

	var felder: VBoxContainer = VBoxContainer.new()
	felder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	felder.add_theme_constant_override("separation", 10)
	oben.add_child(felder)

	_name_input = GartenTheme.mache_eingabe("", "z. B. Gartenstuhl")
	_name_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_feld(felder, "Name", _name_input)

	# Bricht in die nächste Zeile um, wenn das Fenster schmal ist (Handy)
	var zeile: HFlowContainer = HFlowContainer.new()
	zeile.add_theme_constant_override("h_separation", 12)
	zeile.add_theme_constant_override("v_separation", 10)
	felder.add_child(zeile)
	_kategorie_auswahl = GartenTheme.mache_auswahl(DekoEintrag.KATEGORIE_TEXT, 0)
	_feld(zeile, "Kategorie", _kategorie_auswahl)
	var stil_texte: Array[String] = []
	for s: String in DekoEintrag.STILE:
		stil_texte.append(DekoEintrag.stil_text(s))
	_stil_auswahl = GartenTheme.mache_auswahl(stil_texte, 0)
	_stil_auswahl.item_selected.connect(_aktualisiere_vorschau.unbind(1))
	_feld(zeile, "Aussehen (von oben)", _stil_auswahl)
	_farbe_picker = ColorPickerButton.new()
	_farbe_picker.custom_minimum_size = Vector2(110.0, 34.0)
	_farbe_picker.tooltip_text = "Farbe der Deko wählen"
	_farbe_picker.accessibility_name = _farbe_picker.tooltip_text
	_farbe_picker.edit_alpha = false
	_farbe_picker.color_changed.connect(_aktualisiere_vorschau.unbind(1))
	_feld(zeile, "Farbe", _farbe_picker)

	var masse: HBoxContainer = HBoxContainer.new()
	masse.add_theme_constant_override("separation", 12)
	inhalt.add_child(masse)
	_breite_spin = GartenTheme.mache_cm_spin(60.0, 5.0, 2000.0, 5.0)
	_breite_spin.value_changed.connect(_aktualisiere_vorschau.unbind(1))
	_feld(masse, "Breite", _breite_spin)
	_tiefe_spin = GartenTheme.mache_cm_spin(60.0, 5.0, 2000.0, 5.0)
	_tiefe_spin.value_changed.connect(_aktualisiere_vorschau.unbind(1))
	_feld(masse, "Tiefe", _tiefe_spin)
	_hoehe_spin = GartenTheme.mache_cm_spin(80.0, 0.0, 1000.0, 5.0)
	_feld(masse, "Höhe", _hoehe_spin)
	inhalt.add_child(GartenTheme.mache_hinweis("Breite und Tiefe sind die Größe beim Platzieren mit einem Klick. Im Plan kannst du sie danach frei ändern."))

	inhalt.add_child(GartenTheme.mache_sektion_titel("Beschreibung"))
	_beschreibung_input = TextEdit.new()
	_beschreibung_input.custom_minimum_size = Vector2(0.0, 80.0)
	_beschreibung_input.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	GartenTheme.style_input(_beschreibung_input, 10, 8, 13)
	inhalt.add_child(_beschreibung_input)

	inhalt.add_child(GartenTheme.mache_sektion_titel("Hilft diesen Tieren / passt zu"))
	var raster: GridContainer = GartenTheme.mache_raster(2)
	inhalt.add_child(raster)
	_merkmal_checks.clear()
	for m: Dictionary in PflanzenMerkmale.MERKMALE:
		var check: CheckBox = GartenTheme.mache_checkbox(String(m["text"]))
		check.tooltip_text = String(m["info"])
		check.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		raster.add_child(check)
		_merkmal_checks[String(m["id"])] = check

	var leiste: HBoxContainer = HBoxContainer.new()
	leiste.add_theme_constant_override("separation", 10)
	rechts.add_child(leiste)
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
	return rechts


func _feld(zeile: Container, titel: String, feld: Control) -> void:
	var spalte: VBoxContainer = VBoxContainer.new()
	spalte.add_theme_constant_override("separation", 4)
	if zeile is HBoxContainer and feld is SpinBox:
		spalte.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spalte.add_child(GartenTheme.mache_sektion_titel(titel))
	spalte.add_child(feld)
	zeile.add_child(spalte)


# =====================================================================
#  LISTE
# =====================================================================

func _on_kategorie_filter(index: int) -> void:
	_kategorie_filter = index - 1
	_aktualisiere_liste()


func _aktualisiere_liste() -> void:
	GartenTheme.leere(_liste_vbox)
	if datenbank == null:
		return
	var suche: String = _suche_input.text.to_lower().strip_edges()
	var letzte_kategorie: int = -1
	for d: DekoEintrag in datenbank.sortierte_deko():
		if _kategorie_filter >= 0 and d.kategorie != _kategorie_filter:
			continue
		if not suche.is_empty() and not d.deko_name.to_lower().contains(suche) and not d.stil_text(d.stil).to_lower().contains(suche):
			continue
		if d.kategorie != letzte_kategorie:
			letzte_kategorie = d.kategorie
			_liste_vbox.add_child(GartenTheme.mache_sektion_titel(d.kategorie_text(d.kategorie)))
		var knopf: Button = GartenTheme.mache_listen_button(DekoVorschau.erstelle(d, 36.0), d.deko_name, d.masse_text(),
			not _ist_neu and d.id == _ausgewaehlte_id)
		knopf.tooltip_text = d.beschreibung
		knopf.pressed.connect(_waehle.bind(d.id))
		_liste_vbox.add_child(knopf)
	if _liste_vbox.get_child_count() == 0:
		_liste_vbox.add_child(GartenTheme.mache_hinweis("Nichts gefunden."))


# =====================================================================
#  FORMULAR
# =====================================================================

func _waehle(deko_id: String) -> void:
	var d: DekoEintrag = datenbank.finde_deko(deko_id) if datenbank != null else null
	if d == null:
		return
	_ist_neu = false
	_ausgewaehlte_id = d.id
	_fuelle(d)
	_zeige_status("", false)
	_aktualisiere_liste()


func _neu_starten() -> void:
	_ist_neu = true
	_ausgewaehlte_id = GartenDatenbankService.generiere_id("deko")
	var leer: DekoEintrag = DekoEintrag.new()
	if _kategorie_filter >= 0:
		leer.kategorie = _kategorie_filter as DekoEintrag.Kategorie
	_fuelle(leer)
	_zeige_status("Neues Deko-Objekt – Daten eingeben & speichern", false)
	_name_input.grab_focus.call_deferred()
	if _liste_vbox != null:
		_aktualisiere_liste()


func _fuelle(d: DekoEintrag) -> void:
	_name_input.text = d.deko_name
	_kategorie_auswahl.selected = d.kategorie
	_stil_auswahl.selected = maxi(DekoEintrag.STILE.find(d.stil), 0)
	_farbe_picker.color = d.farbe
	_breite_spin.set_value_no_signal(d.breite_cm)
	_tiefe_spin.set_value_no_signal(d.tiefe_cm)
	_hoehe_spin.set_value_no_signal(d.hoehe_cm)
	_beschreibung_input.text = d.beschreibung
	for m_id: Variant in _merkmal_checks:
		(_merkmal_checks[m_id] as CheckBox).button_pressed = d.merkmale.has(String(m_id))
	_loeschen_btn.disabled = _ist_neu
	_duplizieren_btn.disabled = _ist_neu
	_aktualisiere_vorschau()


func _aktualisiere_vorschau() -> void:
	_vorschau.setze(DekoEintrag.STILE[maxi(_stil_auswahl.selected, 0)], _farbe_picker.color,
		Vector2(float(_breite_spin.value), float(_tiefe_spin.value)))


func _on_speichern() -> void:
	if datenbank == null:
		return
	var d_name: String = _name_input.text.strip_edges()
	if d_name.is_empty():
		_zeige_status("Bitte einen Namen eingeben!", true)
		_name_input.grab_focus()
		return
	var d: DekoEintrag = datenbank.finde_deko(_ausgewaehlte_id)
	if d == null:
		d = DekoEintrag.new()
		d.id = _ausgewaehlte_id
	d.deko_name = d_name
	d.kategorie = _kategorie_auswahl.selected as DekoEintrag.Kategorie
	d.stil = DekoEintrag.STILE[maxi(_stil_auswahl.selected, 0)]
	d.farbe = _farbe_picker.color
	d.breite_cm = float(_breite_spin.value)
	d.tiefe_cm = float(_tiefe_spin.value)
	d.hoehe_cm = float(_hoehe_spin.value)
	d.beschreibung = _beschreibung_input.text.strip_edges()
	var merkmale: Array[String] = []
	for m_id: Variant in _merkmal_checks:
		if (_merkmal_checks[m_id] as CheckBox).button_pressed:
			merkmale.append(String(m_id))
	d.merkmale = merkmale
	datenbank.aktualisiere_oder_hinzufuegen_deko(d)
	var fehler: Error = GartenDatenbankService.speichere_datenbank(datenbank)
	_ist_neu = false
	_loeschen_btn.disabled = false
	_duplizieren_btn.disabled = false
	_zeige_status(SaveManager.meldung(fehler), fehler != OK)
	_aktualisiere_liste()
	datenbank_geaendert.emit()


func _on_duplizieren() -> void:
	if datenbank == null or _ist_neu:
		return
	var quelle: DekoEintrag = datenbank.finde_deko(_ausgewaehlte_id)
	if quelle == null:
		return
	var kopie: DekoEintrag = quelle.duplizieren_mit_id(GartenDatenbankService.generiere_id("deko"))
	kopie.deko_name = quelle.deko_name + " (Kopie)"
	datenbank.deko_eintraege.append(kopie)
	var fehler: Error = GartenDatenbankService.speichere_datenbank(datenbank)
	_waehle(kopie.id)
	_zeige_status("Deko-Objekt dupliziert" if fehler == OK else SaveManager.meldung(fehler), fehler != OK)
	datenbank_geaendert.emit()


func _on_loeschen() -> void:
	if datenbank == null or _ist_neu:
		return
	if not datenbank.entferne_deko(_ausgewaehlte_id):
		return
	var fehler: Error = GartenDatenbankService.speichere_datenbank(datenbank)
	datenbank_geaendert.emit()
	var alle: Array[DekoEintrag] = datenbank.sortierte_deko()
	if alle.is_empty():
		_neu_starten()
	else:
		_waehle(alle[0].id)
	_zeige_status("Deko-Objekt gelöscht (im Plan bleiben vorhandene Objekte stehen)" if fehler == OK else SaveManager.meldung(fehler), fehler != OK)


func _zeige_status(text: String, ist_fehler: bool) -> void:
	_status_lbl.text = text
	GartenTheme.style_label(_status_lbl, 13, false, GartenTheme.AKZENT_GEFAHR if ist_fehler else GartenTheme.akzent())
