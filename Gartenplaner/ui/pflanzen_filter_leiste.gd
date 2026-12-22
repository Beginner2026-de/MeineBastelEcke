class_name PflanzenFilterLeiste
extends VBoxContainer
## Bedienelemente für einen PflanzenFilter: Suche, Art-Reiter, Invasivität (eigene Zeile, getrennt
## von den übrigen Kategorien), Themen-Vorschläge und Merkmale.
## Ändert den Filter direkt und meldet jede Änderung mit geaendert.
## Baut dabei nur die Knöpfe neu, nie das Suchfeld (sonst ginge beim Tippen der Fokus verloren).
## Auf Handy/Tablet (TouchAnpassung.aktiv) kompakt: Suchfeld + Knopf "Filter", der Art, Themen und
## Merkmale in einem eigenen Fenster öffnet. Darunter steht kurz, welche Filter gerade aktiv sind.

signal geaendert()

## Ob die Merkmal-Knöpfe aufgeklappt sind, bleibt über das Neuaufbauen der Leisten erhalten.
static var _merkmale_offen: bool = false

var _filter: PflanzenFilter
var _arten_box: HFlowContainer
var _invasiv_box: HFlowContainer
var _merkmal_knopf: Button
var _merkmale_box: HFlowContainer
var _thema: OptionButton
var _zuruecksetzen: Button
## Nur kompakt: Knopf, Fenster mit den Filtern und Zeile mit den aktiven Filtern
var _kompakt: bool = false
var _filter_knopf: Button
var _fenster: PopupPanel
var _fenster_scroll: ScrollContainer
var _aktiv_lbl: Label


func zeige(filter: PflanzenFilter, platzhalter: String = "Pflanze suchen...") -> void:
	_filter = filter
	_kompakt = TouchAnpassung.aktiv
	GartenTheme.leere(self)
	if is_instance_valid(_fenster):
		_fenster.queue_free()
	add_theme_constant_override("separation", 6)

	var suche: LineEdit = GartenTheme.mache_eingabe(_filter.suchtext, platzhalter, 13)
	suche.clear_button_enabled = true
	suche.text_changed.connect(_on_suche)

	_arten_box = _mache_fluss()
	_invasiv_box = _mache_fluss()
	_invasiv_box.tooltip_text = PflanzenInvasiv.QUELLE
	_thema = OptionButton.new()
	_thema.add_item("Themen-Vorschlag wählen ...")
	for t: Dictionary in PflanzenMerkmale.THEMEN:
		_thema.add_item(String(t["text"]))
		_thema.set_item_tooltip(_thema.item_count - 1, String(t["info"]))
	GartenTheme.style_button(_thema, "neutral", 7, 10, 5, 12)
	_thema.item_selected.connect(_on_thema)
	_zuruecksetzen = GartenTheme.mache_button("Zurücksetzen", "ghost", 11)
	_zuruecksetzen.tooltip_text = "Art, Invasivität, Merkmale und Suche zurücksetzen"
	_zuruecksetzen.pressed.connect(_on_zuruecksetzen)
	_merkmale_box = _mache_fluss()

	if _kompakt:
		_baue_kompakt(suche)
	else:
		_baue_breit(suche)
	_baue_knoepfe()


## Am PC: alles untereinander, Merkmale aufklappbar.
func _baue_breit(suche: LineEdit) -> void:
	add_child(suche)
	add_child(_arten_box)
	add_child(_invasiv_box)
	add_child(_thema)

	var zeile: HBoxContainer = HBoxContainer.new()
	zeile.add_theme_constant_override("separation", 6)
	add_child(zeile)
	_merkmal_knopf = GartenTheme.mache_button("", "ghost", 12)
	_merkmal_knopf.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_merkmal_knopf.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_merkmal_knopf.pressed.connect(_on_merkmale_umschalten)
	zeile.add_child(_merkmal_knopf)
	zeile.add_child(_zuruecksetzen)
	add_child(_merkmale_box)


## Auf Handy/Tablet: Suchfeld + Filter-Knopf in einer Zeile, die Filter selbst in einem Fenster.
func _baue_kompakt(suche: LineEdit) -> void:
	var zeile: HBoxContainer = HBoxContainer.new()
	zeile.add_theme_constant_override("separation", 6)
	add_child(zeile)
	suche.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	zeile.add_child(suche)
	_filter_knopf = GartenTheme.mache_button("Filter", "neutral", 13)
	_filter_knopf.tooltip_text = "Art, Invasivität, Themen und Merkmale wählen"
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
	var titel: Label = GartenTheme.mache_label("Pflanzen filtern", 15)
	titel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kopf.add_child(titel)
	kopf.add_child(_zuruecksetzen)
	var fertig: Button = GartenTheme.mache_button("Fertig", "primaer", 13)
	fertig.pressed.connect(_fenster.hide)
	kopf.add_child(fertig)

	# Der Kopf mit "Fertig" bleibt stehen, der Rest scrollt, wenn das Fenster höher als der Bildschirm wäre
	_fenster_scroll = ScrollContainer.new()
	_fenster_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	inhalt.add_child(_fenster_scroll)
	var koerper: VBoxContainer = VBoxContainer.new()
	koerper.add_theme_constant_override("separation", 8)
	koerper.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fenster_scroll.add_child(koerper)
	koerper.add_child(GartenTheme.mache_sektion_titel("Art"))
	koerper.add_child(_arten_box)
	koerper.add_child(GartenTheme.mache_sektion_titel("Invasivität (Mitteleuropa)"))
	koerper.add_child(_invasiv_box)
	koerper.add_child(GartenTheme.mache_sektion_titel("Themen-Vorschlag"))
	koerper.add_child(_thema)
	koerper.add_child(GartenTheme.mache_sektion_titel("Merkmale (alle müssen passen)"))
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


## Erst nach dem Layout kennen die umbrechenden Knopfzeilen ihre Höhe.
func _passe_fenster_an() -> void:
	# Einen Frame warten, bis die umbrechenden Zeilen ihre neue Höhe kennen
	await get_tree().process_frame
	if not is_instance_valid(_fenster) or not _fenster.visible:
		return
	var inhalt: Control = _fenster.get_child(0) as Control
	var rand: StyleBox = _fenster.get_theme_stylebox("panel")
	var vp: Rect2 = get_viewport().get_visible_rect()
	# Inhalt so hoch wie nötig, aber nie höher als der Bildschirm (dann scrollt der Teil unter dem Kopf)
	var koerper_h: float = (_fenster_scroll.get_child(0) as Control).get_combined_minimum_size().y
	var kopf_h: float = inhalt.get_combined_minimum_size().y - _fenster_scroll.get_combined_minimum_size().y
	var platz: float = vp.size.y - 24.0 - rand.get_minimum_size().y - kopf_h
	_fenster_scroll.custom_minimum_size.y = minf(koerper_h, maxf(platz, 80.0))
	_fenster.size = Vector2i(_fenster.size.x, int(inhalt.get_combined_minimum_size().y + rand.get_minimum_size().y))
	# Passt es unter dem Knopf nicht mehr hin, nach oben schieben
	if _fenster.position.y + _fenster.size.y > int(vp.size.y) - 12:
		_fenster.position.y = maxi(12, int(vp.size.y) - 12 - _fenster.size.y)


func _mache_fluss() -> HFlowContainer:
	var fluss: HFlowContainer = HFlowContainer.new()
	fluss.add_theme_constant_override("h_separation", 4)
	fluss.add_theme_constant_override("v_separation", 4)
	return fluss


func _baue_knoepfe() -> void:
	GartenTheme.leere(_arten_box)
	_arten_box.add_child(_chip("Alle", _filter.art == PflanzenFilter.ALLE_ARTEN, Color.TRANSPARENT, _on_art.bind(PflanzenFilter.ALLE_ARTEN)))
	for i: int in range(PflanzenMerkmale.ART_TEXT.size()):
		_arten_box.add_child(_chip(PflanzenMerkmale.art_text(i), _filter.art == i, PflanzenMerkmale.art_farbe(i), _on_art.bind(i)))

	GartenTheme.leere(_invasiv_box)
	if not _kompakt:
		_invasiv_box.add_child(GartenTheme.mache_label("Invasiv:", 12, true))
	_invasiv_box.add_child(_chip("Alle", _filter.invasiv == PflanzenFilter.ALLE_STUFEN, Color.TRANSPARENT, _on_invasiv.bind(PflanzenFilter.ALLE_STUFEN)))
	for stufe: int in [PflanzeEintrag.Invasiv.NEIN, PflanzeEintrag.Invasiv.POTENZIELL, PflanzeEintrag.Invasiv.JA]:
		var chip: Button = _chip(PflanzenInvasiv.text(stufe), _filter.invasiv == stufe, PflanzenInvasiv.farbe(stufe), _on_invasiv.bind(stufe))
		chip.tooltip_text = PflanzenInvasiv.QUELLE
		_invasiv_box.add_child(chip)

	GartenTheme.leere(_merkmale_box)
	_merkmale_box.visible = _merkmale_offen or _kompakt
	for m: Dictionary in PflanzenMerkmale.MERKMALE:
		var m_id: String = String(m["id"])
		var chip: Button = _chip(String(m["kurz"]), _filter.merkmale.has(m_id), m["farbe"] as Color, _on_merkmal.bind(m_id))
		chip.tooltip_text = "%s\n%s" % [String(m["text"]), String(m["info"])]
		_merkmale_box.add_child(chip)

	var anzahl: int = _filter.merkmale.size()
	if _kompakt:
		_zeige_aktive_filter()
		if is_instance_valid(_fenster) and _fenster.visible:
			_passe_fenster_an.call_deferred()
	else:
		_merkmal_knopf.text = ("▾ " if _merkmale_offen else "▸ ") + ("Merkmale filtern" if anzahl == 0 else "Merkmale: %d gewählt" % anzahl)
	_zuruecksetzen.visible = _filter.ist_eingeschraenkt() or not _filter.suchtext.is_empty()
	_thema.select(_passendes_thema())


## Kompakt: Filter-Knopf zeigt die Anzahl, die Zeile darunter die Namen der aktiven Filter.
func _zeige_aktive_filter() -> void:
	var teile: Array[String] = []
	if _filter.art != PflanzenFilter.ALLE_ARTEN:
		teile.append(PflanzenMerkmale.art_text(_filter.art))
	if _filter.invasiv != PflanzenFilter.ALLE_STUFEN:
		teile.append(PflanzenInvasiv.text(_filter.invasiv))
	for m_id: String in _filter.merkmale:
		teile.append(PflanzenMerkmale.merkmal_text(m_id))
	_filter_knopf.text = "Filter" if teile.is_empty() else "Filter (%d)" % teile.size()
	GartenTheme.style_button(_filter_knopf, "werkzeug_aktiv" if not teile.is_empty() else "neutral", 6, 12, 7, 13)
	_aktiv_lbl.text = "Aktiv: " + " · ".join(teile)
	_aktiv_lbl.visible = not teile.is_empty()


## Kleiner Umschaltknopf mit farbigem Punkt.
func _chip(text: String, aktiv: bool, punkt: Color, aktion: Callable) -> Button:
	var btn: Button = Button.new()
	btn.text = ("● " if punkt.a > 0.0 else "") + text
	# Mit der Maus mind. 28 px hoch (auf Handy/Tablet sorgt TouchAnpassung für die Höhe)
	GartenTheme.style_button(btn, "werkzeug_aktiv" if aktiv else "neutral", 99, 9, 5, 12)
	btn.custom_minimum_size.y = maxf(btn.custom_minimum_size.y, 28.0)
	if punkt.a > 0.0 and not aktiv:
		var farbe: Color = punkt.lightened(0.2) if not GartenTheme.ist_hell() else punkt.darkened(0.25)
		btn.add_theme_color_override("font_color", GartenTheme.lesbar(farbe, [GartenTheme.karte_farbe()]))
	btn.pressed.connect(aktion)
	return btn


## Index im Themen-Menü, wenn die gewählten Merkmale genau einem Thema entsprechen (sonst 0).
func _passendes_thema() -> int:
	for i: int in range(PflanzenMerkmale.THEMEN.size()):
		var thema_merkmale: Array = PflanzenMerkmale.THEMEN[i]["merkmale"]
		if thema_merkmale.size() != _filter.merkmale.size():
			continue
		var gleich: bool = true
		for m: Variant in thema_merkmale:
			if not _filter.merkmale.has(String(m)):
				gleich = false
		if gleich:
			return i + 1
	return 0


func _on_suche(text: String) -> void:
	_filter.suchtext = text
	_zuruecksetzen.visible = _filter.ist_eingeschraenkt() or not text.is_empty()
	geaendert.emit()


func _on_art(art: int) -> void:
	_filter.art = art
	_baue_knoepfe()
	geaendert.emit()


func _on_invasiv(stufe: int) -> void:
	_filter.invasiv = stufe
	_baue_knoepfe()
	geaendert.emit()


func _on_merkmal(merkmal_id: String) -> void:
	_filter.schalte_merkmal(merkmal_id)
	_baue_knoepfe()
	geaendert.emit()


func _on_thema(index: int) -> void:
	if index <= 0:
		return
	var thema: Dictionary = PflanzenMerkmale.THEMEN[index - 1]
	_filter.merkmale.clear()
	for m: Variant in thema["merkmale"]:
		_filter.merkmale.append(String(m))
	_merkmale_offen = true
	_baue_knoepfe()
	geaendert.emit()


func _on_merkmale_umschalten() -> void:
	_merkmale_offen = not _merkmale_offen
	_baue_knoepfe()


func _on_zuruecksetzen() -> void:
	_filter.zuruecksetzen()
	if _kompakt:
		# Fenster offen lassen, nur Knöpfe neu (das Suchfeld wird extra geleert)
		_baue_knoepfe()
		for kind: Node in get_child(0).get_children():
			if kind is LineEdit:
				(kind as LineEdit).text = ""
	else:
		zeige(_filter)
	geaendert.emit()
