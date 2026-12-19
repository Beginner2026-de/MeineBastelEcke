class_name PflanzenDbDialog
extends ColorRect
## Dialog zum Bearbeiten der Pflanzen-Datenbank (links Liste, rechts Reiter mit allen Feldern).
## Gespeichert wird über GartenDatenbankService -> SaveManager.

signal datenbank_geaendert()
signal geschlossen()

var datenbank: PflanzenDatenbank = null
var _ausgewaehlte_id: String = ""
var _ist_neu: bool = false
var _aktueller_bild_pfad: String = ""
var _akt_gute: Array[Dictionary] = []
var _akt_schlechte: Array[Dictionary] = []

var _suche_input: LineEdit
var _liste_vbox: VBoxContainer
var _status_lbl: Label

var _bild_preview: TextureRect
var _bild_pfad_lbl: Label
var _name_input: LineEdit
var _farbe_picker: ColorPickerButton
var _abstand_spin: SpinBox
var _beschreibung_input: TextEdit
var _vorzucht_input: LineEdit
var _aussaat_input: LineEdit
var _ernte_input: LineEdit
var _kalender_bar: JahresKalenderBar

var _sonne_input: LineEdit
var _wasser_input: LineEdit
var _temperatur_input: LineEdit

var _gute_vbox: VBoxContainer
var _schlechte_vbox: VBoxContainer
var _nachbar_name_input: LineEdit
var _nachbar_grund_input: LineEdit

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
		_waehle_eintrag(datenbank.eintraege[0].id)
	else:
		_neue_pflanze_starten()


func oeffne_mit_pflanze(pflanze_id: String) -> void:
	_aktualisiere_liste()
	if not pflanze_id.is_empty() and datenbank != null and datenbank.finde_nach_id(pflanze_id) != null:
		_waehle_eintrag(pflanze_id)
	elif datenbank != null and not datenbank.eintraege.is_empty():
		_waehle_eintrag(datenbank.eintraege[0].id)


func _baue_ui() -> void:
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var modal: PanelContainer = PanelContainer.new()
	modal.custom_minimum_size = Vector2(1080.0, 690.0)
	modal.add_theme_stylebox_override("panel", GartenTheme.schatten_box(GartenTheme.panel_farbe(), GartenTheme.rand_farbe(), 10, 28, 0, 0))
	center.add_child(modal)

	var root_vbox: VBoxContainer = VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 0)
	modal.add_child(root_vbox)

	# --- Kopfbereich ---
	var header: PanelContainer = PanelContainer.new()
	header.add_theme_stylebox_override("panel", GartenTheme.box(GartenTheme.karte_farbe(), GartenTheme.rand_farbe(), 8, 0, 22, 14))
	root_vbox.add_child(header)

	var h_hbox: HBoxContainer = HBoxContainer.new()
	h_hbox.add_theme_constant_override("separation", 12)
	header.add_child(h_hbox)

	var titel_vbox: VBoxContainer = VBoxContainer.new()
	titel_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titel_vbox.add_theme_constant_override("separation", 2)
	h_hbox.add_child(titel_vbox)

	var titel: Label = Label.new()
	titel.text = "Pflanzen-Datenbank"
	GartenTheme.style_label(titel, 21, false)
	titel_vbox.add_child(titel)

	var untertitel: Label = Label.new()
	untertitel.text = "Pflege Bilder, Standort (Sonne/Wasser/Temperatur), Zeiten & Mischkulturen (Godot .tres)."
	GartenTheme.style_label(untertitel, 12, true)
	titel_vbox.add_child(untertitel)

	var schliessen_btn: Button = Button.new()
	schliessen_btn.text = "Schließen"
	GartenTheme.style_button(schliessen_btn, "neutral", 6, 16, 8, 14)
	schliessen_btn.pressed.connect(_on_schliessen)
	h_hbox.add_child(schliessen_btn)

	# --- Hauptinhalt ---
	var body_margin: MarginContainer = MarginContainer.new()
	body_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_margin.add_theme_constant_override("margin_left", 18)
	body_margin.add_theme_constant_override("margin_right", 18)
	body_margin.add_theme_constant_override("margin_top", 16)
	body_margin.add_theme_constant_override("margin_bottom", 16)
	root_vbox.add_child(body_margin)

	var split: HBoxContainer = HBoxContainer.new()
	split.add_theme_constant_override("separation", 18)
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_margin.add_child(split)

	# Linke Spalte: Suche + Pflanzenliste
	var left_vbox: VBoxContainer = VBoxContainer.new()
	left_vbox.custom_minimum_size = Vector2(310.0, 0.0)
	left_vbox.add_theme_constant_override("separation", 10)
	split.add_child(left_vbox)

	var neu_btn: Button = Button.new()
	neu_btn.text = "+ Neue Pflanze anlegen"
	GartenTheme.style_button(neu_btn, "primaer", 6, 14, 9, 14)
	neu_btn.pressed.connect(_neue_pflanze_starten)
	left_vbox.add_child(neu_btn)

	_suche_input = LineEdit.new()
	_suche_input.placeholder_text = "Pflanze suchen..."
	_suche_input.clear_button_enabled = true
	GartenTheme.style_input(_suche_input, 10, 7, 14)
	_suche_input.text_changed.connect(_aktualisiere_liste.unbind(1))
	left_vbox.add_child(_suche_input)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left_vbox.add_child(scroll)

	_liste_vbox = VBoxContainer.new()
	_liste_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_liste_vbox.add_theme_constant_override("separation", 8)
	scroll.add_child(_liste_vbox)

	split.add_child(VSeparator.new())

	# Rechte Spalte: Tabs + Aktionsleiste
	var right_outer: VBoxContainer = VBoxContainer.new()
	right_outer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_outer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_outer.add_theme_constant_override("separation", 12)
	split.add_child(right_outer)

	var tabs: TabContainer = TabContainer.new()
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	GartenTheme.style_tabs(tabs, 13, 14, 8, 14)
	right_outer.add_child(tabs)

	# --- TAB 1: Allgemein ---
	var tab_allg_scroll: ScrollContainer = ScrollContainer.new()
	tab_allg_scroll.name = "Allgemein"
	tab_allg_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tabs.add_child(tab_allg_scroll)

	var tab_allg: VBoxContainer = VBoxContainer.new()
	tab_allg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_allg.add_theme_constant_override("separation", 12)
	tab_allg_scroll.add_child(tab_allg)

	var top_row: HBoxContainer = HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 16)
	tab_allg.add_child(top_row)

	var bild_box: PanelContainer = PanelContainer.new()
	bild_box.custom_minimum_size = Vector2(138.0, 138.0)
	bild_box.add_theme_stylebox_override("panel", GartenTheme.box(GartenTheme.karte_farbe(), GartenTheme.rand_farbe(), 8, 1, 8, 8))
	top_row.add_child(bild_box)

	_bild_preview = TextureRect.new()
	_bild_preview.custom_minimum_size = Vector2(120.0, 120.0)
	_bild_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bild_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_bild_preview.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	bild_box.add_child(_bild_preview)

	var meta_vbox: VBoxContainer = VBoxContainer.new()
	meta_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta_vbox.add_theme_constant_override("separation", 8)
	top_row.add_child(meta_vbox)

	meta_vbox.add_child(GartenTheme.mache_sektion_titel("Name der Pflanze"))
	_name_input = LineEdit.new()
	_name_input.placeholder_text = "z. B. Tomate, Zucchini, Lavendel..."
	GartenTheme.style_input(_name_input, 10, 8, 16)
	meta_vbox.add_child(_name_input)

	var bild_btns: HBoxContainer = HBoxContainer.new()
	bild_btns.add_theme_constant_override("separation", 8)
	meta_vbox.add_child(bild_btns)

	var bild_waehlen_btn: Button = Button.new()
	bild_waehlen_btn.text = "Bild wählen..."
	GartenTheme.style_button(bild_waehlen_btn, "neutral", 6, 12, 6, 13)
	bild_waehlen_btn.pressed.connect(_on_bild_waehlen)
	bild_btns.add_child(bild_waehlen_btn)

	var bild_entfernen_btn: Button = Button.new()
	bild_entfernen_btn.text = "Entfernen"
	GartenTheme.style_button(bild_entfernen_btn, "ghost", 6, 10, 6, 13)
	bild_entfernen_btn.pressed.connect(_on_bild_entfernen)
	bild_btns.add_child(bild_entfernen_btn)

	_bild_pfad_lbl = Label.new()
	_bild_pfad_lbl.text = "Kein Bild ausgewählt"
	_bild_pfad_lbl.clip_text = true
	GartenTheme.style_label(_bild_pfad_lbl, 11, true)
	meta_vbox.add_child(_bild_pfad_lbl)

	var opt_row: HBoxContainer = HBoxContainer.new()
	opt_row.add_theme_constant_override("separation", 16)
	tab_allg.add_child(opt_row)

	var farbe_col: VBoxContainer = VBoxContainer.new()
	farbe_col.add_theme_constant_override("separation", 4)
	opt_row.add_child(farbe_col)
	farbe_col.add_child(GartenTheme.mache_sektion_titel("Akzentfarbe"))
	_farbe_picker = ColorPickerButton.new()
	_farbe_picker.custom_minimum_size = Vector2(120.0, 34.0)
	_farbe_picker.edit_alpha = false
	_farbe_picker.color = GartenTheme.akzent()
	farbe_col.add_child(_farbe_picker)

	var abstand_col: VBoxContainer = VBoxContainer.new()
	abstand_col.add_theme_constant_override("separation", 4)
	opt_row.add_child(abstand_col)
	abstand_col.add_child(GartenTheme.mache_sektion_titel("Pflanzabstand (cm)"))
	_abstand_spin = SpinBox.new()
	_abstand_spin.min_value = 5.0
	_abstand_spin.max_value = 250.0
	_abstand_spin.step = 5.0
	_abstand_spin.value = 30.0
	_abstand_spin.suffix = " cm"
	_abstand_spin.custom_minimum_size = Vector2(150.0, 34.0)
	abstand_col.add_child(_abstand_spin)

	tab_allg.add_child(GartenTheme.mache_sektion_titel("Beschreibung & Pflegehinweise"))
	_beschreibung_input = TextEdit.new()
	_beschreibung_input.custom_minimum_size = Vector2(0.0, 82.0)
	_beschreibung_input.placeholder_text = "Boden, Pflege, Besonderheiten..."
	_beschreibung_input.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	GartenTheme.style_input(_beschreibung_input, 10, 8, 14)
	tab_allg.add_child(_beschreibung_input)

	tab_allg.add_child(GartenTheme.mache_sektion_titel("Zeitpunkte (z. B. Februar – März)"))
	var zeiten_grid: GridContainer = GridContainer.new()
	zeiten_grid.columns = 3
	zeiten_grid.add_theme_constant_override("h_separation", 10)
	zeiten_grid.add_theme_constant_override("v_separation", 6)
	tab_allg.add_child(zeiten_grid)

	zeiten_grid.add_child(GartenTheme.mache_punkt_label("Vorzucht", GartenTheme.AKZENT_VORZUCHT))
	zeiten_grid.add_child(GartenTheme.mache_punkt_label("Aussaat", GartenTheme.AKZENT_AUSSAAT))
	zeiten_grid.add_child(GartenTheme.mache_punkt_label("Ernte", GartenTheme.AKZENT_ERNTE))

	_vorzucht_input = LineEdit.new()
	_vorzucht_input.placeholder_text = "z. B. Feb – März"
	_vorzucht_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	GartenTheme.style_input(_vorzucht_input, 10, 7, 14)
	_vorzucht_input.text_changed.connect(_aktualisiere_kalender_vorschau.unbind(1))
	zeiten_grid.add_child(_vorzucht_input)

	_aussaat_input = LineEdit.new()
	_aussaat_input.placeholder_text = "z. B. April – Mai"
	_aussaat_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	GartenTheme.style_input(_aussaat_input, 10, 7, 14)
	_aussaat_input.text_changed.connect(_aktualisiere_kalender_vorschau.unbind(1))
	zeiten_grid.add_child(_aussaat_input)

	_ernte_input = LineEdit.new()
	_ernte_input.placeholder_text = "z. B. Juli – Okt"
	_ernte_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	GartenTheme.style_input(_ernte_input, 10, 7, 14)
	_ernte_input.text_changed.connect(_aktualisiere_kalender_vorschau.unbind(1))
	zeiten_grid.add_child(_ernte_input)

	var kal_card: PanelContainer = PanelContainer.new()
	kal_card.add_theme_stylebox_override("panel", GartenTheme.box(GartenTheme.karte_farbe(), GartenTheme.rand_farbe(), 8, 1, 12, 10))
	tab_allg.add_child(kal_card)
	var kal_vbox: VBoxContainer = VBoxContainer.new()
	kal_vbox.add_theme_constant_override("separation", 6)
	kal_card.add_child(kal_vbox)
	var kal_head: HBoxContainer = HBoxContainer.new()
	kal_head.add_theme_constant_override("separation", 12)
	kal_vbox.add_child(kal_head)
	kal_head.add_child(GartenTheme.mache_sektion_titel("Jahreskalender-Vorschau"))
	kal_head.add_child(GartenTheme.mache_badge("Vorzucht", GartenTheme.AKZENT_VORZUCHT))
	kal_head.add_child(GartenTheme.mache_badge("Aussaat", GartenTheme.AKZENT_AUSSAAT))
	kal_head.add_child(GartenTheme.mache_badge("Ernte", GartenTheme.AKZENT_ERNTE))
	_kalender_bar = JahresKalenderBar.new()
	kal_vbox.add_child(_kalender_bar)

	# --- TAB 2: Standort & Klima ---
	var tab_klima: VBoxContainer = VBoxContainer.new()
	tab_klima.name = "Standort & Klima"
	tab_klima.add_theme_constant_override("separation", 14)
	tabs.add_child(tab_klima)

	var k_info: Label = Label.new()
	k_info.text = "Diese Angaben erscheinen im Beet-Steckbrief und als Hover-Tooltip bei den Mischkultur-Vorschlägen."
	k_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	GartenTheme.style_label(k_info, 13, true)
	tab_klima.add_child(k_info)

	tab_klima.add_child(GartenTheme.mache_punkt_label("Sonnenlicht / Standort", GartenTheme.AKZENT_AUSSAAT))
	_sonne_input = LineEdit.new()
	_sonne_input.placeholder_text = "z. B. Vollsonnig (6–8 Std.), Sonnig bis halbschattig"
	GartenTheme.style_input(_sonne_input, 12, 9, 15)
	tab_klima.add_child(_sonne_input)

	tab_klima.add_child(GartenTheme.mache_punkt_label("Wasserbedarf", Color("#38bdf8")))
	_wasser_input = LineEdit.new()
	_wasser_input.placeholder_text = "z. B. Hoch & regelmäßig, Mittel, Gering (keine Staunässe)"
	GartenTheme.style_input(_wasser_input, 12, 9, 15)
	tab_klima.add_child(_wasser_input)

	tab_klima.add_child(GartenTheme.mache_punkt_label("Temperatur / Klima", Color("#ef7d57")))
	_temperatur_input = LineEdit.new()
	_temperatur_input.placeholder_text = "z. B. 20–25 °C (frostempfindlich), 10–20 °C (robust)"
	GartenTheme.style_input(_temperatur_input, 12, 9, 15)
	tab_klima.add_child(_temperatur_input)

	# --- TAB 3: Mischkultur ---
	var tab_misch_scroll: ScrollContainer = ScrollContainer.new()
	tab_misch_scroll.name = "Mischkultur"
	tab_misch_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tabs.add_child(tab_misch_scroll)

	var tab_misch: VBoxContainer = VBoxContainer.new()
	tab_misch.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_misch.add_theme_constant_override("separation", 12)
	tab_misch_scroll.add_child(tab_misch)

	var m_hint: Label = Label.new()
	m_hint.text = "Füge gute und schlechte Nachbarn mit kurzer Begründung hinzu. Fahre über einen Namen für den Tooltip."
	m_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	GartenTheme.style_label(m_hint, 12, true)
	tab_misch.add_child(m_hint)

	# Hinzufügen-Zeile
	var add_card: PanelContainer = PanelContainer.new()
	add_card.add_theme_stylebox_override("panel", GartenTheme.box(GartenTheme.karte_farbe(), GartenTheme.rand_farbe(), 8, 1, 12, 10))
	tab_misch.add_child(add_card)

	var add_vb: VBoxContainer = VBoxContainer.new()
	add_vb.add_theme_constant_override("separation", 8)
	add_card.add_child(add_vb)

	var add_hb: HBoxContainer = HBoxContainer.new()
	add_hb.add_theme_constant_override("separation", 8)
	add_vb.add_child(add_hb)

	_nachbar_name_input = LineEdit.new()
	_nachbar_name_input.placeholder_text = "Pflanzenname (z. B. Basilikum, Fenchel)"
	_nachbar_name_input.custom_minimum_size = Vector2(220.0, 0.0)
	GartenTheme.style_input(_nachbar_name_input, 10, 6, 13)
	add_hb.add_child(_nachbar_name_input)

	_nachbar_grund_input = LineEdit.new()
	_nachbar_grund_input.placeholder_text = "Begründung (erscheint beim Hovern)"
	_nachbar_grund_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	GartenTheme.style_input(_nachbar_grund_input, 10, 6, 13)
	add_hb.add_child(_nachbar_grund_input)

	var add_btns: HBoxContainer = HBoxContainer.new()
	add_btns.add_theme_constant_override("separation", 8)
	add_vb.add_child(add_btns)

	var add_gut_btn: Button = Button.new()
	add_gut_btn.text = "+ Guter Nachbar"
	GartenTheme.style_button(add_gut_btn, "werkzeug_aktiv", 6, 12, 5, 12)
	add_gut_btn.pressed.connect(_nachbar_hinzufuegen.bind(true))
	add_btns.add_child(add_gut_btn)

	var add_schl_btn: Button = Button.new()
	add_schl_btn.text = "+ Schlechter Nachbar"
	GartenTheme.style_button(add_schl_btn, "gefahr", 6, 12, 5, 12)
	add_schl_btn.pressed.connect(_nachbar_hinzufuegen.bind(false))
	add_btns.add_child(add_schl_btn)

	# Listen nebeneinander
	var cols: HBoxContainer = HBoxContainer.new()
	cols.add_theme_constant_override("separation", 14)
	tab_misch.add_child(cols)

	var g_col: VBoxContainer = VBoxContainer.new()
	g_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g_col.add_theme_constant_override("separation", 6)
	cols.add_child(g_col)
	g_col.add_child(GartenTheme.mache_punkt_label("Gute Nachbarn", GartenTheme.AKZENT_ERNTE))
	_gute_vbox = VBoxContainer.new()
	_gute_vbox.add_theme_constant_override("separation", 5)
	g_col.add_child(_gute_vbox)

	var s_col: VBoxContainer = VBoxContainer.new()
	s_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s_col.add_theme_constant_override("separation", 6)
	cols.add_child(s_col)
	s_col.add_child(GartenTheme.mache_punkt_label("Schlechte Nachbarn", GartenTheme.AKZENT_GEFAHR))
	_schlechte_vbox = VBoxContainer.new()
	_schlechte_vbox.add_theme_constant_override("separation", 5)
	s_col.add_child(_schlechte_vbox)

	# --- Aktionsleiste unten ---
	var btn_bar: HBoxContainer = HBoxContainer.new()
	btn_bar.add_theme_constant_override("separation", 10)
	right_outer.add_child(btn_bar)

	var speichern_btn: Button = Button.new()
	speichern_btn.text = "Änderungen speichern"
	GartenTheme.style_button(speichern_btn, "primaer", 6, 18, 9, 14)
	speichern_btn.pressed.connect(_on_speichern)
	btn_bar.add_child(speichern_btn)

	_duplizieren_btn = Button.new()
	_duplizieren_btn.text = "Duplizieren"
	GartenTheme.style_button(_duplizieren_btn, "neutral", 6, 14, 9, 14)
	_duplizieren_btn.pressed.connect(_on_duplizieren)
	btn_bar.add_child(_duplizieren_btn)

	_loeschen_btn = Button.new()
	_loeschen_btn.text = "Löschen"
	GartenTheme.style_button(_loeschen_btn, "gefahr", 6, 14, 9, 14)
	_loeschen_btn.pressed.connect(_on_loeschen)
	btn_bar.add_child(_loeschen_btn)

	_status_lbl = Label.new()
	_status_lbl.text = ""
	_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	GartenTheme.style_label(_status_lbl, 13, false, GartenTheme.akzent())
	btn_bar.add_child(_status_lbl)

	# FileDialog für Pflanzenbilder
	_file_dialog = FileDialog.new()
	_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_file_dialog.title = "Pflanzenbild auswählen"
	_file_dialog.filters = PackedStringArray(["*.png, *.jpg, *.jpeg, *.webp, *.svg ; Bilddateien"])
	_file_dialog.file_selected.connect(_on_bild_datei_gewaehlt)
	add_child(_file_dialog)


func _aktualisiere_liste() -> void:
	for child: Node in _liste_vbox.get_children():
		child.queue_free()
	if datenbank == null:
		return

	var filter: String = _suche_input.text.to_lower().strip_edges() if _suche_input != null else ""
	for eintrag: PflanzeEintrag in datenbank.eintraege:
		if eintrag == null:
			continue
		if not filter.is_empty():
			var in_name: bool = eintrag.pflanzen_name.to_lower().contains(filter)
			var in_desc: bool = eintrag.beschreibung.to_lower().contains(filter)
			if not in_name and not in_desc:
				continue

		var aktiv: bool = (not _ist_neu and eintrag.id == _ausgewaehlte_id)
		var akz: Color = GartenTheme.akzent()
		var bg: Color = Color(akz.r, akz.g, akz.b, 0.16) if aktiv else GartenTheme.karte_farbe()
		var border: Color = akz if aktiv else GartenTheme.rand_farbe()
		var card: PanelContainer = PanelContainer.new()
		card.add_theme_stylebox_override("panel", GartenTheme.box(bg, border, 8, 1, 10, 8))
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.tooltip_text = MischkulturService.mache_tooltip_fuer_pflanze(eintrag)

		card.gui_input.connect(_on_karte_eingabe.bind(eintrag.id))

		var hb: HBoxContainer = HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(hb)

		var thumb: TextureRect = TextureRect.new()
		thumb.custom_minimum_size = Vector2(44.0, 44.0)
		thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		thumb.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		thumb.texture = GartenDatenbankService.lade_textur(eintrag.bild_pfad)
		hb.add_child(thumb)

		var vb: VBoxContainer = VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.add_theme_constant_override("separation", 3)
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(vb)

		var name_lbl: Label = Label.new()
		name_lbl.text = eintrag.pflanzen_name if not eintrag.pflanzen_name.is_empty() else "Unbenannt"
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		GartenTheme.style_label(name_lbl, 14, false)
		vb.add_child(name_lbl)

		var mini_kal: JahresKalenderBar = JahresKalenderBar.new()
		mini_kal.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mini_kal.setze_zeitraeume(eintrag.vorzucht_zeitpunkt, eintrag.aussaat_zeitpunkt, eintrag.ernte_zeitpunkt, true)
		vb.add_child(mini_kal)

		_liste_vbox.add_child(card)


func _on_karte_eingabe(ereignis: InputEvent, pflanze_id: String) -> void:
	var maus: InputEventMouseButton = ereignis as InputEventMouseButton
	if maus != null and maus.pressed and maus.button_index == MOUSE_BUTTON_LEFT:
		_waehle_eintrag(pflanze_id)


func _on_nachbar_entfernen(liste: Array[Dictionary], index: int) -> void:
	liste.remove_at(index)
	_aktualisiere_nachbar_listen()


func _aktualisiere_nachbar_listen() -> void:
	_fuelle_nachbar_box(_gute_vbox, _akt_gute, true)
	_fuelle_nachbar_box(_schlechte_vbox, _akt_schlechte, false)


func _fuelle_nachbar_box(box: VBoxContainer, liste: Array[Dictionary], ist_gut: bool) -> void:
	for c: Node in box.get_children():
		c.queue_free()
	var col: Color = GartenTheme.AKZENT_ERNTE if ist_gut else GartenTheme.AKZENT_GEFAHR
	if liste.is_empty():
		var leer: Label = Label.new()
		leer.text = "Noch keine Einträge."
		GartenTheme.style_label(leer, 12, true)
		box.add_child(leer)
		return
	for i: int in range(liste.size()):
		var item: Dictionary = liste[i]
		var card: PanelContainer = PanelContainer.new()
		card.add_theme_stylebox_override("panel", GartenTheme.box(Color(col.r, col.g, col.b, 0.18 if not GartenTheme.ist_hell() else 0.12), Color(col.r, col.g, col.b, 0.56), 6, 1, 10, 6))
		card.tooltip_text = String(item.get("grund", ""))
		var hb: HBoxContainer = HBoxContainer.new()
		hb.add_theme_constant_override("separation", 8)
		card.add_child(hb)

		var lbl: Label = Label.new()
		lbl.text = String(item.get("name", ""))
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		GartenTheme.style_label(lbl, 13, false)
		hb.add_child(lbl)

		var del_b: Button = Button.new()
		del_b.text = "×"
		GartenTheme.style_button(del_b, "ghost", 4, 6, 1, 13)
		del_b.pressed.connect(_on_nachbar_entfernen.bind(liste, i))
		hb.add_child(del_b)
		box.add_child(card)


func _nachbar_hinzufuegen(ist_gut: bool) -> void:
	var n: String = _nachbar_name_input.text.strip_edges()
	var g: String = _nachbar_grund_input.text.strip_edges()
	if n.is_empty():
		return
	var matched_id: String = ""
	if datenbank != null:
		for e: PflanzeEintrag in datenbank.eintraege:
			if e != null and e.pflanzen_name.to_lower() == n.to_lower():
				matched_id = e.id
				n = e.pflanzen_name
				break
	var ziel_liste: Array[Dictionary] = _akt_gute if ist_gut else _akt_schlechte
	ziel_liste.append({"id": matched_id, "name": n, "grund": g})
	_nachbar_name_input.text = ""
	_nachbar_grund_input.text = ""
	_aktualisiere_nachbar_listen()
	_status_lbl.text = "Nachbar ergänzt – Speichern nicht vergessen"


func _waehle_eintrag(pflanze_id: String) -> void:
	if datenbank == null:
		return
	var e: PflanzeEintrag = datenbank.finde_nach_id(pflanze_id)
	if e == null:
		return
	_ist_neu = false
	_ausgewaehlte_id = e.id
	_aktueller_bild_pfad = e.bild_pfad
	_name_input.text = e.pflanzen_name
	_farbe_picker.color = e.farbe
	_abstand_spin.value = e.abstand_cm
	_beschreibung_input.text = e.beschreibung
	_vorzucht_input.text = e.vorzucht_zeitpunkt
	_aussaat_input.text = e.aussaat_zeitpunkt
	_ernte_input.text = e.ernte_zeitpunkt
	_sonne_input.text = e.sonne
	_wasser_input.text = e.wasser
	_temperatur_input.text = e.temperatur
	_akt_gute.clear()
	for g: Dictionary in e.gute_nachbarn:
		_akt_gute.append(g.duplicate(true))
	_akt_schlechte.clear()
	for s: Dictionary in e.schlechte_nachbarn:
		_akt_schlechte.append(s.duplicate(true))
	_aktualisiere_bild_vorschau()
	_aktualisiere_kalender_vorschau()
	_aktualisiere_nachbar_listen()
	_loeschen_btn.disabled = false
	_duplizieren_btn.disabled = false
	_status_lbl.text = ""
	_aktualisiere_liste()


func _neue_pflanze_starten() -> void:
	_ist_neu = true
	_ausgewaehlte_id = GartenDatenbankService.generiere_id("pflanze")
	_aktueller_bild_pfad = ""
	_name_input.text = ""
	_farbe_picker.color = GartenTheme.akzent()
	_abstand_spin.value = 30.0
	_beschreibung_input.text = ""
	_vorzucht_input.text = ""
	_aussaat_input.text = ""
	_ernte_input.text = ""
	_sonne_input.text = ""
	_wasser_input.text = ""
	_temperatur_input.text = ""
	_akt_gute.clear()
	_akt_schlechte.clear()
	_aktualisiere_bild_vorschau()
	_aktualisiere_kalender_vorschau()
	_aktualisiere_nachbar_listen()
	_loeschen_btn.disabled = true
	_duplizieren_btn.disabled = true
	_status_lbl.text = "Neue Pflanze – Daten eingeben & speichern"
	_aktualisiere_liste()
	_name_input.grab_focus()


func _aktualisiere_bild_vorschau() -> void:
	var tex: Texture2D = GartenDatenbankService.lade_textur(_aktueller_bild_pfad)
	_bild_preview.texture = tex
	if _aktueller_bild_pfad.is_empty():
		_bild_pfad_lbl.text = "Kein Bild ausgewählt (Farbsymbol wird genutzt)"
	else:
		_bild_pfad_lbl.text = _aktueller_bild_pfad.get_file()


func _aktualisiere_kalender_vorschau() -> void:
	_kalender_bar.setze_zeitraeume(_vorzucht_input.text, _aussaat_input.text, _ernte_input.text, false)


func _on_bild_waehlen() -> void:
	_file_dialog.popup_centered_ratio(0.65)


func _on_bild_datei_gewaehlt(pfad: String) -> void:
	_aktueller_bild_pfad = GartenDatenbankService.importiere_bild(pfad)
	GartenDatenbankService.cache_leeren(_aktueller_bild_pfad)
	_aktualisiere_bild_vorschau()
	_status_lbl.text = "Bild geladen – Speichern nicht vergessen"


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

	var e: PflanzeEintrag = datenbank.finde_nach_id(_ausgewaehlte_id)
	if e == null:
		e = PflanzeEintrag.new()
		e.id = _ausgewaehlte_id

	e.pflanzen_name = p_name
	e.bild_pfad = _aktueller_bild_pfad
	e.farbe = _farbe_picker.color
	e.abstand_cm = float(_abstand_spin.value)
	e.beschreibung = _beschreibung_input.text.strip_edges()
	e.vorzucht_zeitpunkt = _vorzucht_input.text.strip_edges()
	e.aussaat_zeitpunkt = _aussaat_input.text.strip_edges()
	e.ernte_zeitpunkt = _ernte_input.text.strip_edges()
	e.sonne = _sonne_input.text.strip_edges()
	e.wasser = _wasser_input.text.strip_edges()
	e.temperatur = _temperatur_input.text.strip_edges()
	e.gute_nachbarn.clear()
	for g: Dictionary in _akt_gute:
		e.gute_nachbarn.append(g.duplicate(true))
	e.schlechte_nachbarn.clear()
	for s: Dictionary in _akt_schlechte:
		e.schlechte_nachbarn.append(s.duplicate(true))

	datenbank.aktualisiere_oder_hinzufuegen(e)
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
	var quelle: PflanzeEintrag = datenbank.finde_nach_id(_ausgewaehlte_id)
	if quelle == null:
		return
	var neue_id: String = GartenDatenbankService.generiere_id("pflanze")
	var kopie: PflanzeEintrag = quelle.duplizieren_mit_id(neue_id)
	kopie.pflanzen_name = quelle.pflanzen_name + " (Kopie)"
	datenbank.eintraege.append(kopie)
	var fehler: Error = GartenDatenbankService.speichere_datenbank(datenbank)
	_waehle_eintrag(neue_id)
	_zeige_status("Pflanze dupliziert" if fehler == OK else SaveManager.meldung(fehler), fehler != OK)
	datenbank_geaendert.emit()


func _on_loeschen() -> void:
	if datenbank == null or _ist_neu:
		return
	if not datenbank.entferne_nach_id(_ausgewaehlte_id):
		return
	var fehler: Error = GartenDatenbankService.speichere_datenbank(datenbank)
	datenbank_geaendert.emit()
	if not datenbank.eintraege.is_empty():
		_waehle_eintrag(datenbank.eintraege[0].id)
	else:
		_neue_pflanze_starten()
	_zeige_status("Pflanze gelöscht" if fehler == OK else SaveManager.meldung(fehler), fehler != OK)


func _zeige_status(text: String, ist_fehler: bool) -> void:
	_status_lbl.text = text
	GartenTheme.style_label(_status_lbl, 13, false, GartenTheme.AKZENT_GEFAHR if ist_fehler else GartenTheme.akzent())


func _on_schliessen() -> void:
	geschlossen.emit()
	queue_free()
