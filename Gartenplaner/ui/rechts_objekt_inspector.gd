class_name ObjektInspector
extends VBoxContainer
## Rechte Leiste für ein ausgewähltes Objekt (oder das geöffnete Beet).
## Felder schreiben direkt ins Objekt-Dictionary und melden objekt_geaendert.
## Aktionen (Löschen, Duplizieren, ...) werden nur gemeldet.

signal objekt_geaendert()
signal beet_oeffnen(beet_id: String)
signal pflanze_gewaehlt(beet_id: String, instanz_id: String)
## Dialog "Automatisch bepflanzen" öffnen
signal bepflanzung_angefordert(beet_id: String)
signal ebene_verschieben(objekt_id: String, richtung: int)
signal duplizieren(objekt_id: String)
signal loeschen(objekt_id: String)

const ARTEN_LISTE: PackedScene = preload("res://Gartenplaner/ui/szenen/pflanzen_arten_liste.tscn")

var _obj: Dictionary
var _breite: SpinBox
var _laenge: SpinBox
var _pos_x: SpinBox
var _pos_y: SpinBox
var _drehung: SpinBox


func zeige(obj: Dictionary, datenbank: PflanzenDatenbank, im_beet_modus: bool) -> void:
	_obj = obj
	add_theme_constant_override("separation", 10)
	var obj_id: String = String(obj.get("id", ""))
	var typ: String = String(obj.get("typ", ""))
	var ist_beet: bool = typ == GartenObjektFactory.TYP_PFLANZBEET
	var bepflanzbar: bool = GartenObjektFactory.ist_bepflanzbar(typ)
	var deko: DekoEintrag = datenbank.finde_deko(String(obj.get("deko_id", ""))) if typ == GartenObjektFactory.TYP_DEKO else null

	var badge_farbe: Color = GartenTheme.akzent() if ist_beet else GartenObjektFactory.standard_farbe(typ).lightened(0.25)
	var kopf: HBoxContainer = HBoxContainer.new()
	kopf.add_theme_constant_override("separation", 6)
	kopf.add_child(GartenTheme.mache_badge(GartenObjektFactory.typ_label(typ), badge_farbe))
	if deko != null:
		kopf.add_child(GartenTheme.mache_badge(DekoEintrag.kategorie_text(deko.kategorie), deko.farbe.lightened(0.2)))
	add_child(kopf)

	if bepflanzbar and not im_beet_modus:
		var text: String = "Beet öffnen & bepflanzen" if ist_beet else "Rasen öffnen & bepflanzen"
		var oeffnen: Button = GartenTheme.mache_button(text, "primaer", 14)
		oeffnen.pressed.connect(beet_oeffnen.emit.bind(obj_id))
		add_child(oeffnen)
	if deko != null:
		_baue_deko_info(deko)

	add_child(GartenTheme.mache_sektion_titel("Bezeichnung"))
	var name_feld: LineEdit = GartenTheme.mache_eingabe(String(obj.get("name", "")))
	name_feld.text_changed.connect(_setze_wert.bind("name"))
	add_child(name_feld)

	_baue_masse()
	_baue_sperre(typ)
	if ist_beet:
		_baue_beet_stil()
	_baue_drehung()
	_baue_farbe(ist_beet)

	if bepflanzbar:
		_baue_pflanzenliste(datenbank)
	if not im_beet_modus:
		_baue_aktionen(obj_id)


## Beim Ziehen auf dem Canvas: Felder nachführen, ohne Signale auszulösen.
func synchronisiere() -> void:
	var gr: Vector2 = _obj.get("groesse", Vector2.ZERO) as Vector2
	var pos: Vector2 = _obj.get("pos", Vector2.ZERO) as Vector2
	_breite.set_value_no_signal(roundf(gr.x))
	_laenge.set_value_no_signal(roundf(gr.y))
	_pos_x.set_value_no_signal(roundf(pos.x))
	_pos_y.set_value_no_signal(roundf(pos.y))
	if _drehung != null:
		_drehung.set_value_no_signal(float(_obj.get("rotation_deg", 0.0)))


# --- Abschnitte ---

func _baue_deko_info(deko: DekoEintrag) -> void:
	var karte: PanelContainer = PanelContainer.new()
	karte.add_theme_stylebox_override("panel", GartenTheme.box(GartenTheme.karte_farbe(), GartenTheme.rand_farbe(), 8, 1, 10, 8))
	var spalte: VBoxContainer = VBoxContainer.new()
	spalte.add_theme_constant_override("separation", 6)
	karte.add_child(spalte)
	var zeile: HBoxContainer = HBoxContainer.new()
	zeile.add_theme_constant_override("separation", 10)
	zeile.add_child(DekoVorschau.erstelle(deko, 48.0))
	var texte: VBoxContainer = VBoxContainer.new()
	texte.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texte.add_child(GartenTheme.mache_label(deko.deko_name, 14))
	texte.add_child(GartenTheme.mache_label("Katalog: " + deko.masse_text(), 11, true))
	zeile.add_child(texte)
	spalte.add_child(zeile)
	if not deko.beschreibung.is_empty():
		spalte.add_child(GartenTheme.mache_hinweis(deko.beschreibung))
	if not deko.merkmale.is_empty():
		var fluss: HFlowContainer = HFlowContainer.new()
		fluss.add_theme_constant_override("h_separation", 4)
		fluss.add_theme_constant_override("v_separation", 4)
		for m: String in PflanzenMerkmale.sortiert_mit_abgeleiteten(deko.merkmale):
			fluss.add_child(GartenTheme.mache_badge(PflanzenMerkmale.merkmal_text(m), PflanzenMerkmale.merkmal_farbe(m)))
		spalte.add_child(fluss)
	add_child(karte)

func _baue_masse() -> void:
	var gr: Vector2 = _obj.get("groesse", Vector2(100.0, 100.0)) as Vector2
	var pos: Vector2 = _obj.get("pos", Vector2.ZERO) as Vector2

	add_child(GartenTheme.mache_sektion_titel("Maße (cm)"))
	var masse: GridContainer = GartenTheme.mache_raster(2)
	masse.add_child(GartenTheme.mache_label("Breite", 12, true))
	masse.add_child(GartenTheme.mache_label("Länge", 12, true))
	_breite = GartenTheme.mache_cm_spin(gr.x, 10.0, 5000.0, 5.0)
	_laenge = GartenTheme.mache_cm_spin(gr.y, 10.0, 5000.0, 5.0)
	masse.add_child(_breite)
	masse.add_child(_laenge)
	add_child(masse)

	add_child(GartenTheme.mache_sektion_titel("Position"))
	var position_raster: GridContainer = GartenTheme.mache_raster(2)
	position_raster.add_child(GartenTheme.mache_label("X (cm)", 12, true))
	position_raster.add_child(GartenTheme.mache_label("Y (cm)", 12, true))
	_pos_x = GartenTheme.mache_cm_spin(pos.x, -500.0, 10000.0, 5.0)
	_pos_y = GartenTheme.mache_cm_spin(pos.y, -500.0, 10000.0, 5.0)
	position_raster.add_child(_pos_x)
	position_raster.add_child(_pos_y)
	add_child(position_raster)

	for feld: SpinBox in [_breite, _laenge, _pos_x, _pos_y]:
		feld.value_changed.connect(_on_geometrie.unbind(1))


## Fixieren: Objekt bleibt beim Ziehen liegen, die Ansicht bewegt sich (Rasen ist ab Werk fixiert).
func _baue_sperre(typ: String) -> void:
	var sperre: CheckBox = GartenTheme.mache_checkbox("Position fixieren")
	sperre.button_pressed = GartenObjektFactory.ist_gesperrt(_obj)
	sperre.tooltip_text = "Fixiert lässt sich das Objekt nicht mehr aus Versehen verschieben – Ziehen bewegt dann " \
		+ "die ganze Ansicht. Maße und Position gehen weiter über die Felder oben."
	sperre.toggled.connect(_setze_wert.bind("gesperrt"))
	add_child(sperre)


func _on_geometrie() -> void:
	var neu_gr: Vector2 = Vector2(_breite.value, _laenge.value)
	# Freie Form mitstrecken, damit sie zum neuen Rechteck passt
	if GartenGeometrie.hat_form(_obj):
		GartenGeometrie.strecke_form(_obj, (_obj["form"] as Array).duplicate(), GartenGeometrie.groesse(_obj), neu_gr)
	_obj["groesse"] = neu_gr
	_obj["pos"] = Vector2(_pos_x.value, _pos_y.value)
	objekt_geaendert.emit()


func _baue_drehung() -> void:
	var zeile: HBoxContainer = HBoxContainer.new()
	var lbl: Label = GartenTheme.mache_label("Drehung:", 12, true)
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	zeile.add_child(lbl)
	_drehung = SpinBox.new()
	_drehung.min_value = -180.0
	_drehung.max_value = 180.0
	_drehung.step = 1.0
	_drehung.value = float(_obj.get("rotation_deg", 0.0))
	_drehung.suffix = " °"
	_drehung.custom_minimum_size = Vector2(120.0, 32.0)
	GartenTheme.style_spin_pfeile(_drehung)
	_drehung.value_changed.connect(_setze_wert.bind("rotation_deg"))
	zeile.add_child(_drehung)
	add_child(zeile)


func _baue_beet_stil() -> void:
	add_child(GartenTheme.mache_sektion_titel("Beet-Stil"))
	var stil: OptionButton = OptionButton.new()
	stil.add_item("Hochbeet (Holzrahmen)")
	stil.add_item("Bodenbeet (Erde)")
	stil.selected = 0 if String(_obj.get("stil", "hochbeet")) == "hochbeet" else 1
	GartenTheme.style_button(stil, "neutral", 7, 10, 6, 13)
	stil.item_selected.connect(_on_stil)
	add_child(stil)


func _on_stil(index: int) -> void:
	_setze_wert("hochbeet" if index == 0 else "bodenbeet", "stil")


func _baue_farbe(ist_beet: bool) -> void:
	var zeile: HBoxContainer = HBoxContainer.new()
	var lbl: Label = GartenTheme.mache_label("Erdfarbe:" if ist_beet else "Farbe:", 12, true)
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	zeile.add_child(lbl)
	var auswahl: ColorPickerButton = ColorPickerButton.new()
	auswahl.edit_alpha = false
	auswahl.custom_minimum_size = Vector2(120.0, 32.0)
	auswahl.tooltip_text = "Erdfarbe wählen" if ist_beet else "Farbe wählen"
	auswahl.accessibility_name = auswahl.tooltip_text
	auswahl.color = _obj.get("farbe", GartenObjektFactory.standard_farbe(String(_obj.get("typ", "")))) as Color
	auswahl.color_changed.connect(_setze_wert.bind("farbe"))
	zeile.add_child(auswahl)
	add_child(zeile)


func _baue_pflanzenliste(datenbank: PflanzenDatenbank) -> void:
	var liste: Array = _obj.get("pflanzen", [])
	var beet_id: String = String(_obj.get("id", ""))
	add_child(HSeparator.new())
	add_child(GartenTheme.mache_sektion_titel("Gepflanzt"))
	if liste.is_empty():
		add_child(GartenTheme.mache_hinweis("Noch keine Pflanzen gesetzt. Öffne die Fläche und wähle links eine Pflanze aus – oder lass sie automatisch bepflanzen."))
	else:
		var arten: PflanzenArtenListe = ARTEN_LISTE.instantiate() as PflanzenArtenListe
		add_child(arten)
		arten.zeige(liste, datenbank)
		arten.pflanze_gewaehlt.connect(func(instanz_id: String) -> void: pflanze_gewaehlt.emit(beet_id, instanz_id))
	# Gleiche Aktion wie langes Drücken bzw. Rechtsklick auf das Beet – hier für alle sichtbar
	var auto: Button = GartenTheme.mache_button("Automatisch bepflanzen …", "neutral", 13)
	auto.tooltip_text = "Pflanzen wählen und nach Abstand in Reihen, im Raster oder gemischt setzen lassen"
	auto.pressed.connect(bepflanzung_angefordert.emit.bind(beet_id))
	add_child(auto)


func _baue_aktionen(obj_id: String) -> void:
	add_child(HSeparator.new())
	add_child(GartenTheme.mache_sektion_titel("Ebene & Aktionen"))
	var ebene: HBoxContainer = HBoxContainer.new()
	ebene.add_theme_constant_override("separation", 8)
	for paar: Array in [["Nach vorn", 1], ["Nach hinten", -1]]:
		var btn: Button = GartenTheme.mache_button(String(paar[0]), "neutral", 12)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(ebene_verschieben.emit.bind(obj_id, int(paar[1])))
		ebene.add_child(btn)
	add_child(ebene)

	var dup: Button = GartenTheme.mache_button("Duplizieren")
	dup.pressed.connect(duplizieren.emit.bind(obj_id))
	add_child(dup)
	var weg: Button = GartenTheme.mache_button("Objekt löschen", "gefahr")
	weg.pressed.connect(loeschen.emit.bind(obj_id))
	add_child(weg)


## Für alle einfachen Felder: Wert ins Objekt schreiben und melden.
func _setze_wert(wert: Variant, schluessel: String) -> void:
	_obj[schluessel] = wert
	objekt_geaendert.emit()
