class_name GartenEinstellungen
extends VBoxContainer
## Rechte Leiste, wenn nichts ausgewählt ist: Name & Größe des Gartens plus Übersicht.
## Felder schreiben direkt in den Plan und melden plan_geaendert.

## einpassen = true, wenn die Ansicht neu eingepasst werden soll (Schnellgrößen).
signal plan_geaendert(einpassen: bool)
## "Standort & Pflanzenauswahl…" gedrückt
signal standort_gedrueckt()

const SCHNELLGROESSEN: Array[Vector2] = [
	Vector2(600.0, 400.0), Vector2(800.0, 600.0), Vector2(1000.0, 800.0), Vector2(1200.0, 800.0),
]

var _plan: GartenPlan
var _breite: SpinBox
var _laenge: SpinBox
var _flaeche_lbl: Label


func zeige(plan: GartenPlan, datenbank: PflanzenDatenbank) -> void:
	_plan = plan
	add_theme_constant_override("separation", 10)

	add_child(GartenTheme.mache_label("Garten-Grundeinstellungen", 17))
	add_child(GartenTheme.mache_hinweis("Alle Änderungen an Länge & Breite siehst du sofort live auf der Zeichenfläche."))
	add_child(HSeparator.new())

	add_child(GartenTheme.mache_sektion_titel("Name des Gartens"))
	var name_feld: LineEdit = GartenTheme.mache_eingabe(plan.plan_name)
	name_feld.text_changed.connect(_on_name)
	add_child(name_feld)

	add_child(GartenTheme.mache_sektion_titel("Flächengröße (cm)"))
	var raster: GridContainer = GartenTheme.mache_raster(2)
	raster.add_child(GartenTheme.mache_label("Breite", 12, true))
	raster.add_child(GartenTheme.mache_label("Länge", 12, true))
	_breite = GartenTheme.mache_cm_spin(plan.breite_cm, 50.0, 10000.0, 10.0)
	_laenge = GartenTheme.mache_cm_spin(plan.laenge_cm, 50.0, 10000.0, 10.0)
	_breite.value_changed.connect(_on_groesse.unbind(1))
	_laenge.value_changed.connect(_on_groesse.unbind(1))
	raster.add_child(_breite)
	raster.add_child(_laenge)
	add_child(raster)

	_flaeche_lbl = GartenTheme.mache_label("", 13, false, GartenTheme.akzent())
	add_child(_flaeche_lbl)
	_zeige_flaeche()

	add_child(GartenTheme.mache_sektion_titel("Schnellgrößen"))
	var schnell: GridContainer = GartenTheme.mache_raster(2)
	for groesse: Vector2 in SCHNELLGROESSEN:
		var btn: Button = GartenTheme.mache_button("%d × %d m" % [int(groesse.x / 100.0), int(groesse.y / 100.0)], "neutral", 12)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(_on_schnellgroesse.bind(groesse))
		schnell.add_child(btn)
	add_child(schnell)

	add_child(HSeparator.new())
	add_child(GartenTheme.mache_sektion_titel("Standort"))
	var region: Label = GartenTheme.mache_label(GartenStandort.region_text(), 13)
	region.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(region)
	add_child(GartenTheme.mache_hinweis("Nur passende Pflanzen werden angezeigt." if GartenStandort.nur_passende
		else "Alle Pflanzen werden angezeigt."))
	var standort: Button = GartenTheme.mache_button("Standort & Pflanzenauswahl…", "neutral", 13)
	standort.tooltip_text = "Klimaregion wählen und Pflanzen ein- oder ausblenden"
	standort.pressed.connect(standort_gedrueckt.emit)
	add_child(standort)

	add_child(HSeparator.new())
	add_child(GartenTheme.mache_sektion_titel("Übersicht"))
	add_child(_statistik(plan, datenbank))


func _on_name(text: String) -> void:
	_plan.plan_name = text
	plan_geaendert.emit(false)


func _on_groesse() -> void:
	_plan.breite_cm = _breite.value
	_plan.laenge_cm = _laenge.value
	_zeige_flaeche()
	plan_geaendert.emit(false)


func _on_schnellgroesse(groesse: Vector2) -> void:
	# set_value_no_signal, damit _on_groesse nicht zweimal feuert
	_breite.set_value_no_signal(groesse.x)
	_laenge.set_value_no_signal(groesse.y)
	_plan.breite_cm = groesse.x
	_plan.laenge_cm = groesse.y
	_zeige_flaeche()
	plan_geaendert.emit(true)


func _zeige_flaeche() -> void:
	var qm: float = (_plan.breite_cm * _plan.laenge_cm) / 10000.0
	_flaeche_lbl.text = "Gesamtfläche: %s m²" % String.num(qm, 2).replace(".", ",")


func _statistik(plan: GartenPlan, datenbank: PflanzenDatenbank) -> PanelContainer:
	var beete: int = 0
	var pflanzen: int = 0
	var gruen: int = 0
	for obj: Dictionary in plan.objekte:
		match String(obj.get("typ", "")):
			GartenObjektFactory.TYP_PFLANZBEET:
				beete += 1
				pflanzen += (obj.get("pflanzen", []) as Array).size()
			GartenObjektFactory.TYP_GRUENFLAECHE:
				gruen += 1

	var karte: PanelContainer = PanelContainer.new()
	karte.add_theme_stylebox_override("panel", GartenTheme.box(GartenTheme.karte_farbe(), GartenTheme.rand_farbe(), 10, 1, 12, 10))
	var spalte: VBoxContainer = VBoxContainer.new()
	spalte.add_theme_constant_override("separation", 6)
	karte.add_child(spalte)
	spalte.add_child(GartenTheme.mache_stat_zeile("Objekte gesamt", str(plan.objekte.size())))
	spalte.add_child(GartenTheme.mache_stat_zeile("Pflanzbeete", str(beete)))
	spalte.add_child(GartenTheme.mache_stat_zeile("Gesetzte Pflanzen", str(pflanzen)))
	spalte.add_child(GartenTheme.mache_stat_zeile("Grünflächen", str(gruen)))
	spalte.add_child(GartenTheme.mache_stat_zeile("Arten in Datenbank", str(datenbank.eintraege.size())))
	return karte
