extends Control

const HAUPTMENUE_SZENE: String = "res://Hauptmenü/hauptmenü.tscn"

var _plan: GartenPlan = null
var _datenbank: PflanzenDatenbank = null
var _canvas: GartenCanvas = null
var _sync_ui_aktiv: bool = false

# Header-Elemente
var _plan_titel_lbl: Label
var _groesse_badge_lbl: Label
var _zoom_lbl: Label
var _raster_btn: Button
var _masse_btn: Button
var _snap_opt: OptionButton

# Seitenleisten
var _links_vbox: VBoxContainer
var _rechts_vbox: VBoxContainer
var _status_hint_lbl: Label
var _cursor_cm_lbl: Label
var _toast_panel: PanelContainer
var _toast_lbl: Label
var _toast_timer: float = 0.0

# Aktive Filter / Referenzen
var _pflanzen_suche_text: String = ""
var _werkzeug_buttons: Dictionary = {}
var _pflanze_palette_vbox: VBoxContainer = null
var _beet_auswahl_btn: Button = null
var _aktiver_steckbrief_tab: int = 0

# Live-Inspector-Controls (für flüssige Synchronisation beim Ziehen)
var _insp_pos_x: SpinBox = null
var _insp_pos_y: SpinBox = null
var _insp_breite: SpinBox = null
var _insp_laenge: SpinBox = null
var _insp_rot: SpinBox = null
var _insp_pfl_x: SpinBox = null
var _insp_pfl_y: SpinBox = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_datenbank = GartenDatenbankService.lade_datenbank()
	_plan = _lade_initialen_plan()
	_baue_layout()
	_verbinde_canvas_signale()
	_aktualisiere_header()
	_baue_linke_leiste()
	_baue_rechte_leiste()
	_aktualisiere_status_hinweis()
	ThemeManager.theme_changed.connect(_on_theme_changed)
	# Nach erstem Layout-Frame automatisch sauber einpassen
	call_deferred("_initial_einpassen")


func _exit_tree() -> void:
	if ThemeManager.theme_changed.is_connected(_on_theme_changed):
		ThemeManager.theme_changed.disconnect(_on_theme_changed)


func _on_theme_changed(_index: int) -> void:
	var alte_kinder: Array[Node] = get_children()
	for child: Node in alte_kinder:
		remove_child(child)
		child.queue_free()
	_werkzeug_buttons.clear()
	_pflanze_palette_vbox = null
	_beet_auswahl_btn = null
	_baue_layout()
	_verbinde_canvas_signale()
	_aktualisiere_header()
	_baue_linke_leiste()
	_baue_rechte_leiste()
	_aktualisiere_status_hinweis()
	call_deferred("_initial_einpassen")


func _initial_einpassen() -> void:
	if _canvas != null:
		_canvas.ansicht_einpassen(false)


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0 and _toast_panel != null:
			_toast_panel.visible = false


func _lade_initialen_plan() -> GartenPlan:
	return GartenObjektFactory.erstelle_beispiel_plan()


func _baue_layout() -> void:
	# Grund-Hintergrund
	var bg: ColorRect = ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = GartenTheme.canvas_bg()
	add_child(bg)

	var root_vbox: VBoxContainer = VBoxContainer.new()
	root_vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_vbox.add_theme_constant_override("separation", 0)
	add_child(root_vbox)

	# --- TOP HEADER ---
	var header_panel: PanelContainer = PanelContainer.new()
	header_panel.custom_minimum_size = Vector2(0.0, 58.0)
	header_panel.add_theme_stylebox_override("panel", GartenTheme.box(GartenTheme.panel_farbe(), GartenTheme.rand_farbe(), 0, 1, 14, 8))
	root_vbox.add_child(header_panel)

	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	header_panel.add_child(header)

	var zurueck_btn: Button = Button.new()
	zurueck_btn.text = "← Menü"
	GartenTheme.style_button(zurueck_btn, "ghost", 8, 12, 6, 14)
	zurueck_btn.pressed.connect(func() -> void:
		get_tree().change_scene_to_file(HAUPTMENUE_SZENE)
	)
	header.add_child(zurueck_btn)

	header.add_child(VSeparator.new())

	# App-Marke + Gartenname
	var brand_dot: PanelContainer = PanelContainer.new()
	brand_dot.custom_minimum_size = Vector2(12.0, 26.0)
	brand_dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	brand_dot.add_theme_stylebox_override("panel", GartenTheme.box(GartenTheme.akzent(), Color.TRANSPARENT, 6, 0, 0, 0))
	header.add_child(brand_dot)

	var app_lbl: Label = Label.new()
	app_lbl.text = "Gartenplaner"
	GartenTheme.style_label(app_lbl, 17, false)
	header.add_child(app_lbl)

	_plan_titel_lbl = Label.new()
	GartenTheme.style_label(_plan_titel_lbl, 13, true)
	header.add_child(_plan_titel_lbl)

	var groesse_pill: PanelContainer = PanelContainer.new()
	groesse_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	groesse_pill.add_theme_stylebox_override("panel", GartenTheme.box(GartenTheme.karte_farbe(), GartenTheme.rand_farbe(), 99, 1, 10, 4))
	_groesse_badge_lbl = Label.new()
	GartenTheme.style_label(_groesse_badge_lbl, 12, false, GartenTheme.akzent())
	groesse_pill.add_child(_groesse_badge_lbl)
	header.add_child(groesse_pill)

	var spacer_l: Control = Control.new()
	spacer_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer_l)

	# Ansichts-Steuerung (Zoom, Raster, Fang, Maße)
	var zoom_out_btn: Button = Button.new()
	zoom_out_btn.text = "−"
	GartenTheme.style_button(zoom_out_btn, "neutral", 7, 10, 5, 14)
	zoom_out_btn.pressed.connect(func() -> void: _canvas.zoom_faktor(1.0 / 1.25))
	header.add_child(zoom_out_btn)

	_zoom_lbl = Label.new()
	_zoom_lbl.text = "100%"
	_zoom_lbl.custom_minimum_size = Vector2(48.0, 0.0)
	_zoom_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	GartenTheme.style_label(_zoom_lbl, 12, false)
	header.add_child(_zoom_lbl)

	var zoom_in_btn: Button = Button.new()
	zoom_in_btn.text = "+"
	GartenTheme.style_button(zoom_in_btn, "neutral", 7, 10, 5, 14)
	zoom_in_btn.pressed.connect(func() -> void: _canvas.zoom_faktor(1.25))
	header.add_child(zoom_in_btn)

	var fit_btn: Button = Button.new()
	fit_btn.text = "Einpassen"
	GartenTheme.style_button(fit_btn, "neutral", 7, 10, 5, 13)
	fit_btn.pressed.connect(func() -> void:
		if not _canvas.aktives_beet_id.is_empty():
			_canvas.zoome_auf_beet(_canvas.aktives_beet_id, true)
		else:
			_canvas.ansicht_einpassen(true)
	)
	header.add_child(fit_btn)

	_snap_opt = OptionButton.new()
	_snap_opt.add_item("Fang: Aus", 0)
	_snap_opt.add_item("Fang: 1 cm", 1)
	_snap_opt.add_item("Fang: 5 cm", 5)
	_snap_opt.add_item("Fang: 10 cm", 10)
	_snap_opt.add_item("Fang: 25 cm", 25)
	_snap_opt.add_item("Fang: 50 cm", 50)
	_snap_opt.selected = 3
	GartenTheme.style_button(_snap_opt, "neutral", 7, 10, 5, 13)
	_snap_opt.item_selected.connect(func(idx: int) -> void:
		var snap_val: int = _snap_opt.get_item_id(idx)
		_canvas.raster_snap_cm = float(snap_val)
	)
	header.add_child(_snap_opt)

	_raster_btn = Button.new()
	_raster_btn.text = "Raster"
	_raster_btn.toggle_mode = true
	_raster_btn.button_pressed = true
	GartenTheme.style_button(_raster_btn, "werkzeug_aktiv", 7, 10, 5, 13)
	_raster_btn.toggled.connect(func(on: bool) -> void:
		_canvas.zeige_raster = on
		GartenTheme.style_button(_raster_btn, "werkzeug_aktiv" if on else "neutral", 7, 10, 5, 13)
		_canvas.queue_redraw()
	)
	header.add_child(_raster_btn)

	_masse_btn = Button.new()
	_masse_btn.text = "Maße"
	_masse_btn.toggle_mode = true
	_masse_btn.button_pressed = true
	GartenTheme.style_button(_masse_btn, "werkzeug_aktiv", 7, 10, 5, 13)
	_masse_btn.toggled.connect(func(on: bool) -> void:
		_canvas.zeige_masse = on
		GartenTheme.style_button(_masse_btn, "werkzeug_aktiv" if on else "neutral", 7, 10, 5, 13)
		_canvas.queue_redraw()
	)
	header.add_child(_masse_btn)

	var spacer_r: Control = Control.new()
	spacer_r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer_r)

	# Datenbank & Datei-Aktionen
	var db_btn: Button = Button.new()
	db_btn.text = "Pflanzen-Datenbank"
	GartenTheme.style_button(db_btn, "werkzeug_aktiv", 8, 14, 6, 13)
	db_btn.pressed.connect(func() -> void: _oeffne_pflanzen_datenbank(""))
	header.add_child(db_btn)

	var neu_btn: Button = Button.new()
	neu_btn.text = "Neu"
	GartenTheme.style_button(neu_btn, "neutral", 8, 12, 6, 13)
	neu_btn.pressed.connect(_oeffne_neu_dialog)
	header.add_child(neu_btn)

	var laden_btn: Button = Button.new()
	laden_btn.text = "Laden"
	GartenTheme.style_button(laden_btn, "neutral", 8, 12, 6, 13)
	laden_btn.pressed.connect(_oeffne_laden_dialog)
	header.add_child(laden_btn)

	var speichern_btn: Button = Button.new()
	speichern_btn.text = "Speichern"
	GartenTheme.style_button(speichern_btn, "primaer", 8, 14, 6, 13)
	speichern_btn.pressed.connect(_oeffne_speichern_dialog)
	header.add_child(speichern_btn)

	# --- MITTELBEREICH (Links Tools | Mitte Canvas | Rechts Inspector) ---
	var body_hbox: HBoxContainer = HBoxContainer.new()
	body_hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_hbox.add_theme_constant_override("separation", 0)
	root_vbox.add_child(body_hbox)

	# Linke Seitenleiste
	var links_panel: PanelContainer = PanelContainer.new()
	links_panel.custom_minimum_size = Vector2(262.0, 0.0)
	links_panel.add_theme_stylebox_override("panel", GartenTheme.box(GartenTheme.panel_farbe(), GartenTheme.rand_farbe(), 0, 1, 12, 12))
	body_hbox.add_child(links_panel)

	var links_scroll: ScrollContainer = ScrollContainer.new()
	links_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	links_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	links_panel.add_child(links_scroll)

	_links_vbox = VBoxContainer.new()
	_links_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_links_vbox.add_theme_constant_override("separation", 8)
	links_scroll.add_child(_links_vbox)

	# Mittlerer Canvas-Container mit schwebenden Pills
	var canvas_host: Control = Control.new()
	canvas_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	canvas_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_hbox.add_child(canvas_host)

	_canvas = GartenCanvas.new()
	_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_canvas.plan = _plan
	_canvas.datenbank = _datenbank
	canvas_host.add_child(_canvas)

	# Schwebende Toast-Meldung oben mittig im Canvas
	var toast_anchor: CenterContainer = CenterContainer.new()
	toast_anchor.set_anchors_preset(Control.PRESET_TOP_WIDE)
	toast_anchor.offset_top = 14.0
	toast_anchor.offset_bottom = 54.0
	toast_anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas_host.add_child(toast_anchor)

	_toast_panel = PanelContainer.new()
	_toast_panel.visible = false
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.add_theme_stylebox_override("panel", GartenTheme.schatten_box(GartenTheme.panel_farbe(), GartenTheme.akzent(), 99, 14, 18, 8))
	_toast_lbl = Label.new()
	GartenTheme.style_label(_toast_lbl, 13, false, GartenTheme.akzent())
	_toast_panel.add_child(_toast_lbl)
	toast_anchor.add_child(_toast_panel)

	# Rechte Inspector-Seitenleiste
	var rechts_panel: PanelContainer = PanelContainer.new()
	rechts_panel.custom_minimum_size = Vector2(356.0, 0.0)
	rechts_panel.add_theme_stylebox_override("panel", GartenTheme.box(GartenTheme.panel_farbe(), GartenTheme.rand_farbe(), 0, 1, 14, 14))
	body_hbox.add_child(rechts_panel)

	var rechts_scroll: ScrollContainer = ScrollContainer.new()
	rechts_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rechts_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rechts_panel.add_child(rechts_scroll)

	_rechts_vbox = VBoxContainer.new()
	_rechts_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rechts_vbox.add_theme_constant_override("separation", 10)
	rechts_scroll.add_child(_rechts_vbox)

	# --- UNTERE STATUSLEISTE ---
	var status_panel: PanelContainer = PanelContainer.new()
	status_panel.custom_minimum_size = Vector2(0.0, 32.0)
	status_panel.add_theme_stylebox_override("panel", GartenTheme.box(GartenTheme.panel_farbe(), GartenTheme.rand_farbe(), 0, 1, 14, 5))
	root_vbox.add_child(status_panel)

	var status_hb: HBoxContainer = HBoxContainer.new()
	status_hb.add_theme_constant_override("separation", 16)
	status_panel.add_child(status_hb)

	_status_hint_lbl = Label.new()
	_status_hint_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	GartenTheme.style_label(_status_hint_lbl, 12, true)
	status_hb.add_child(_status_hint_lbl)

	_cursor_cm_lbl = Label.new()
	_cursor_cm_lbl.text = "X: 0 cm   Y: 0 cm"
	GartenTheme.style_label(_cursor_cm_lbl, 12, false)
	status_hb.add_child(_cursor_cm_lbl)


func _verbinde_canvas_signale() -> void:
	_canvas.objekt_ausgewaehlt.connect(func(_id: String) -> void:
		_baue_rechte_leiste()
		_baue_linke_leiste()
	)
	_canvas.objekt_geaendert.connect(func(id: String, live_nur: bool) -> void:
		if live_nur:
			_sync_inspector_werte(id)
		else:
			_baue_rechte_leiste()
			_baue_linke_leiste()
	)
	_canvas.objekt_erstellt.connect(func(obj: Dictionary) -> void:
		_plan.objekte.append(obj)
		var neue_id: String = String(obj.get("id", ""))
		_canvas.ausgewaehltes_objekt_id = neue_id
		_canvas.werkzeug = GartenObjektFactory.WERKZEUG_AUSWAHL
		_canvas.queue_redraw()
		_zeige_toast("%s hinzugefügt (%d × %d cm)" % [String(obj.get("name", "Objekt")), int(roundf((obj["groesse"] as Vector2).x)), int(roundf((obj["groesse"] as Vector2).y))])
		_baue_linke_leiste()
		_baue_rechte_leiste()
		_aktualisiere_status_hinweis()
	)
	_canvas.beet_geoeffnet.connect(func(_beet_id: String) -> void:
		_baue_linke_leiste()
		_baue_rechte_leiste()
		_aktualisiere_status_hinweis()
	)
	_canvas.beet_geschlossen.connect(func() -> void:
		_baue_linke_leiste()
		_baue_rechte_leiste()
		_aktualisiere_status_hinweis()
	)
	_canvas.pflanze_platziert.connect(_on_pflanze_platziert)
	_canvas.pflanze_ausgewaehlt.connect(func(_beet_id: String, _inst_id: String) -> void:
		_baue_rechte_leiste()
	)
	_canvas.pflanze_verschoben.connect(func(_beet_id: String, _inst_id: String, lokal_pos: Vector2, live_nur: bool) -> void:
		if live_nur:
			if _insp_pfl_x != null and _insp_pfl_y != null:
				_sync_ui_aktiv = true
				_insp_pfl_x.value = roundf(lokal_pos.x)
				_insp_pfl_y.value = roundf(lokal_pos.y)
				_sync_ui_aktiv = false
		else:
			_baue_rechte_leiste()
	)
	_canvas.cursor_cm_geaendert.connect(func(p: Vector2) -> void:
		_cursor_cm_lbl.text = "X: %d cm   Y: %d cm" % [int(roundf(p.x)), int(roundf(p.y))]
	)
	_canvas.zoom_geaendert.connect(func(z: float) -> void:
		_zoom_lbl.text = "%d%%" % int(roundf(z * 100.0))
	)
	_canvas.loeschen_angefordert.connect(_on_loeschen_shortcut)


# --- Header & Toast ---

func _aktualisiere_header() -> void:
	_plan_titel_lbl.text = "·  " + _plan.plan_name
	_groesse_badge_lbl.text = "%d × %d cm" % [int(roundf(_plan.breite_cm)), int(roundf(_plan.laenge_cm))]


func _zeige_toast(text: String) -> void:
	_toast_lbl.text = text
	_toast_panel.visible = true
	_toast_timer = 3.2


func _aktualisiere_status_hinweis() -> void:
	if not _canvas.aktives_beet_id.is_empty():
		if _canvas.werkzeug == GartenObjektFactory.WERKZEUG_PFLANZEN and not _canvas.aktive_pflanze_id.is_empty():
			var p: PflanzeEintrag = _datenbank.finde_nach_id(_canvas.aktive_pflanze_id)
			var pname: String = p.pflanzen_name if p != null else "Pflanze"
			_status_hint_lbl.text = "Beet-Modus: Klicke ins Beet, um %s zu pflanzen  ·  Esc beendet Pflanz-Werkzeug  ·  Mausrad zum Zoomen" % pname
		else:
			_status_hint_lbl.text = "Beet-Modus: Pflanze anklicken für Steckbrief & Position  ·  Ziehen zum Verschieben  ·  Esc oder Klick außerhalb = Übersicht"
	elif _canvas.werkzeug != GartenObjektFactory.WERKZEUG_AUSWAHL:
		_status_hint_lbl.text = "Zeichnen (%s): Auf der Fläche ziehen oder einfach klicken für Standardgröße  ·  Esc zum Abbrechen" % GartenObjektFactory.typ_label(_canvas.werkzeug)
	else:
		_status_hint_lbl.text = "Auswählen & Ziehen zum Bewegen  ·  Ecken ziehen für Maße  ·  Klick auf Pflanzbeet = Heranzoomen & Bepflanzen  ·  Rechtsklick/Mittelklick = Verschieben"


# --- LINKE LEISTE ---

func _baue_linke_leiste() -> void:
	for c: Node in _links_vbox.get_children():
		c.queue_free()
	_werkzeug_buttons.clear()
	_pflanze_palette_vbox = null
	_beet_auswahl_btn = null

	if not _canvas.aktives_beet_id.is_empty():
		_baue_linke_beet_palette()
	else:
		_baue_linke_garten_werkzeuge()


func _baue_linke_garten_werkzeuge() -> void:
	_links_vbox.add_child(GartenTheme.mache_sektion_titel("Werkzeug"))

	var auswahl_btn: Button = _mache_tool_button("Auswählen & Verschieben", GartenObjektFactory.WERKZEUG_AUSWAHL, GartenTheme.akzent())
	_links_vbox.add_child(auswahl_btn)

	_links_vbox.add_child(_mache_abstand(4.0))
	_links_vbox.add_child(GartenTheme.mache_sektion_titel("Pflanzbereiche"))
	_links_vbox.add_child(_mache_tool_button("Pflanzbeet / Hochbeet", GartenObjektFactory.TYP_PFLANZBEET, GartenObjektFactory.standard_farbe(GartenObjektFactory.TYP_PFLANZBEET)))
	_links_vbox.add_child(_mache_tool_button("Grünfläche / Rasen", GartenObjektFactory.TYP_GRUENFLAECHE, GartenObjektFactory.standard_farbe(GartenObjektFactory.TYP_GRUENFLAECHE)))

	_links_vbox.add_child(_mache_abstand(4.0))
	_links_vbox.add_child(GartenTheme.mache_sektion_titel("Bauwerke & Steine"))
	_links_vbox.add_child(_mache_tool_button("Hütte / Gebäude", GartenObjektFactory.TYP_HUETTE, GartenObjektFactory.standard_farbe(GartenObjektFactory.TYP_HUETTE)))
	_links_vbox.add_child(_mache_tool_button("Terrasse", GartenObjektFactory.TYP_TERRASSE, GartenObjektFactory.standard_farbe(GartenObjektFactory.TYP_TERRASSE)))
	_links_vbox.add_child(_mache_tool_button("Mauer", GartenObjektFactory.TYP_MAUER, GartenObjektFactory.standard_farbe(GartenObjektFactory.TYP_MAUER)))
	_links_vbox.add_child(_mache_tool_button("Steinplatte", GartenObjektFactory.TYP_STEINPLATTE, GartenObjektFactory.standard_farbe(GartenObjektFactory.TYP_STEINPLATTE)))
	_links_vbox.add_child(_mache_tool_button("Stein", GartenObjektFactory.TYP_STEIN, GartenObjektFactory.standard_farbe(GartenObjektFactory.TYP_STEIN)))

	_links_vbox.add_child(_mache_abstand(8.0))
	_links_vbox.add_child(HSeparator.new())
	_links_vbox.add_child(_mache_abstand(4.0))

	var elem_head: HBoxContainer = HBoxContainer.new()
	var elem_lbl: Label = GartenTheme.mache_sektion_titel("Elemente (%d)" % _plan.objekte.size())
	elem_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	elem_head.add_child(elem_lbl)
	_links_vbox.add_child(elem_head)

	# Umgekehrte Reihenfolge (oberstes zuerst)
	for i: int in range(_plan.objekte.size() - 1, -1, -1):
		var obj: Dictionary = _plan.objekte[i]
		var obj_id: String = String(obj.get("id", ""))
		var typ: String = String(obj.get("typ", ""))
		var aktiv: bool = (obj_id == _canvas.ausgewaehltes_objekt_id)
		var btn: Button = Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.clip_text = true
		var gr: Vector2 = obj.get("groesse", Vector2.ZERO) as Vector2
		var icon_dot: String = "■ " if typ != GartenObjektFactory.TYP_STEIN else "● "
		btn.text = "%s%s  (%d×%d)" % [icon_dot, String(obj.get("name", "Objekt")), int(roundf(gr.x)), int(roundf(gr.y))]
		GartenTheme.style_button(btn, "werkzeug_aktiv" if aktiv else "ghost", 7, 10, 5, 12)
		var id_copy: String = obj_id
		var typ_copy: String = typ
		btn.pressed.connect(func() -> void:
			_canvas.werkzeug = GartenObjektFactory.WERKZEUG_AUSWAHL
			_canvas.ausgewaehltes_objekt_id = id_copy
			_canvas.queue_redraw()
			_baue_linke_leiste()
			_baue_rechte_leiste()
		)
		# Kleines Extra: bei Pflanzbeet Direkt-Button zum Öffnen
		if typ_copy == GartenObjektFactory.TYP_PFLANZBEET:
			var row: HBoxContainer = HBoxContainer.new()
			row.add_theme_constant_override("separation", 4)
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(btn)
			var open_b: Button = Button.new()
			open_b.text = "Öffnen"
			GartenTheme.style_button(open_b, "neutral", 6, 8, 4, 11)
			open_b.pressed.connect(func() -> void:
				_canvas.zoome_auf_beet(id_copy, true)
			)
			row.add_child(open_b)
			_links_vbox.add_child(row)
		else:
			_links_vbox.add_child(btn)


func _mache_tool_button(label_txt: String, tool_id: String, swatch_col: Color) -> Button:
	var btn: Button = Button.new()
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.custom_minimum_size = Vector2(0.0, 38.0)
	var aktiv: bool = (_canvas.werkzeug == tool_id)
	GartenTheme.style_button(btn, "werkzeug_aktiv" if aktiv else "neutral", 9, 10, 6, 13)

	var hb: HBoxContainer = HBoxContainer.new()
	hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hb.add_theme_constant_override("separation", 10)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(hb)

	var pad_l: Control = Control.new()
	pad_l.custom_minimum_size = Vector2(6.0, 0.0)
	pad_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(pad_l)

	var sw: PanelContainer = PanelContainer.new()
	sw.custom_minimum_size = Vector2(16.0, 16.0)
	sw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rad: int = 8 if tool_id == GartenObjektFactory.TYP_STEIN else 4
	sw.add_theme_stylebox_override("panel", GartenTheme.box(swatch_col, Color(1.0, 1.0, 1.0, 0.25), rad, 1, 0, 0))
	hb.add_child(sw)

	var lbl: Label = Label.new()
	lbl.text = label_txt
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	GartenTheme.style_label(lbl, 13, false)
	hb.add_child(lbl)

	btn.pressed.connect(func() -> void:
		_canvas.werkzeug = tool_id
		_canvas.queue_redraw()
		_baue_linke_leiste()
		_aktualisiere_status_hinweis()
	)
	_werkzeug_buttons[tool_id] = btn
	return btn


func _baue_linke_beet_palette() -> void:
	var beet: Dictionary = _canvas.finde_objekt(_canvas.aktives_beet_id)
	var zurueck_beet_btn: Button = Button.new()
	zurueck_beet_btn.text = "← Zurück zur Übersicht"
	GartenTheme.style_button(zurueck_beet_btn, "neutral", 9, 12, 9, 13)
	zurueck_beet_btn.pressed.connect(func() -> void:
		_canvas.verlasse_beet_modus(true)
	)
	_links_vbox.add_child(zurueck_beet_btn)

	if not beet.is_empty():
		var gr: Vector2 = beet.get("groesse", Vector2.ZERO) as Vector2
		var info_card: PanelContainer = PanelContainer.new()
		var akz_info: Color = GartenTheme.akzent()
		info_card.add_theme_stylebox_override("panel", GartenTheme.box(Color(akz_info.r, akz_info.g, akz_info.b, 0.14), akz_info, 8, 1, 12, 10))
		var iv: VBoxContainer = VBoxContainer.new()
		iv.add_theme_constant_override("separation", 2)
		info_card.add_child(iv)
		var bn: Label = Label.new()
		bn.text = String(beet.get("name", "Pflanzbeet"))
		GartenTheme.style_label(bn, 15, false)
		iv.add_child(bn)
		var bm: Label = Label.new()
		var anz: int = (beet.get("pflanzen", []) as Array).size()
		bm.text = "%d × %d cm  ·  %d Pflanzen" % [int(roundf(gr.x)), int(roundf(gr.y)), anz]
		GartenTheme.style_label(bm, 12, true)
		iv.add_child(bm)
		_links_vbox.add_child(info_card)

	var abst_btn: Button = Button.new()
	abst_btn.text = "Abstandskreise anzeigen" if _canvas.zeige_abstaende else "Abstandskreise aus"
	GartenTheme.style_button(abst_btn, "werkzeug_aktiv" if _canvas.zeige_abstaende else "neutral", 8, 10, 6, 12)
	abst_btn.pressed.connect(func() -> void:
		_canvas.zeige_abstaende = not _canvas.zeige_abstaende
		_canvas.queue_redraw()
		_baue_linke_leiste()
	)
	_links_vbox.add_child(abst_btn)

	_links_vbox.add_child(_mache_abstand(4.0))
	_links_vbox.add_child(GartenTheme.mache_sektion_titel("Pflanze auswählen & setzen"))

	var suche: LineEdit = LineEdit.new()
	suche.text = _pflanzen_suche_text
	suche.placeholder_text = "Pflanze filtern..."
	suche.clear_button_enabled = true
	GartenTheme.style_input(suche, 10, 6, 13)
	suche.text_changed.connect(func(t: String) -> void:
		_pflanzen_suche_text = t
		_fuelle_pflanzen_palette()
	)
	_links_vbox.add_child(suche)

	_beet_auswahl_btn = Button.new()
	_beet_auswahl_btn.text = "Auswahl / Verschieben"
	GartenTheme.style_button(_beet_auswahl_btn, "werkzeug_aktiv" if _canvas.werkzeug == GartenObjektFactory.WERKZEUG_AUSWAHL else "neutral", 8, 10, 6, 12)
	_beet_auswahl_btn.pressed.connect(func() -> void:
		_canvas.werkzeug = GartenObjektFactory.WERKZEUG_AUSWAHL
		_canvas.aktive_pflanze_id = ""
		_canvas.queue_redraw()
		_baue_linke_leiste()
		_aktualisiere_status_hinweis()
	)
	_links_vbox.add_child(_beet_auswahl_btn)

	_pflanze_palette_vbox = VBoxContainer.new()
	_pflanze_palette_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pflanze_palette_vbox.add_theme_constant_override("separation", 8)
	_links_vbox.add_child(_pflanze_palette_vbox)
	_fuelle_pflanzen_palette()

	var db_shortcut: Button = Button.new()
	db_shortcut.text = "+ Pflanzen-Datenbank verwalten"
	GartenTheme.style_button(db_shortcut, "primaer", 8, 12, 8, 12)
	db_shortcut.pressed.connect(func() -> void: _oeffne_pflanzen_datenbank(""))
	_links_vbox.add_child(_mache_abstand(4.0))
	_links_vbox.add_child(db_shortcut)


func _fuelle_pflanzen_palette() -> void:
	if _pflanze_palette_vbox == null:
		return
	for c: Node in _pflanze_palette_vbox.get_children():
		c.queue_free()

	var filter: String = _pflanzen_suche_text.to_lower().strip_edges()
	var treffer: int = 0
	for eintrag: PflanzeEintrag in _datenbank.eintraege:
		if eintrag == null:
			continue
		if not filter.is_empty() and not eintrag.pflanzen_name.to_lower().contains(filter):
			continue
		treffer += 1
		var aktiv: bool = (_canvas.werkzeug == GartenObjektFactory.WERKZEUG_PFLANZEN and _canvas.aktive_pflanze_id == eintrag.id)
		var card: PanelContainer = PanelContainer.new()
		var akz_p: Color = GartenTheme.akzent()
		var bg: Color = Color(akz_p.r, akz_p.g, akz_p.b, 0.20) if aktiv else GartenTheme.karte_farbe()
		var brd: Color = akz_p if aktiv else GartenTheme.rand_farbe()
		card.add_theme_stylebox_override("panel", GartenTheme.box(bg, brd, 10, 1, 8, 7))
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.tooltip_text = MischkulturService.mache_tooltip_fuer_pflanze(eintrag)
		var pid: String = eintrag.id
		card.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton:
				var mb: InputEventMouseButton = ev as InputEventMouseButton
				if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
					_canvas.aktive_pflanze_id = pid
					_canvas.werkzeug = GartenObjektFactory.WERKZEUG_PFLANZEN
					_canvas.queue_redraw()
					if _beet_auswahl_btn != null:
						GartenTheme.style_button(_beet_auswahl_btn, "neutral", 8, 10, 6, 12)
					_fuelle_pflanzen_palette()
					_aktualisiere_status_hinweis()
		)

		var hb: HBoxContainer = HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(hb)

		var thumb: TextureRect = TextureRect.new()
		thumb.custom_minimum_size = Vector2(40.0, 40.0)
		thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		thumb.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		thumb.texture = GartenDatenbankService.lade_textur(eintrag.bild_pfad)
		hb.add_child(thumb)

		var vb: VBoxContainer = VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.add_theme_constant_override("separation", 2)
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(vb)

		var nl: Label = Label.new()
		nl.text = eintrag.pflanzen_name
		nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		GartenTheme.style_label(nl, 13, false)
		vb.add_child(nl)

		var sl: Label = Label.new()
		sl.text = "Abstand: %d cm" % int(roundf(eintrag.abstand_cm))
		sl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		GartenTheme.style_label(sl, 11, true)
		vb.add_child(sl)

		_pflanze_palette_vbox.add_child(card)

	if treffer == 0:
		var leer: Label = Label.new()
		leer.text = "Keine passende Pflanze gefunden."
		leer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		GartenTheme.style_label(leer, 12, true)
		_pflanze_palette_vbox.add_child(leer)


# --- RECHTE LEISTE (INSPECTOR) ---

func _baue_rechte_leiste() -> void:
	_insp_pos_x = null
	_insp_pos_y = null
	_insp_breite = null
	_insp_laenge = null
	_insp_rot = null
	_insp_pfl_x = null
	_insp_pfl_y = null

	for c: Node in _rechts_vbox.get_children():
		c.queue_free()

	if not _canvas.aktives_beet_id.is_empty():
		var beet: Dictionary = _canvas.finde_objekt(_canvas.aktives_beet_id)
		if not beet.is_empty():
			if not _canvas.ausgewaehlte_pflanze_instanz_id.is_empty():
				_baue_pflanzen_steckbrief_inspector(beet, _canvas.ausgewaehlte_pflanze_instanz_id)
			else:
				_baue_objekt_inspector(beet, true)
			return

	if not _canvas.ausgewaehltes_objekt_id.is_empty():
		var obj: Dictionary = _canvas.finde_objekt(_canvas.ausgewaehltes_objekt_id)
		if not obj.is_empty():
			_baue_objekt_inspector(obj, false)
			return

	_baue_garten_grund_inspector()


func _baue_garten_grund_inspector() -> void:
	var titel: Label = Label.new()
	titel.text = "Garten-Grundeinstellungen"
	GartenTheme.style_label(titel, 17, false)
	_rechts_vbox.add_child(titel)

	var hint: Label = Label.new()
	hint.text = "Alle Änderungen an Länge & Breite siehst du sofort live auf der Zeichenfläche."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	GartenTheme.style_label(hint, 12, true)
	_rechts_vbox.add_child(hint)

	_rechts_vbox.add_child(HSeparator.new())
	_rechts_vbox.add_child(GartenTheme.mache_sektion_titel("Name des Gartens"))
	var name_in: LineEdit = LineEdit.new()
	name_in.text = _plan.plan_name
	GartenTheme.style_input(name_in, 10, 7, 14)
	name_in.text_changed.connect(func(t: String) -> void:
		_plan.plan_name = t
		_aktualisiere_header()
	)
	_rechts_vbox.add_child(name_in)

	_rechts_vbox.add_child(GartenTheme.mache_sektion_titel("Flächengröße (cm)"))
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	_rechts_vbox.add_child(grid)

	var b_lbl: Label = Label.new()
	b_lbl.text = "Breite"
	GartenTheme.style_label(b_lbl, 12, true)
	grid.add_child(b_lbl)

	var l_lbl: Label = Label.new()
	l_lbl.text = "Länge"
	GartenTheme.style_label(l_lbl, 12, true)
	grid.add_child(l_lbl)

	var breite_spin: SpinBox = _mache_cm_spin(_plan.breite_cm, 50.0, 10000.0, 10.0)
	var laenge_spin: SpinBox = _mache_cm_spin(_plan.laenge_cm, 50.0, 10000.0, 10.0)

	var flaeche_lbl: Label = Label.new()
	var update_flaeche: Callable = func() -> void:
		var qm: float = (_plan.breite_cm * _plan.laenge_cm) / 10000.0
		flaeche_lbl.text = "Gesamtfläche: %s m²" % String.num(qm, 2).replace(".", ",")

	breite_spin.value_changed.connect(func(v: float) -> void:
		if _sync_ui_aktiv:
			return
		_plan.breite_cm = v
		_aktualisiere_header()
		update_flaeche.call()
		_canvas.queue_redraw()
	)
	laenge_spin.value_changed.connect(func(v: float) -> void:
		if _sync_ui_aktiv:
			return
		_plan.laenge_cm = v
		_aktualisiere_header()
		update_flaeche.call()
		_canvas.queue_redraw()
	)
	grid.add_child(breite_spin)
	grid.add_child(laenge_spin)

	GartenTheme.style_label(flaeche_lbl, 13, false, GartenTheme.akzent())
	update_flaeche.call()
	_rechts_vbox.add_child(flaeche_lbl)

	# Schnell-Presets
	_rechts_vbox.add_child(GartenTheme.mache_sektion_titel("Schnellgrößen"))
	var presets: GridContainer = GridContainer.new()
	presets.columns = 2
	presets.add_theme_constant_override("h_separation", 8)
	presets.add_theme_constant_override("v_separation", 8)
	_rechts_vbox.add_child(presets)

	var preset_daten: Array[Array] = [
		["6 × 4 m", 600.0, 400.0],
		["8 × 6 m", 800.0, 600.0],
		["10 × 8 m", 1000.0, 800.0],
		["12 × 8 m", 1200.0, 800.0],
	]
	for p: Array in preset_daten:
		var pb: Button = Button.new()
		pb.text = String(p[0])
		pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		GartenTheme.style_button(pb, "neutral", 7, 10, 6, 12)
		var bw: float = float(p[1])
		var bl: float = float(p[2])
		pb.pressed.connect(func() -> void:
			_plan.breite_cm = bw
			_plan.laenge_cm = bl
			_sync_ui_aktiv = true
			breite_spin.value = bw
			laenge_spin.value = bl
			_sync_ui_aktiv = false
			_aktualisiere_header()
			update_flaeche.call()
			_canvas.ansicht_einpassen(true)
		)
		presets.add_child(pb)

	_rechts_vbox.add_child(_mache_abstand(6.0))
	_rechts_vbox.add_child(HSeparator.new())
	_rechts_vbox.add_child(GartenTheme.mache_sektion_titel("Übersicht"))

	var anzahl_beete: int = 0
	var anzahl_pflanzen: int = 0
	var anzahl_gruen: int = 0
	for o: Dictionary in _plan.objekte:
		var t: String = String(o.get("typ", ""))
		if t == GartenObjektFactory.TYP_PFLANZBEET:
			anzahl_beete += 1
			anzahl_pflanzen += (o.get("pflanzen", []) as Array).size()
		elif t == GartenObjektFactory.TYP_GRUENFLAECHE:
			anzahl_gruen += 1

	var stats_card: PanelContainer = PanelContainer.new()
	stats_card.add_theme_stylebox_override("panel", GartenTheme.box(GartenTheme.karte_farbe(), GartenTheme.rand_farbe(), 10, 1, 12, 10))
	var sv: VBoxContainer = VBoxContainer.new()
	sv.add_theme_constant_override("separation", 6)
	stats_card.add_child(sv)
	sv.add_child(_mache_stat_zeile("Objekte gesamt", str(_plan.objekte.size())))
	sv.add_child(_mache_stat_zeile("Pflanzbeete", str(anzahl_beete)))
	sv.add_child(_mache_stat_zeile("Gesetzte Pflanzen", str(anzahl_pflanzen)))
	sv.add_child(_mache_stat_zeile("Grünflächen", str(anzahl_gruen)))
	sv.add_child(_mache_stat_zeile("Arten in Datenbank", str(_datenbank.eintraege.size())))
	_rechts_vbox.add_child(stats_card)


func _baue_objekt_inspector(obj: Dictionary, im_beet_modus: bool) -> void:
	var obj_id: String = String(obj.get("id", ""))
	var typ: String = String(obj.get("typ", ""))
	var ist_beet: bool = (typ == GartenObjektFactory.TYP_PFLANZBEET)

	var kopf: HBoxContainer = HBoxContainer.new()
	kopf.add_theme_constant_override("separation", 8)
	kopf.add_child(GartenTheme.mache_badge(GartenObjektFactory.typ_label(typ), GartenTheme.akzent() if ist_beet else GartenObjektFactory.standard_farbe(typ).lightened(0.25)))
	_rechts_vbox.add_child(kopf)

	if ist_beet and not im_beet_modus:
		var oeffnen_btn: Button = Button.new()
		oeffnen_btn.text = "Beet öffnen & bepflanzen"
		GartenTheme.style_button(oeffnen_btn, "primaer", 9, 14, 10, 14)
		oeffnen_btn.pressed.connect(func() -> void:
			_canvas.zoome_auf_beet(obj_id, true)
		)
		_rechts_vbox.add_child(oeffnen_btn)

	_rechts_vbox.add_child(GartenTheme.mache_sektion_titel("Bezeichnung"))
	var name_in: LineEdit = LineEdit.new()
	name_in.text = String(obj.get("name", ""))
	GartenTheme.style_input(name_in, 10, 7, 14)
	name_in.text_changed.connect(func(t: String) -> void:
		obj["name"] = t
		_canvas.queue_redraw()
		if im_beet_modus:
			_baue_linke_leiste()
	)
	_rechts_vbox.add_child(name_in)

	# Maße in cm
	var gr: Vector2 = obj.get("groesse", Vector2(100.0, 100.0)) as Vector2
	var pos: Vector2 = obj.get("pos", Vector2.ZERO) as Vector2
	var rot: float = float(obj.get("rotation_deg", 0.0))

	_rechts_vbox.add_child(GartenTheme.mache_sektion_titel("Maße (cm)"))
	var m_grid: GridContainer = GridContainer.new()
	m_grid.columns = 2
	m_grid.add_theme_constant_override("h_separation", 8)
	m_grid.add_theme_constant_override("v_separation", 6)
	_rechts_vbox.add_child(m_grid)

	var l_b: Label = Label.new()
	l_b.text = "Breite"
	GartenTheme.style_label(l_b, 12, true)
	m_grid.add_child(l_b)

	var l_l: Label = Label.new()
	l_l.text = "Länge"
	GartenTheme.style_label(l_l, 12, true)
	m_grid.add_child(l_l)

	_insp_breite = _mache_cm_spin(gr.x, 10.0, 5000.0, 5.0)
	_insp_laenge = _mache_cm_spin(gr.y, 10.0, 5000.0, 5.0)
	_insp_breite.value_changed.connect(func(v: float) -> void:
		if _sync_ui_aktiv:
			return
		var g: Vector2 = obj.get("groesse", Vector2(100.0, 100.0)) as Vector2
		obj["groesse"] = Vector2(v, g.y)
		_canvas.queue_redraw()
	)
	_insp_laenge.value_changed.connect(func(v: float) -> void:
		if _sync_ui_aktiv:
			return
		var g: Vector2 = obj.get("groesse", Vector2(100.0, 100.0)) as Vector2
		obj["groesse"] = Vector2(g.x, v)
		_canvas.queue_redraw()
	)
	m_grid.add_child(_insp_breite)
	m_grid.add_child(_insp_laenge)

	_rechts_vbox.add_child(GartenTheme.mache_sektion_titel("Position & Drehung"))
	var p_grid: GridContainer = GridContainer.new()
	p_grid.columns = 2
	p_grid.add_theme_constant_override("h_separation", 8)
	p_grid.add_theme_constant_override("v_separation", 6)
	_rechts_vbox.add_child(p_grid)

	var l_x: Label = Label.new()
	l_x.text = "X (cm)"
	GartenTheme.style_label(l_x, 12, true)
	p_grid.add_child(l_x)
	var l_y: Label = Label.new()
	l_y.text = "Y (cm)"
	GartenTheme.style_label(l_y, 12, true)
	p_grid.add_child(l_y)

	_insp_pos_x = _mache_cm_spin(pos.x, -500.0, 10000.0, 5.0)
	_insp_pos_y = _mache_cm_spin(pos.y, -500.0, 10000.0, 5.0)
	_insp_pos_x.value_changed.connect(func(v: float) -> void:
		if _sync_ui_aktiv:
			return
		var p: Vector2 = obj.get("pos", Vector2.ZERO) as Vector2
		obj["pos"] = Vector2(v, p.y)
		_canvas.queue_redraw()
	)
	_insp_pos_y.value_changed.connect(func(v: float) -> void:
		if _sync_ui_aktiv:
			return
		var p: Vector2 = obj.get("pos", Vector2.ZERO) as Vector2
		obj["pos"] = Vector2(p.x, v)
		_canvas.queue_redraw()
	)
	p_grid.add_child(_insp_pos_x)
	p_grid.add_child(_insp_pos_y)

	if not ist_beet:
		var rot_hb: HBoxContainer = HBoxContainer.new()
		rot_hb.add_theme_constant_override("separation", 8)
		var l_r: Label = Label.new()
		l_r.text = "Drehung:"
		l_r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		GartenTheme.style_label(l_r, 12, true)
		rot_hb.add_child(l_r)
		_insp_rot = SpinBox.new()
		_insp_rot.min_value = -180.0
		_insp_rot.max_value = 180.0
		_insp_rot.step = 5.0
		_insp_rot.value = rot
		_insp_rot.suffix = " °"
		_insp_rot.custom_minimum_size = Vector2(120.0, 32.0)
		_insp_rot.value_changed.connect(func(v: float) -> void:
			if _sync_ui_aktiv:
				return
			obj["rotation_deg"] = v
			_canvas.queue_redraw()
		)
		rot_hb.add_child(_insp_rot)
		_rechts_vbox.add_child(rot_hb)

	# Stil für Pflanzbeet
	if ist_beet:
		_rechts_vbox.add_child(GartenTheme.mache_sektion_titel("Beet-Stil"))
		var stil_opt: OptionButton = OptionButton.new()
		stil_opt.add_item("Hochbeet (Holzrahmen)", 0)
		stil_opt.add_item("Bodenbeet (Erde)", 1)
		var akt_stil: String = String(obj.get("stil", "hochbeet"))
		stil_opt.selected = 0 if akt_stil == "hochbeet" else 1
		GartenTheme.style_button(stil_opt, "neutral", 7, 10, 6, 13)
		stil_opt.item_selected.connect(func(idx: int) -> void:
			obj["stil"] = "hochbeet" if idx == 0 else "bodenbeet"
			_canvas.queue_redraw()
		)
		_rechts_vbox.add_child(stil_opt)

	# Farbe
	var f_hb: HBoxContainer = HBoxContainer.new()
	f_hb.add_theme_constant_override("separation", 8)
	var fl: Label = Label.new()
	fl.text = "Erdfarbe:" if ist_beet else "Farbe:"
	fl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	GartenTheme.style_label(fl, 12, true)
	f_hb.add_child(fl)
	var f_pick: ColorPickerButton = ColorPickerButton.new()
	f_pick.edit_alpha = false
	f_pick.custom_minimum_size = Vector2(120.0, 32.0)
	f_pick.color = obj.get("farbe", GartenObjektFactory.standard_farbe(typ)) as Color
	f_pick.color_changed.connect(func(c: Color) -> void:
		obj["farbe"] = c
		_canvas.queue_redraw()
	)
	f_hb.add_child(f_pick)
	_rechts_vbox.add_child(f_hb)

	# Pflanzenliste im Beet
	if ist_beet:
		_rechts_vbox.add_child(HSeparator.new())
		var p_liste: Array = obj.get("pflanzen", [])
		_rechts_vbox.add_child(GartenTheme.mache_sektion_titel("Im Beet gepflanzt (%d)" % p_liste.size()))
		if p_liste.is_empty():
			var leer: Label = Label.new()
			leer.text = "Noch keine Pflanzen gesetzt. Öffne das Beet und wähle links eine Pflanze aus!"
			leer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			GartenTheme.style_label(leer, 12, true)
			_rechts_vbox.add_child(leer)
		else:
			for item: Variant in p_liste:
				if not (item is Dictionary):
					continue
				var pd: Dictionary = item as Dictionary
				var e: PflanzeEintrag = _datenbank.finde_nach_id(String(pd.get("pflanze_id", "")))
				var pb: Button = Button.new()
				pb.alignment = HORIZONTAL_ALIGNMENT_LEFT
				var ppos: Vector2 = pd.get("pos", Vector2.ZERO) as Vector2
				pb.text = "%s  (%d, %d cm)" % [e.pflanzen_name if e != null else "Unbekannt", int(roundf(ppos.x)), int(roundf(ppos.y))]
				GartenTheme.style_button(pb, "ghost", 7, 10, 5, 12)
				var inst_copy: String = String(pd.get("instanz_id", ""))
				pb.pressed.connect(func() -> void:
					if _canvas.aktives_beet_id != obj_id:
						_canvas.zoome_auf_beet(obj_id, true)
					_canvas.ausgewaehlte_pflanze_instanz_id = inst_copy
					_canvas.queue_redraw()
					_baue_rechte_leiste()
				)
				_rechts_vbox.add_child(pb)

	# Ebenen & Aktionen
	if not im_beet_modus:
		_rechts_vbox.add_child(HSeparator.new())
		_rechts_vbox.add_child(GartenTheme.mache_sektion_titel("Ebene & Aktionen"))
		var layer_hb: HBoxContainer = HBoxContainer.new()
		layer_hb.add_theme_constant_override("separation", 8)
		_rechts_vbox.add_child(layer_hb)

		var vor_btn: Button = Button.new()
		vor_btn.text = "Nach vorn"
		vor_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		GartenTheme.style_button(vor_btn, "neutral", 7, 8, 6, 12)
		vor_btn.pressed.connect(func() -> void: _verschiebe_ebene(obj_id, 1))
		layer_hb.add_child(vor_btn)

		var zur_btn: Button = Button.new()
		zur_btn.text = "Nach hinten"
		zur_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		GartenTheme.style_button(zur_btn, "neutral", 7, 8, 6, 12)
		zur_btn.pressed.connect(func() -> void: _verschiebe_ebene(obj_id, -1))
		layer_hb.add_child(zur_btn)

		var dup_btn: Button = Button.new()
		dup_btn.text = "Duplizieren"
		GartenTheme.style_button(dup_btn, "neutral", 7, 12, 7, 13)
		dup_btn.pressed.connect(func() -> void:
			var kopie: Dictionary = GartenObjektFactory.kopiere_objekt(obj)
			_plan.objekte.append(kopie)
			_canvas.ausgewaehltes_objekt_id = String(kopie["id"])
			_canvas.queue_redraw()
			_baue_linke_leiste()
			_baue_rechte_leiste()
		)
		_rechts_vbox.add_child(dup_btn)

		var del_btn: Button = Button.new()
		del_btn.text = "Objekt löschen"
		GartenTheme.style_button(del_btn, "gefahr", 7, 12, 7, 13)
		del_btn.pressed.connect(func() -> void: _loesche_objekt(obj_id))
		_rechts_vbox.add_child(del_btn)


func _baue_pflanzen_steckbrief_inspector(beet: Dictionary, inst_id: String) -> void:
	var p_dict: Dictionary = {}
	var liste: Array = beet.get("pflanzen", [])
	for item: Variant in liste:
		if item is Dictionary and String((item as Dictionary).get("instanz_id", "")) == inst_id:
			p_dict = item as Dictionary
			break
	if p_dict.is_empty():
		_baue_objekt_inspector(beet, true)
		return

	var p_id: String = String(p_dict.get("pflanze_id", ""))
	var eintrag: PflanzeEintrag = _datenbank.finde_nach_id(p_id)
	var analyse: Dictionary = MischkulturService.analysiere_beet_nachbarn(beet, inst_id, _datenbank)

	var zur_btn: Button = Button.new()
	zur_btn.text = "← Beet-Eigenschaften"
	GartenTheme.style_button(zur_btn, "ghost", 7, 10, 5, 12)
	zur_btn.pressed.connect(func() -> void:
		_canvas.ausgewaehlte_pflanze_instanz_id = ""
		_canvas.queue_redraw()
		_baue_rechte_leiste()
	)
	_rechts_vbox.add_child(zur_btn)

	if eintrag == null:
		var fehlt: Label = Label.new()
		fehlt.text = "Pflanze wurde aus der Datenbank entfernt."
		fehlt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		GartenTheme.style_label(fehlt, 13, true)
		_rechts_vbox.add_child(fehlt)
	else:
		# Kompakter Kopfbereich (Bild + Name + Abstand)
		var h_top: HBoxContainer = HBoxContainer.new()
		h_top.add_theme_constant_override("separation", 10)
		_rechts_vbox.add_child(h_top)

		var img: TextureRect = TextureRect.new()
		img.custom_minimum_size = Vector2(58.0, 58.0)
		img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		img.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		img.texture = GartenDatenbankService.lade_textur(eintrag.bild_pfad)
		h_top.add_child(img)

		var title_v: VBoxContainer = VBoxContainer.new()
		title_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_v.alignment = BoxContainer.ALIGNMENT_CENTER
		title_v.add_theme_constant_override("separation", 3)
		h_top.add_child(title_v)

		var nm: Label = Label.new()
		nm.text = eintrag.pflanzen_name
		GartenTheme.style_label(nm, 17, false)
		title_v.add_child(nm)

		title_v.add_child(GartenTheme.mache_badge("Abstand: %d cm" % int(roundf(eintrag.abstand_cm)), eintrag.farbe))

		# Zufriedenheits-Karte direkt sichtbar (ruhig & kompakt)
		var score: int = int(analyse.get("score", 50))
		var s_status: String = String(analyse.get("status", MischkulturService.STATUS_NEUTRAL))
		var s_col: Color = GartenTheme.AKZENT_ERNTE if s_status == MischkulturService.STATUS_GUT else (GartenTheme.AKZENT_GEFAHR if s_status == MischkulturService.STATUS_SCHLECHT else GartenTheme.AKZENT_AUSSAAT)

		var sat_card: PanelContainer = PanelContainer.new()
		sat_card.add_theme_stylebox_override("panel", GartenTheme.box(Color(s_col.r, s_col.g, s_col.b, 0.13), Color(s_col.r, s_col.g, s_col.b, 0.50), 8, 1, 10, 8))
		_rechts_vbox.add_child(sat_card)

		var sat_v: VBoxContainer = VBoxContainer.new()
		sat_v.add_theme_constant_override("separation", 5)
		sat_card.add_child(sat_v)

		var sat_h: HBoxContainer = HBoxContainer.new()
		sat_v.add_child(sat_h)
		var sat_lbl: Label = Label.new()
		sat_lbl.text = "Zufriedenheit: " + String(analyse.get("label", "Neutral"))
		sat_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		GartenTheme.style_label(sat_lbl, 12, false)
		sat_h.add_child(sat_lbl)
		var sat_val: Label = Label.new()
		sat_val.text = "%d%%" % score
		GartenTheme.style_label(sat_val, 13, false, s_col)
		sat_h.add_child(sat_val)

		var bar: ProgressBar = ProgressBar.new()
		bar.min_value = 0.0
		bar.max_value = 100.0
		bar.value = float(score)
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0.0, 7.0)
		bar.add_theme_stylebox_override("background", GartenTheme.box(GartenTheme.basis_bg(), Color.TRANSPARENT, 99, 0, 0, 0))
		bar.add_theme_stylebox_override("fill", GartenTheme.box(s_col, Color.TRANSPARENT, 99, 0, 0, 0))
		sat_v.add_child(bar)

		var sat_sum: Label = Label.new()
		var n_gut: int = int(analyse.get("gute", 0))
		var n_schl: int = int(analyse.get("schlechte", 0))
		var n_eng: int = int(analyse.get("zu_eng", 0))
		var sum_txt: String = "%d gut · %d kritisch" % [n_gut, n_schl]
		if n_eng > 0:
			sum_txt += " · %d zu eng" % n_eng
		sat_sum.text = sum_txt
		GartenTheme.style_label(sat_sum, 11, true)
		sat_v.add_child(sat_sum)

		# Aufgeräumte Reiter: Info | Nachbarn | Passt dazu | Zeiten
		var tabs: TabContainer = TabContainer.new()
		tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		GartenTheme.style_tabs(tabs, 12, 11, 7, 12)
		_rechts_vbox.add_child(tabs)

		# --- Tab 1: Info (Standort + Klima + Beschreibung) ---
		var tab_info: VBoxContainer = VBoxContainer.new()
		tab_info.name = "Info"
		tab_info.add_theme_constant_override("separation", 8)
		tabs.add_child(tab_info)

		tab_info.add_child(_mache_klima_zeile("Sonne", eintrag.sonne, GartenTheme.AKZENT_AUSSAAT))
		tab_info.add_child(_mache_klima_zeile("Wasser", eintrag.wasser, Color("#38bdf8")))
		tab_info.add_child(_mache_klima_zeile("Temperatur", eintrag.temperatur, Color("#ef7d57")))

		if not eintrag.beschreibung.is_empty():
			tab_info.add_child(HSeparator.new())
			var desc: Label = Label.new()
			desc.text = eintrag.beschreibung
			desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			GartenTheme.style_label(desc, 12, true)
			tab_info.add_child(desc)

		# --- Tab 2: Nachbarn (live im aktuellen Beet) ---
		var tab_nb: VBoxContainer = VBoxContainer.new()
		tab_nb.name = "Nachbarn"
		tab_nb.add_theme_constant_override("separation", 6)
		tabs.add_child(tab_nb)

		var nb_liste: Array = analyse.get("nachbarn", [])
		if nb_liste.is_empty():
			var leer_nb: Label = Label.new()
			leer_nb.text = "Aktuell keine anderen Pflanzen in unmittelbarer Nähe."
			leer_nb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			GartenTheme.style_label(leer_nb, 12, true)
			tab_nb.add_child(leer_nb)
		else:
			var nb_hint: Label = Label.new()
			nb_hint.text = "Über einen Namen fahren für die Begründung."
			GartenTheme.style_label(nb_hint, 11, true)
			tab_nb.add_child(nb_hint)
			for nb_var: Variant in nb_liste:
				if not (nb_var is Dictionary):
					continue
				var nb: Dictionary = nb_var as Dictionary
				var st: String = String(nb.get("status", MischkulturService.STATUS_NEUTRAL))
				var dot_c: Color = GartenTheme.AKZENT_ERNTE if st == MischkulturService.STATUS_GUT else (GartenTheme.AKZENT_GEFAHR if st == MischkulturService.STATUS_SCHLECHT else GartenTheme.text_sekundaer())
				var tag_txt: String = "Gut" if st == MischkulturService.STATUS_GUT else ("Kritisch" if st == MischkulturService.STATUS_SCHLECHT else "Neutral")
				if bool(nb.get("zu_eng", false)):
					tag_txt += " · eng"
				var nb_btn: Button = Button.new()
				nb_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
				nb_btn.text = "%s  ·  %d cm (%s)" % [String(nb.get("name", "?")), int(roundf(float(nb.get("dist_cm", 0.0)))), tag_txt]
				var grund_tip: String = String(nb.get("grund", ""))
				if bool(nb.get("zu_eng", false)):
					grund_tip += "\nHinweis: Sehr geringer Abstand zur Nachbarpflanze."
				nb_btn.tooltip_text = grund_tip
				GartenTheme.style_button(nb_btn, "neutral", 6, 8, 5, 11)
				nb_btn.add_theme_color_override("font_color", dot_c.lightened(0.22) if not GartenTheme.ist_hell() else dot_c.darkened(0.22))
				var target_inst: String = String(nb.get("instanz_id", ""))
				nb_btn.pressed.connect(func() -> void:
					_canvas.ausgewaehlte_pflanze_instanz_id = target_inst
					_canvas.queue_redraw()
					_baue_rechte_leiste()
				)
				tab_nb.add_child(nb_btn)

		# --- Tab 3: Passt dazu (Mischkultur-Empfehlungen mit Hover-Beschreibung) ---
		var tab_empf: VBoxContainer = VBoxContainer.new()
		tab_empf.name = "Passt dazu"
		tab_empf.add_theme_constant_override("separation", 6)
		tabs.add_child(tab_empf)

		var empf: Dictionary = MischkulturService.sammle_empfehlungen(eintrag, _datenbank)
		var emp_hint: Label = Label.new()
		emp_hint.text = "Maus über einen Namen halten für Details."
		GartenTheme.style_label(emp_hint, 11, true)
		tab_empf.add_child(emp_hint)

		tab_empf.add_child(GartenTheme.mache_sektion_titel("Gute Nachbarn"))
		var gute_liste: Array = empf.get("gute", [])
		if gute_liste.is_empty():
			var lg: Label = Label.new()
			lg.text = "Keine hinterlegt."
			GartenTheme.style_label(lg, 11, true)
			tab_empf.add_child(lg)
		else:
			for g_var: Variant in gute_liste:
				if g_var is Dictionary:
					tab_empf.add_child(_mache_partner_zeile(g_var as Dictionary, true))

		var schl_liste: Array = empf.get("schlechte", [])
		if not schl_liste.is_empty():
			tab_empf.add_child(_mache_abstand(4.0))
			tab_empf.add_child(GartenTheme.mache_sektion_titel("Vermeiden"))
			for s_var: Variant in schl_liste:
				if s_var is Dictionary:
					tab_empf.add_child(_mache_partner_zeile(s_var as Dictionary, false))

		# --- Tab 4: Zeiten (Vorzucht, Aussaat, Ernte + Kalender) ---
		var tab_zeit: VBoxContainer = VBoxContainer.new()
		tab_zeit.name = "Zeiten"
		tab_zeit.add_theme_constant_override("separation", 8)
		tabs.add_child(tab_zeit)

		tab_zeit.add_child(_mache_zeit_info_zeile("Vorzucht", eintrag.vorzucht_zeitpunkt, GartenTheme.AKZENT_VORZUCHT))
		tab_zeit.add_child(_mache_zeit_info_zeile("Aussaat", eintrag.aussaat_zeitpunkt, GartenTheme.AKZENT_AUSSAAT))
		tab_zeit.add_child(_mache_zeit_info_zeile("Ernte", eintrag.ernte_zeitpunkt, GartenTheme.AKZENT_ERNTE))
		var kal: JahresKalenderBar = JahresKalenderBar.new()
		kal.setze_zeitraeume(eintrag.vorzucht_zeitpunkt, eintrag.aussaat_zeitpunkt, eintrag.ernte_zeitpunkt, false)
		tab_zeit.add_child(kal)

		tabs.current_tab = clampi(_aktiver_steckbrief_tab, 0, tabs.get_tab_count() - 1)
		tabs.tab_changed.connect(func(idx: int) -> void:
			_aktiver_steckbrief_tab = idx
		)

		var edit_db_btn: Button = Button.new()
		edit_db_btn.text = "In Datenbank bearbeiten"
		GartenTheme.style_button(edit_db_btn, "neutral", 6, 12, 7, 13)
		edit_db_btn.pressed.connect(func() -> void: _oeffne_pflanzen_datenbank(eintrag.id))
		_rechts_vbox.add_child(edit_db_btn)

	# Position im Beet
	var ppos: Vector2 = p_dict.get("pos", Vector2.ZERO) as Vector2
	_rechts_vbox.add_child(GartenTheme.mache_sektion_titel("Position im Beet (cm)"))
	var p_grid: GridContainer = GridContainer.new()
	p_grid.columns = 2
	p_grid.add_theme_constant_override("h_separation", 8)
	_rechts_vbox.add_child(p_grid)

	_insp_pfl_x = _mache_cm_spin(ppos.x, 0.0, 2000.0, 1.0)
	_insp_pfl_y = _mache_cm_spin(ppos.y, 0.0, 2000.0, 1.0)
	_insp_pfl_x.value_changed.connect(func(v: float) -> void:
		if _sync_ui_aktiv:
			return
		var cp: Vector2 = p_dict.get("pos", Vector2.ZERO) as Vector2
		p_dict["pos"] = Vector2(v, cp.y)
		_canvas.queue_redraw()
	)
	_insp_pfl_y.value_changed.connect(func(v: float) -> void:
		if _sync_ui_aktiv:
			return
		var cp: Vector2 = p_dict.get("pos", Vector2.ZERO) as Vector2
		p_dict["pos"] = Vector2(cp.x, v)
		_canvas.queue_redraw()
	)
	p_grid.add_child(_insp_pfl_x)
	p_grid.add_child(_insp_pfl_y)

	var del_p_btn: Button = Button.new()
	del_p_btn.text = "Pflanze aus Beet entfernen"
	GartenTheme.style_button(del_p_btn, "gefahr", 6, 12, 8, 13)
	del_p_btn.pressed.connect(func() -> void:
		_loesche_pflanze_aus_beet(String(beet.get("id", "")), inst_id)
	)
	_rechts_vbox.add_child(del_p_btn)


func _mache_klima_zeile(titel: String, wert: String, punkt_col: Color) -> HBoxContainer:
	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	var dot: ColorRect = ColorRect.new()
	dot.custom_minimum_size = Vector2(8.0, 8.0)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.color = punkt_col
	hb.add_child(dot)
	var t_lbl: Label = Label.new()
	t_lbl.text = titel + ":"
	t_lbl.custom_minimum_size = Vector2(74.0, 0.0)
	GartenTheme.style_label(t_lbl, 12, true)
	hb.add_child(t_lbl)
	var w_lbl: Label = Label.new()
	w_lbl.text = wert if not wert.is_empty() else "–"
	w_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	w_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	w_lbl.tooltip_text = titel + ": " + w_lbl.text
	GartenTheme.style_label(w_lbl, 12, false)
	hb.add_child(w_lbl)
	return hb


func _mache_partner_zeile(partner: Dictionary, ist_gut: bool) -> PanelContainer:
	var p_id: String = String(partner.get("id", ""))
	var p_name: String = String(partner.get("name", ""))
	var grund: String = String(partner.get("grund", ""))
	var in_db: bool = bool(partner.get("in_db", false))
	var db_p: PflanzeEintrag = _datenbank.finde_nach_id(p_id) if (in_db and not p_id.is_empty()) else null
	var col: Color = GartenTheme.AKZENT_ERNTE if ist_gut else GartenTheme.AKZENT_GEFAHR

	var card: PanelContainer = PanelContainer.new()
	card.add_theme_stylebox_override("panel", GartenTheme.box(Color(col.r, col.g, col.b, 0.18 if not GartenTheme.ist_hell() else 0.12), Color(col.r, col.g, col.b, 0.56), 6, 1, 10, 7))
	card.tooltip_text = MischkulturService.mache_tooltip_fuer_pflanze(db_p, grund)

	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 7)
	hb.mouse_filter = Control.MOUSE_FILTER_PASS
	card.add_child(hb)

	if db_p != null:
		var th: TextureRect = TextureRect.new()
		th.custom_minimum_size = Vector2(22.0, 22.0)
		th.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		th.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		th.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		th.mouse_filter = Control.MOUSE_FILTER_IGNORE
		th.texture = GartenDatenbankService.lade_textur(db_p.bild_pfad)
		hb.add_child(th)
	else:
		var dot: ColorRect = ColorRect.new()
		dot.custom_minimum_size = Vector2(8.0, 8.0)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.color = col
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(dot)

	var lbl: Label = Label.new()
	lbl.text = p_name
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.clip_text = true
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	GartenTheme.style_label(lbl, 12, false)
	hb.add_child(lbl)

	if ist_gut and in_db and not p_id.is_empty():
		var set_btn: Button = Button.new()
		set_btn.text = "Setzen"
		set_btn.tooltip_text = "Klicke und platziere %s direkt im Beet." % p_name
		GartenTheme.style_button(set_btn, "werkzeug_aktiv", 5, 7, 2, 10)
		set_btn.pressed.connect(func() -> void:
			_canvas.aktive_pflanze_id = p_id
			_canvas.werkzeug = GartenObjektFactory.WERKZEUG_PFLANZEN
			_canvas.queue_redraw()
			_baue_linke_leiste()
			_aktualisiere_status_hinweis()
			_zeige_toast("Klicke ins Beet, um %s zu pflanzen!" % p_name)
		)
		hb.add_child(set_btn)

	return card


func _sync_inspector_werte(obj_id: String) -> void:
	var obj: Dictionary = _canvas.finde_objekt(obj_id)
	if obj.is_empty():
		return
	var gr: Vector2 = obj.get("groesse", Vector2.ZERO) as Vector2
	var pos: Vector2 = obj.get("pos", Vector2.ZERO) as Vector2
	_sync_ui_aktiv = true
	if _insp_breite != null:
		_insp_breite.value = roundf(gr.x)
	if _insp_laenge != null:
		_insp_laenge.value = roundf(gr.y)
	if _insp_pos_x != null:
		_insp_pos_x.value = roundf(pos.x)
	if _insp_pos_y != null:
		_insp_pos_y.value = roundf(pos.y)
	if _insp_rot != null:
		_insp_rot.value = float(obj.get("rotation_deg", 0.0))
	_sync_ui_aktiv = false


# --- Aktionen ---

func _on_pflanze_platziert(beet_id: String, pflanze_id: String, lokal_pos: Vector2) -> void:
	var beet: Dictionary = _canvas.finde_objekt(beet_id)
	if beet.is_empty():
		return
	var liste: Array = beet.get("pflanzen", [])
	var inst_id: String = GartenDatenbankService.generiere_id("inst")
	liste.append({
		"instanz_id": inst_id,
		"pflanze_id": pflanze_id,
		"pos": lokal_pos,
		"notiz": "",
	})
	beet["pflanzen"] = liste
	_canvas.ausgewaehlte_pflanze_instanz_id = inst_id
	_canvas.queue_redraw()
	_baue_linke_leiste()
	_baue_rechte_leiste()
	var e: PflanzeEintrag = _datenbank.finde_nach_id(pflanze_id)
	if e != null:
		_zeige_toast("%s gepflanzt!" % e.pflanzen_name)


func _loesche_pflanze_aus_beet(beet_id: String, inst_id: String) -> void:
	var beet: Dictionary = _canvas.finde_objekt(beet_id)
	if beet.is_empty():
		return
	var liste: Array = beet.get("pflanzen", [])
	for i: int in range(liste.size()):
		if liste[i] is Dictionary and String((liste[i] as Dictionary).get("instanz_id", "")) == inst_id:
			liste.remove_at(i)
			break
	beet["pflanzen"] = liste
	_canvas.ausgewaehlte_pflanze_instanz_id = ""
	_canvas.queue_redraw()
	_baue_linke_leiste()
	_baue_rechte_leiste()


func _loesche_objekt(obj_id: String) -> void:
	var idx: int = _canvas.finde_objekt_index(obj_id)
	if idx < 0:
		return
	_plan.objekte.remove_at(idx)
	if _canvas.ausgewaehltes_objekt_id == obj_id:
		_canvas.ausgewaehltes_objekt_id = ""
	if _canvas.aktives_beet_id == obj_id:
		_canvas.verlasse_beet_modus(true)
	_canvas.queue_redraw()
	_baue_linke_leiste()
	_baue_rechte_leiste()


func _on_loeschen_shortcut() -> void:
	if not _canvas.aktives_beet_id.is_empty():
		if not _canvas.ausgewaehlte_pflanze_instanz_id.is_empty():
			_loesche_pflanze_aus_beet(_canvas.aktives_beet_id, _canvas.ausgewaehlte_pflanze_instanz_id)
	elif not _canvas.ausgewaehltes_objekt_id.is_empty():
		_loesche_objekt(_canvas.ausgewaehltes_objekt_id)


func _verschiebe_ebene(obj_id: String, richtung: int) -> void:
	var idx: int = _canvas.finde_objekt_index(obj_id)
	if idx < 0:
		return
	var ziel: int = clampi(idx + richtung, 0, _plan.objekte.size() - 1)
	if ziel == idx:
		return
	var obj: Dictionary = _plan.objekte[idx]
	_plan.objekte.remove_at(idx)
	_plan.objekte.insert(ziel, obj)
	_canvas.queue_redraw()
	_baue_linke_leiste()


# --- Dialoge ---

func _oeffne_pflanzen_datenbank(vorauswahl_id: String) -> void:
	var dlg: PflanzenDbDialog = PflanzenDbDialog.new()
	dlg.datenbank = _datenbank
	add_child(dlg)
	if not vorauswahl_id.is_empty():
		dlg.oeffne_mit_pflanze(vorauswahl_id)
	dlg.datenbank_geaendert.connect(func() -> void:
		_canvas.runde_textur_cache_leeren()
		_baue_linke_leiste()
		_baue_rechte_leiste()
	)


func _oeffne_neu_dialog() -> void:
	var dlg: GartenSpeicherDialog = GartenSpeicherDialog.new()
	dlg.modus = "neu"
	dlg.aktuelle_breite = _plan.breite_cm
	dlg.aktuelle_laenge = _plan.laenge_cm
	add_child(dlg)
	dlg.neuer_garten_angelegt.connect(func(n: String, bw: float, bl: float) -> void:
		_plan = GartenPlan.new()
		_plan.plan_name = n
		_plan.breite_cm = bw
		_plan.laenge_cm = bl
		_canvas.plan = _plan
		_canvas.aktives_beet_id = ""
		_canvas.ausgewaehltes_objekt_id = ""
		_canvas.ausgewaehlte_pflanze_instanz_id = ""
		_aktualisiere_header()
		_canvas.ansicht_einpassen(true)
		_baue_linke_leiste()
		_baue_rechte_leiste()
		_zeige_toast("Neue Gartenfläche (%d × %d cm) angelegt" % [int(roundf(bw)), int(roundf(bl))])
	)


func _oeffne_speichern_dialog() -> void:
	var dlg: GartenSpeicherDialog = GartenSpeicherDialog.new()
	dlg.modus = "speichern"
	dlg.aktueller_name = _plan.plan_name
	add_child(dlg)
	dlg.garten_speichern_angefordert.connect(func(datei_name: String) -> void:
		_plan.plan_name = datei_name
		var msg: String = SaveManager.save_resource(_plan, "garten", datei_name)
		_aktualisiere_header()
		_zeige_toast(msg)
	)


func _oeffne_laden_dialog() -> void:
	var dlg: GartenSpeicherDialog = GartenSpeicherDialog.new()
	dlg.modus = "laden"
	add_child(dlg)
	dlg.garten_laden_angefordert.connect(func(pfad: String) -> void:
		var res: Resource = ResourceLoader.load(pfad, "", ResourceLoader.CACHE_MODE_IGNORE)
		if res is GartenPlan:
			_plan = res as GartenPlan
			_canvas.plan = _plan
			_canvas.aktives_beet_id = ""
			_canvas.ausgewaehltes_objekt_id = ""
			_canvas.ausgewaehlte_pflanze_instanz_id = ""
			_aktualisiere_header()
			_canvas.ansicht_einpassen(true)
			_baue_linke_leiste()
			_baue_rechte_leiste()
			_zeige_toast("Gartenplan geladen: " + _plan.plan_name)
		else:
			_zeige_toast("Fehler: Datei konnte nicht geladen werden")
	)


# --- Kleine UI-Helfer ---

func _mache_cm_spin(wert: float, min_v: float, max_v: float, step_v: float) -> SpinBox:
	var sb: SpinBox = SpinBox.new()
	sb.min_value = min_v
	sb.max_value = max_v
	sb.step = step_v
	sb.value = wert
	sb.suffix = " cm"
	sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sb.custom_minimum_size = Vector2(0.0, 34.0)
	return sb


func _mache_stat_zeile(label_txt: String, wert_txt: String) -> HBoxContainer:
	var hb: HBoxContainer = HBoxContainer.new()
	var l: Label = Label.new()
	l.text = label_txt
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	GartenTheme.style_label(l, 12, true)
	hb.add_child(l)
	var v: Label = Label.new()
	v.text = wert_txt
	GartenTheme.style_label(v, 13, false)
	hb.add_child(v)
	return hb


func _mache_zeit_info_zeile(titel: String, wert: String, punkt_col: Color) -> HBoxContainer:
	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	var dot: ColorRect = ColorRect.new()
	dot.custom_minimum_size = Vector2(9.0, 9.0)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.color = punkt_col
	hb.add_child(dot)
	var t_lbl: Label = Label.new()
	t_lbl.text = titel + ":"
	t_lbl.custom_minimum_size = Vector2(68.0, 0.0)
	GartenTheme.style_label(t_lbl, 12, true)
	hb.add_child(t_lbl)
	var w_lbl: Label = Label.new()
	w_lbl.text = wert if not wert.is_empty() else "–"
	w_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	w_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	GartenTheme.style_label(w_lbl, 12, false)
	hb.add_child(w_lbl)
	return hb


func _mache_abstand(hoehe: float) -> Control:
	var c: Control = Control.new()
	c.custom_minimum_size = Vector2(0.0, hoehe)
	return c
