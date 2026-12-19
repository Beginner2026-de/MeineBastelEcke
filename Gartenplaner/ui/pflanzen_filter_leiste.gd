class_name PflanzenFilterLeiste
extends VBoxContainer
## Bedienelemente für einen PflanzenFilter: Suche, Art-Reiter, Themen-Vorschläge und Merkmale.
## Ändert den Filter direkt und meldet jede Änderung mit geaendert.
## Baut dabei nur die Knöpfe neu, nie das Suchfeld (sonst ginge beim Tippen der Fokus verloren).

signal geaendert()

## Ob die Merkmal-Knöpfe aufgeklappt sind, bleibt über das Neuaufbauen der Leisten erhalten.
static var _merkmale_offen: bool = false

var _filter: PflanzenFilter
var _arten_box: HFlowContainer
var _merkmal_knopf: Button
var _merkmale_box: HFlowContainer
var _thema: OptionButton
var _zuruecksetzen: Button


func zeige(filter: PflanzenFilter, platzhalter: String = "Pflanze suchen...") -> void:
	_filter = filter
	GartenTheme.leere(self)
	add_theme_constant_override("separation", 6)

	var suche: LineEdit = GartenTheme.mache_eingabe(_filter.suchtext, platzhalter, 13)
	suche.clear_button_enabled = true
	suche.text_changed.connect(_on_suche)
	add_child(suche)

	_arten_box = _mache_fluss()
	add_child(_arten_box)

	_thema = OptionButton.new()
	_thema.add_item("Themen-Vorschlag wählen ...")
	for t: Dictionary in PflanzenMerkmale.THEMEN:
		_thema.add_item(String(t["text"]))
		_thema.set_item_tooltip(_thema.item_count - 1, String(t["info"]))
	GartenTheme.style_button(_thema, "neutral", 7, 10, 5, 12)
	_thema.item_selected.connect(_on_thema)
	add_child(_thema)

	var zeile: HBoxContainer = HBoxContainer.new()
	zeile.add_theme_constant_override("separation", 6)
	add_child(zeile)
	_merkmal_knopf = GartenTheme.mache_button("", "ghost", 12)
	_merkmal_knopf.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_merkmal_knopf.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_merkmal_knopf.pressed.connect(_on_merkmale_umschalten)
	zeile.add_child(_merkmal_knopf)
	_zuruecksetzen = GartenTheme.mache_button("Zurücksetzen", "ghost", 11)
	_zuruecksetzen.tooltip_text = "Art, Merkmale und Suche zurücksetzen"
	_zuruecksetzen.pressed.connect(_on_zuruecksetzen)
	zeile.add_child(_zuruecksetzen)

	_merkmale_box = _mache_fluss()
	add_child(_merkmale_box)
	_baue_knoepfe()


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

	GartenTheme.leere(_merkmale_box)
	_merkmale_box.visible = _merkmale_offen
	for m: Dictionary in PflanzenMerkmale.MERKMALE:
		var m_id: String = String(m["id"])
		var chip: Button = _chip(String(m["kurz"]), _filter.merkmale.has(m_id), m["farbe"] as Color, _on_merkmal.bind(m_id))
		chip.tooltip_text = "%s\n%s" % [String(m["text"]), String(m["info"])]
		_merkmale_box.add_child(chip)

	var anzahl: int = _filter.merkmale.size()
	_merkmal_knopf.text = ("▾ " if _merkmale_offen else "▸ ") + ("Merkmale filtern" if anzahl == 0 else "Merkmale: %d gewählt" % anzahl)
	_zuruecksetzen.visible = _filter.ist_eingeschraenkt() or not _filter.suchtext.is_empty()
	_thema.select(_passendes_thema())


## Kleiner Umschaltknopf mit farbigem Punkt.
func _chip(text: String, aktiv: bool, punkt: Color, aktion: Callable) -> Button:
	var btn: Button = Button.new()
	btn.text = ("● " if punkt.a > 0.0 else "") + text
	GartenTheme.style_button(btn, "werkzeug_aktiv" if aktiv else "neutral", 99, 8, 3, 11)
	if punkt.a > 0.0 and not aktiv:
		btn.add_theme_color_override("font_color", punkt.lightened(0.2) if not GartenTheme.ist_hell() else punkt.darkened(0.25))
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
	zeige(_filter)
	geaendert.emit()
