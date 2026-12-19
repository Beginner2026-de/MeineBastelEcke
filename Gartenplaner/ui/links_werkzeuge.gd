class_name GartenWerkzeuge
extends VBoxContainer
## Linke Leiste in der Garten-Übersicht: Werkzeuge zum Zeichnen und Liste aller Elemente.
## Zeigt nur an und meldet Klicks per Signal.

signal werkzeug_gewaehlt(werkzeug: String, pflanze_id: String)
signal objekt_gewaehlt(objekt_id: String)
signal beet_oeffnen(beet_id: String)


func zeige(plan: GartenPlan, canvas: GartenCanvas) -> void:
	GartenTheme.leere(self)
	add_theme_constant_override("separation", 8)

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

	add_child(HSeparator.new())
	add_child(GartenTheme.mache_sektion_titel("Elemente (%d)" % plan.objekte.size()))
	# Oberstes Element (zuletzt gezeichnet) zuerst
	for i: int in range(plan.objekte.size() - 1, -1, -1):
		add_child(_element_zeile(plan.objekte[i], canvas.ausgewaehltes_objekt_id))


func _werkzeug_knopf(werkzeug: String, text: String, canvas: GartenCanvas) -> Button:
	var farbe: Color = GartenTheme.akzent() if werkzeug == GartenObjektFactory.WERKZEUG_AUSWAHL else GartenObjektFactory.standard_farbe(werkzeug)
	var symbol: PanelContainer = GartenTheme.mache_farbfeld(farbe, werkzeug == GartenObjektFactory.TYP_STEIN)
	var btn: Button = GartenTheme.mache_listen_button(symbol, text, "", canvas.werkzeug == werkzeug)
	btn.pressed.connect(werkzeug_gewaehlt.emit.bind(werkzeug, ""))
	return btn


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
	if typ != GartenObjektFactory.TYP_PFLANZBEET:
		return btn

	# Beete bekommen zusätzlich einen "Öffnen"-Knopf
	var zeile: HBoxContainer = HBoxContainer.new()
	zeile.add_theme_constant_override("separation", 4)
	zeile.add_child(btn)
	var oeffnen: Button = GartenTheme.mache_button("Öffnen", "neutral", 11)
	oeffnen.pressed.connect(beet_oeffnen.emit.bind(obj_id))
	zeile.add_child(oeffnen)
	return zeile
