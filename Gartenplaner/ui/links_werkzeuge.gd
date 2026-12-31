class_name GartenWerkzeuge
extends VBoxContainer
## Linke Leiste in der Garten-Übersicht: Werkzeuge zum Zeichnen und Liste aller Elemente.
## Zeigt nur an und meldet Klicks per Signal.

signal werkzeug_gewaehlt(werkzeug: String, pflanze_id: String)
signal objekt_gewaehlt(objekt_id: String)
signal beet_oeffnen(beet_id: String)
signal deko_katalog_gedrueckt()

## Deko-Filter (Suche, Kategorie, Merkmale) bleibt beim Neuaufbau der Leiste erhalten.
## Start mit der ersten Kategorie, damit die Liste in der Leiste kurz bleibt.
static var _deko_filter: DekoFilter = _start_filter()

## Nur die Deko-Liste – wird beim Filtern neu gefüllt, ohne das Suchfeld neu zu bauen.
var _deko_liste: VBoxContainer

var _plan: GartenPlan
var _canvas: GartenCanvas
var _datenbank: PflanzenDatenbank


func zeige(plan: GartenPlan, canvas: GartenCanvas, datenbank: PflanzenDatenbank) -> void:
	_plan = plan
	_canvas = canvas
	_datenbank = datenbank
	GartenTheme.leere(self)
	add_theme_constant_override("separation", 8)

	if TouchAnpassung.aktiv:
		_baue_werkzeuge_kompakt(canvas)
	else:
		_baue_werkzeuge_breit(canvas)

	_baue_deko(datenbank)

	add_child(HSeparator.new())
	add_child(GartenTheme.mache_sektion_titel("Elemente (%d)" % plan.objekte.size()))
	# Oberstes Element (zuletzt gezeichnet) zuerst
	for i: int in range(plan.objekte.size() - 1, -1, -1):
		add_child(_element_zeile(plan.objekte[i], canvas.ausgewaehltes_objekt_id))


func _baue_werkzeuge_breit(canvas: GartenCanvas) -> void:
	add_child(GartenTheme.mache_sektion_titel("Werkzeug"))
	add_child(_werkzeug_knopf(GartenObjektFactory.WERKZEUG_AUSWAHL, "Auswählen & Verschieben", canvas))

	add_child(GartenTheme.mache_sektion_titel("Pflanzbereiche"))
	add_child(_werkzeug_knopf(GartenObjektFactory.TYP_PFLANZBEET, "Pflanzbeet / Hochbeet", canvas))
	add_child(_werkzeug_knopf(GartenObjektFactory.TYP_GRUENFLAECHE, "Grünfläche / Rasen", canvas))

	add_child(GartenTheme.mache_sektion_titel("Bauwerke & Steine"))
	add_child(_werkzeug_knopf(GartenObjektFactory.TYP_HUETTE, "Hütte / Gebäude", canvas))
	add_child(_werkzeug_knopf(GartenObjektFactory.TYP_TERRASSE, "Terrasse", canvas))
	add_child(_werkzeug_knopf(GartenObjektFactory.TYP_MAUER, "Mauer", canvas))
	add_child(_werkzeug_knopf(GartenObjektFactory.TYP_STEINPLATTE, "Steinplatte", canvas))
	add_child(_werkzeug_knopf(GartenObjektFactory.TYP_STEIN, "Stein", canvas))


## Auf Handy/Tablet: dieselben Werkzeuge als Raster mit zwei Spalten und kurzen Namen.
func _baue_werkzeuge_kompakt(canvas: GartenCanvas) -> void:
	add_child(GartenTheme.mache_sektion_titel("Werkzeuge"))
	var auswahl: Button = _werkzeug_knopf(GartenObjektFactory.WERKZEUG_AUSWAHL, "Auswählen", canvas)
	auswahl.tooltip_text = "Auswählen & Verschieben"
	add_child(auswahl)
	var raster: GridContainer = GridContainer.new()
	raster.columns = 2
	raster.add_theme_constant_override("h_separation", 6)
	raster.add_theme_constant_override("v_separation", 6)
	add_child(raster)
	var eintraege: Array[Array] = [
		[GartenObjektFactory.TYP_PFLANZBEET, "Beet", "Pflanzbeet / Hochbeet"],
		[GartenObjektFactory.TYP_GRUENFLAECHE, "Rasen", "Grünfläche / Rasen"],
		[GartenObjektFactory.TYP_HUETTE, "Hütte", "Hütte / Gebäude"],
		[GartenObjektFactory.TYP_TERRASSE, "Terrasse", "Terrasse"],
		[GartenObjektFactory.TYP_MAUER, "Mauer", "Mauer"],
		[GartenObjektFactory.TYP_STEINPLATTE, "Platte", "Steinplatte"],
		[GartenObjektFactory.TYP_STEIN, "Stein", "Stein"],
	]
	for e: Array in eintraege:
		var btn: Button = _werkzeug_knopf(String(e[0]), String(e[1]), canvas)
		btn.tooltip_text = String(e[2])
		btn.clip_text = true
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		raster.add_child(btn)


func _werkzeug_knopf(werkzeug: String, text: String, canvas: GartenCanvas) -> Button:
	var farbe: Color = GartenTheme.akzent() if werkzeug == GartenObjektFactory.WERKZEUG_AUSWAHL else GartenObjektFactory.standard_farbe(werkzeug)
	var symbol: PanelContainer = GartenTheme.mache_farbfeld(farbe, werkzeug == GartenObjektFactory.TYP_STEIN)
	var btn: Button = GartenTheme.mache_listen_button(symbol, text, "", canvas.werkzeug == werkzeug)
	btn.pressed.connect(werkzeug_gewaehlt.emit.bind(werkzeug, ""))
	return btn


static func _start_filter() -> DekoFilter:
	var f: DekoFilter = DekoFilter.new()
	f.kategorie = 0
	return f


## Deko-Katalog: suchen/filtern wie bei den Pflanzen, dann ein Objekt anklicken und auf der Fläche
## aufziehen oder klicken.
func _baue_deko(datenbank: PflanzenDatenbank) -> void:
	add_child(GartenTheme.mache_sektion_titel("Deko & Möbel"))
	var filter_leiste: DekoFilterLeiste = DekoFilterLeiste.new()
	add_child(filter_leiste)
	filter_leiste.zeige(_deko_filter, DekoFilter.vorhandene_merkmale(datenbank.sortierte_deko()), "Suchen...")
	filter_leiste.geaendert.connect(_fuelle_deko_liste)

	_deko_liste = VBoxContainer.new()
	_deko_liste.add_theme_constant_override("separation", 6)
	add_child(_deko_liste)
	_fuelle_deko_liste()
	var verwalten: Button = GartenTheme.mache_button("Deko-Katalog verwalten", "ghost", 12)
	verwalten.pressed.connect(deko_katalog_gedrueckt.emit)
	add_child(verwalten)


func _fuelle_deko_liste() -> void:
	GartenTheme.leere(_deko_liste)
	var liste: VBoxContainer = _deko_liste
	var canvas: GartenCanvas = _canvas
	var anzahl: int = 0
	var letzte_kategorie: int = -1
	# Überschriften nur bei "Alle" ohne Suche – bei einer Suche stehen die besten Treffer oben
	var mit_titeln: bool = _deko_filter.kategorie == DekoFilter.ALLE_KATEGORIEN and not _deko_filter.hat_suche()
	for d: DekoEintrag in _deko_filter.filtere(_datenbank.sortierte_deko()):
		if mit_titeln and d.kategorie != letzte_kategorie:
			letzte_kategorie = d.kategorie
			liste.add_child(GartenTheme.mache_label(DekoEintrag.kategorie_text(d.kategorie), 11, true))
		var aktiv: bool = canvas.werkzeug == GartenObjektFactory.TYP_DEKO and canvas.aktive_deko_id == d.id
		var btn: Button = GartenTheme.mache_listen_button(DekoVorschau.erstelle(d, 34.0), d.deko_name, "%d × %d cm" % [int(roundf(d.breite_cm)), int(roundf(d.tiefe_cm))], aktiv)
		btn.clip_text = true
		btn.tooltip_text = d.beschreibung
		btn.pressed.connect(werkzeug_gewaehlt.emit.bind(GartenObjektFactory.TYP_DEKO, d.id))
		liste.add_child(btn)
		anzahl += 1
	if anzahl == 0:
		liste.add_child(GartenTheme.mache_hinweis("Nichts gefunden."))


func _element_zeile(obj: Dictionary, ausgewaehlt_id: String) -> Control:
	var obj_id: String = String(obj.get("id", ""))
	var typ: String = String(obj.get("typ", ""))
	var gr: Vector2 = obj.get("groesse", Vector2.ZERO) as Vector2
	var punkt: String = "● " if typ == GartenObjektFactory.TYP_STEIN else "■ "

	var btn: Button = GartenTheme.mache_button(
		"%s%s  (%d×%d)" % [punkt, String(obj.get("name", "Objekt")), int(roundf(gr.x)), int(roundf(gr.y))],
		"werkzeug_aktiv" if obj_id == ausgewaehlt_id else "ghost", 12)
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.clip_text = true
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.pressed.connect(objekt_gewaehlt.emit.bind(obj_id))
	if not GartenObjektFactory.ist_bepflanzbar(typ):
		return btn

	# Beete und Rasen bekommen zusätzlich einen "Öffnen"-Knopf
	var zeile: HBoxContainer = HBoxContainer.new()
	zeile.add_theme_constant_override("separation", 4)
	zeile.add_child(btn)
	var oeffnen: Button = GartenTheme.mache_button("Öffnen", "neutral", 11)
	oeffnen.pressed.connect(beet_oeffnen.emit.bind(obj_id))
	zeile.add_child(oeffnen)
	return zeile
