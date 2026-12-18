class_name GartenSpeicherDialog
extends ColorRect

signal neuer_garten_angelegt(plan_name: String, breite_cm: float, laenge_cm: float)
signal garten_speichern_angefordert(datei_name: String)
signal garten_laden_angefordert(voller_pfad: String)

var modus: String = "speichern" # "neu", "speichern", "laden"
var aktueller_name: String = "Mein Garten"
var aktuelle_breite: float = 800.0
var aktuelle_laenge: float = 600.0

var _name_input: LineEdit
var _breite_spin: SpinBox
var _laenge_spin: SpinBox
var _fehler_lbl: Label
var _liste_vbox: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color(0.02, 0.04, 0.03, 0.68)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_baue_ui()


func _baue_ui() -> void:
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var modal: PanelContainer = PanelContainer.new()
	modal.custom_minimum_size = Vector2(520.0, 260.0 if modus != "laden" else 440.0)
	modal.add_theme_stylebox_override("panel", GartenTheme.schatten_box(GartenTheme.panel_farbe(), GartenTheme.rand_farbe(), 14, 24, 22, 20))
	center.add_child(modal)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	modal.add_child(vbox)

	var titel: Label = Label.new()
	match modus:
		"neu":
			titel.text = "Neue Gartenfläche anlegen"
		"speichern":
			titel.text = "Gartenplan speichern"
		"laden":
			titel.text = "Gartenplan laden"
	GartenTheme.style_label(titel, 20, false)
	vbox.add_child(titel)

	if modus == "neu" or modus == "speichern":
		vbox.add_child(GartenTheme.mache_sektion_titel("Name"))
		_name_input = LineEdit.new()
		_name_input.text = "Neuer Garten" if modus == "neu" else aktueller_name
		_name_input.placeholder_text = "z. B. Vorgarten, Hinterhof..."
		GartenTheme.style_input(_name_input, 10, 8, 15)
		_name_input.text_submitted.connect(func(_t: String) -> void: _on_bestaetigen())
		vbox.add_child(_name_input)

		if modus == "neu":
			var grid: GridContainer = GridContainer.new()
			grid.columns = 2
			grid.add_theme_constant_override("h_separation", 12)
			grid.add_theme_constant_override("v_separation", 6)
			vbox.add_child(grid)

			grid.add_child(GartenTheme.mache_sektion_titel("Breite (cm)"))
			grid.add_child(GartenTheme.mache_sektion_titel("Länge (cm)"))

			_breite_spin = SpinBox.new()
			_breite_spin.min_value = 50.0
			_breite_spin.max_value = 10000.0
			_breite_spin.step = 10.0
			_breite_spin.value = aktuelle_breite
			_breite_spin.suffix = " cm"
			_breite_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			grid.add_child(_breite_spin)

			_laenge_spin = SpinBox.new()
			_laenge_spin.min_value = 50.0
			_laenge_spin.max_value = 10000.0
			_laenge_spin.step = 10.0
			_laenge_spin.value = aktuelle_laenge
			_laenge_spin.suffix = " cm"
			_laenge_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			grid.add_child(_laenge_spin)

		_fehler_lbl = Label.new()
		_fehler_lbl.visible = false
		GartenTheme.style_label(_fehler_lbl, 13, false, GartenTheme.AKZENT_GEFAHR)
		vbox.add_child(_fehler_lbl)

		var btn_row: HBoxContainer = HBoxContainer.new()
		btn_row.add_theme_constant_override("separation", 10)
		btn_row.alignment = BoxContainer.ALIGNMENT_END
		vbox.add_child(btn_row)

		var abbr_btn: Button = Button.new()
		abbr_btn.text = "Abbrechen"
		GartenTheme.style_button(abbr_btn, "neutral", 8, 16, 8, 14)
		abbr_btn.pressed.connect(queue_free)
		btn_row.add_child(abbr_btn)

		var ok_btn: Button = Button.new()
		ok_btn.text = "Fläche anlegen" if modus == "neu" else "Speichern"
		GartenTheme.style_button(ok_btn, "primaer", 8, 18, 8, 14)
		ok_btn.pressed.connect(_on_bestaetigen)
		btn_row.add_child(ok_btn)
		_name_input.grab_focus()
	else:
		var scroll: ScrollContainer = ScrollContainer.new()
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		vbox.add_child(scroll)

		_liste_vbox = VBoxContainer.new()
		_liste_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_liste_vbox.add_theme_constant_override("separation", 8)
		scroll.add_child(_liste_vbox)
		_lade_speicherliste()

		var btn_row2: HBoxContainer = HBoxContainer.new()
		btn_row2.alignment = BoxContainer.ALIGNMENT_END
		vbox.add_child(btn_row2)
		var schliessen_btn: Button = Button.new()
		schliessen_btn.text = "Schließen"
		GartenTheme.style_button(schliessen_btn, "neutral", 8, 16, 8, 14)
		schliessen_btn.pressed.connect(queue_free)
		btn_row2.add_child(schliessen_btn)


func _lade_speicherliste() -> void:
	for c: Node in _liste_vbox.get_children():
		c.queue_free()
	var dateien: PackedStringArray = PackedStringArray()
	if DirAccess.dir_exists_absolute("user://garten/"):
		dateien = SaveManager.get_list_of_speicherstände("garten")
	if dateien.is_empty():
		var leer: Label = Label.new()
		leer.text = "Noch keine gespeicherten Gartenpläne vorhanden."
		GartenTheme.style_label(leer, 14, true)
		_liste_vbox.add_child(leer)
		return

	for voller_pfad: String in dateien:
		if not voller_pfad.ends_with(".tres"):
			continue
		var card: PanelContainer = PanelContainer.new()
		card.add_theme_stylebox_override("panel", GartenTheme.box(GartenTheme.karte_farbe(), GartenTheme.rand_farbe(), 9, 1, 12, 10))
		var hb: HBoxContainer = HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		card.add_child(hb)

		var lbl: Label = Label.new()
		lbl.text = SaveManager.get_name_vom_vollen_speicher_path(voller_pfad).replace(".tres", "")
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		GartenTheme.style_label(lbl, 15, false)
		hb.add_child(lbl)

		var pfad_copy: String = voller_pfad
		var laden_btn: Button = Button.new()
		laden_btn.text = "Laden"
		GartenTheme.style_button(laden_btn, "primaer", 7, 14, 6, 13)
		laden_btn.pressed.connect(func() -> void:
			garten_laden_angefordert.emit(pfad_copy)
			queue_free()
		)
		hb.add_child(laden_btn)

		var del_btn: Button = Button.new()
		del_btn.text = "Löschen"
		GartenTheme.style_button(del_btn, "gefahr", 7, 12, 6, 13)
		del_btn.pressed.connect(func() -> void:
			DirAccess.remove_absolute(pfad_copy)
			_lade_speicherliste()
		)
		hb.add_child(del_btn)

		_liste_vbox.add_child(card)


func _on_bestaetigen() -> void:
	var n: String = _name_input.text.strip_edges()
	if n.length() < 2:
		_fehler_lbl.text = "Bitte gib einen Namen mit mindestens 2 Zeichen ein."
		_fehler_lbl.visible = true
		return
	if modus == "neu":
		neuer_garten_angelegt.emit(n, float(_breite_spin.value), float(_laenge_spin.value))
		queue_free()
	else:
		var sauber: String = n.validate_filename()
		if sauber.is_empty():
			sauber = "Garten"
		garten_speichern_angefordert.emit(sauber)
		queue_free()
