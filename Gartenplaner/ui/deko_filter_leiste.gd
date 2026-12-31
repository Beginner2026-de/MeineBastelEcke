class_name DekoFilterLeiste
extends VBoxContainer
## Bedienelemente für einen DekoFilter – gleiches Aussehen wie PflanzenFilterLeiste:
## Suche, Kategorie-Chips mit farbigem Punkt und Tier-Merkmale (nur die, die es bei Deko gibt).
## Ändert den Filter direkt und meldet jede Änderung mit geaendert. Baut nur die Chips neu, nie das
## Suchfeld (sonst ginge beim Tippen der Fokus verloren).
## Auf Handy/Tablet kompakt: Suchfeld + Knopf "Filter", der Kategorien und Merkmale in einem Fenster
## öffnet; darunter steht kurz, welche Filter aktiv sind.

signal geaendert()

var _filter: DekoFilter
var _merkmal_ids: Array[String] = []
var _platzhalter: String = ""
var _kategorien_box: HFlowContainer
var _merkmale_box: HFlowContainer
var _merkmale_titel: Label
var _zuruecksetzen: Button
var _kompakt: bool = false
var _filter_knopf: Button
var _fenster: PopupPanel
var _fenster_scroll: ScrollContainer
var _aktiv_lbl: Label


## merkmal_ids: Merkmale, die als Filter angeboten werden (DekoFilter.vorhandene_merkmale).
func zeige(filter: DekoFilter, merkmal_ids: Array[String], platzhalter: String = "Deko suchen...") -> void:
	_filter = filter
	_merkmal_ids = merkmal_ids
	_platzhalter = platzhalter
	_kompakt = TouchAnpassung.aktiv
	GartenTheme.leere(self)
	if is_instance_valid(_fenster):
		_fenster.queue_free()
	add_theme_constant_override("separation", 6)

	var suche: LineEdit = GartenTheme.mache_eingabe(_filter.suchtext, platzhalter, 13)
	suche.clear_button_enabled = true
	suche.text_changed.connect(_on_suche)

	_kategorien_box = _mache_fluss()
	_merkmale_box = _mache_fluss()
	_zuruecksetzen = GartenTheme.mache_button("Zurücksetzen", "ghost", 11)
	_zuruecksetzen.tooltip_text = "Kategorie, Merkmale und Suche zurücksetzen"
	_zuruecksetzen.pressed.connect(_on_zuruecksetzen)

	if _kompakt:
		_baue_kompakt(suche)
	else:
		_baue_breit(suche)
	_baue_knoepfe()


## Am PC: alles untereinander.
func _baue_breit(suche: LineEdit) -> void:
	add_child(suche)
	add_child(_kategorien_box)
	if not _merkmal_ids.is_empty():
		add_child(_merkmale_box)
	add_child(_zuruecksetzen)


## Auf Handy/Tablet: Suchfeld + Filter-Knopf in einer Zeile, die Filter selbst in einem Fenster.
func _baue_kompakt(suche: LineEdit) -> void:
	var zeile: HBoxContainer = HBoxContainer.new()
	zeile.add_theme_constant_override("separation", 6)
	add_child(zeile)
	suche.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	zeile.add_child(suche)
	_filter_knopf = GartenTheme.mache_button("Filter", "neutral", 13)
	_filter_knopf.tooltip_text = "Kategorie und Merkmale wählen"
	_filter_knopf.pressed.connect(_oeffne_fenster)
	zeile.add_child(_filter_knopf)

	_aktiv_lbl = GartenTheme.mache_label("", 11, true)
	_aktiv_lbl.clip_text = true
	_aktiv_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	add_child(_aktiv_lbl)

	_fenster = PopupPanel.new()
	_fenster.add_theme_stylebox_override("panel", GartenTheme.box(GartenTheme.panel_farbe(), GartenTheme.akzent(), 12, 1, 14, 14))
	add_child(_fenster)
	var inhalt: VBoxContainer = VBoxContainer.new()
	inhalt.add_theme_constant_override("separation", 8)
	_fenster.add_child(inhalt)

	var kopf: HBoxContainer = HBoxContainer.new()
	kopf.add_theme_constant_override("separation", 8)
	inhalt.add_child(kopf)
	var titel: Label = GartenTheme.mache_label("Deko filtern", 15)
	titel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kopf.add_child(titel)
	kopf.add_child(_zuruecksetzen)
	var fertig: Button = GartenTheme.mache_button("Fertig", "primaer", 13)
	fertig.pressed.connect(_fenster.hide)
	kopf.add_child(fertig)

	_fenster_scroll = ScrollContainer.new()
	_fenster_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	inhalt.add_child(_fenster_scroll)
	var koerper: VBoxContainer = VBoxContainer.new()
	koerper.add_theme_constant_override("separation", 8)
	koerper.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fenster_scroll.add_child(koerper)
	koerper.add_child(GartenTheme.mache_sektion_titel("Kategorie"))
	koerper.add_child(_kategorien_box)
	if not _merkmal_ids.is_empty():
		koerper.add_child(GartenTheme.mache_sektion_titel("Für Tiere (alle müssen passen)"))
		koerper.add_child(_merkmale_box)


func _oeffne_fenster() -> void:
	var vp: Rect2 = get_viewport().get_visible_rect()
	var breite: float = minf(420.0, vp.size.x - 24.0)
	var inhalt: Control = _fenster.get_child(0) as Control
	inhalt.custom_minimum_size.x = breite - 28.0
	var knopf: Rect2 = _filter_knopf.get_global_rect()
	var pos: Vector2 = Vector2(knopf.position.x, knopf.end.y + 4.0)
	pos.x = clampf(pos.x, 12.0, vp.size.x - breite - 12.0)
	_fenster.popup(Rect2i(Vector2i(pos), Vector2i(int(breite), 0)))
	_passe_fenster_an.call_deferred()


## Erst nach dem Layout kennen die umbrechenden Chip-Zeilen ihre Höhe.
func _passe_fenster_an() -> void:
	await get_tree().process_frame
	if not is_instance_valid(_fenster) or not _fenster.visible:
		return
	var inhalt: Control = _fenster.get_child(0) as Control
	var rand: StyleBox = _fenster.get_theme_stylebox("panel")
	var vp: Rect2 = get_viewport().get_visible_rect()
	var koerper_h: float = (_fenster_scroll.get_child(0) as Control).get_combined_minimum_size().y
	var kopf_h: float = inhalt.get_combined_minimum_size().y - _fenster_scroll.get_combined_minimum_size().y
	var platz: float = vp.size.y - 24.0 - rand.get_minimum_size().y - kopf_h
	_fenster_scroll.custom_minimum_size.y = minf(koerper_h, maxf(platz, 80.0))
	_fenster.size = Vector2i(_fenster.size.x, int(inhalt.get_combined_minimum_size().y + rand.get_minimum_size().y))
	if _fenster.position.y + _fenster.size.y > int(vp.size.y) - 12:
		_fenster.position.y = maxi(12, int(vp.size.y) - 12 - _fenster.size.y)


func _mache_fluss() -> HFlowContainer:
	var fluss: HFlowContainer = HFlowContainer.new()
	fluss.add_theme_constant_override("h_separation", 4)
	fluss.add_theme_constant_override("v_separation", 4)
	return fluss


func _baue_knoepfe() -> void:
	GartenTheme.leere(_kategorien_box)
	_kategorien_box.add_child(_chip("Alle", _filter.kategorie == DekoFilter.ALLE_KATEGORIEN, Color.TRANSPARENT,
		_on_kategorie.bind(DekoFilter.ALLE_KATEGORIEN)))
	for k: int in range(DekoEintrag.KATEGORIE_TEXT.size()):
		_kategorien_box.add_child(_chip(DekoEintrag.kategorie_text(k), _filter.kategorie == k, DekoEintrag.kategorie_farbe(k),
			_on_kategorie.bind(k)))

	GartenTheme.leere(_merkmale_box)
	if not _kompakt:
		_merkmale_box.add_child(GartenTheme.mache_label("Für Tiere:", 12, true))
	for m_id: String in _merkmal_ids:
		var chip: Button = _chip(PflanzenMerkmale.merkmal_text(m_id, true), _filter.merkmale.has(m_id),
			PflanzenMerkmale.merkmal_farbe(m_id), _on_merkmal.bind(m_id))
		chip.tooltip_text = PflanzenMerkmale.merkmal_text(m_id)
		_merkmale_box.add_child(chip)

	if _kompakt:
		_zeige_aktive_filter()
		if is_instance_valid(_fenster) and _fenster.visible:
			_passe_fenster_an.call_deferred()
	_zuruecksetzen.visible = _filter.ist_eingeschraenkt() or not _filter.suchtext.is_empty()


## Kompakt: Filter-Knopf zeigt die Anzahl, die Zeile darunter die Namen der aktiven Filter.
func _zeige_aktive_filter() -> void:
	var teile: Array[String] = []
	if _filter.kategorie != DekoFilter.ALLE_KATEGORIEN:
		teile.append(DekoEintrag.kategorie_text(_filter.kategorie))
	for m_id: String in _filter.merkmale:
		teile.append(PflanzenMerkmale.merkmal_text(m_id, true))
	_filter_knopf.text = "Filter" if teile.is_empty() else "Filter (%d)" % teile.size()
	GartenTheme.style_button(_filter_knopf, "werkzeug_aktiv" if not teile.is_empty() else "neutral", 6, 12, 7, 13)
	_aktiv_lbl.text = "Aktiv: " + " · ".join(teile)
	_aktiv_lbl.visible = not teile.is_empty()


func _chip(text: String, aktiv: bool, punkt: Color, aktion: Callable) -> Button:
	var btn: Button = GartenTheme.mache_filter_chip(text, aktiv, punkt)
	btn.pressed.connect(aktion)
	return btn


func _on_suche(text: String) -> void:
	_filter.suchtext = text
	_zuruecksetzen.visible = _filter.ist_eingeschraenkt() or not text.is_empty()
	geaendert.emit()


func _on_kategorie(k: int) -> void:
	_filter.kategorie = k
	_baue_knoepfe()
	geaendert.emit()


func _on_merkmal(m_id: String) -> void:
	_filter.schalte_merkmal(m_id)
	_baue_knoepfe()
	geaendert.emit()


func _on_zuruecksetzen() -> void:
	_filter.kategorie = DekoFilter.ALLE_KATEGORIEN
	_filter.merkmale.clear()
	_filter.suchtext = ""
	zeige(_filter, _merkmal_ids, _platzhalter)
	geaendert.emit()
