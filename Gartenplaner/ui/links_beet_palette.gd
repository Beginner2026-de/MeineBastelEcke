class_name BeetPalette
extends VBoxContainer
## Linke Leiste im Beet-Modus: Infos zum Beet und Pflanzen zum Setzen.
## Zeigt nur an und meldet Klicks per Signal.

signal beet_verlassen()
signal abstaende_umgeschaltet()
signal werkzeug_gewaehlt(werkzeug: String, pflanze_id: String)
signal datenbank_gedrueckt()

## Bleibt erhalten, auch wenn die Leiste neu aufgebaut wird.
static var _suchtext: String = ""

var _datenbank: PflanzenDatenbank
var _canvas: GartenCanvas
var _liste: VBoxContainer


func zeige(beet: Dictionary, datenbank: PflanzenDatenbank, canvas: GartenCanvas) -> void:
	_datenbank = datenbank
	_canvas = canvas
	GartenTheme.leere(self)
	add_theme_constant_override("separation", 8)

	var zurueck: Button = GartenTheme.mache_button("← Zurück zur Übersicht")
	zurueck.pressed.connect(beet_verlassen.emit)
	add_child(zurueck)
	add_child(_beet_info(beet))

	var abstaende: Button = GartenTheme.mache_button(
		"Abstandskreise anzeigen" if canvas.zeige_abstaende else "Abstandskreise aus",
		"werkzeug_aktiv" if canvas.zeige_abstaende else "neutral", 12)
	abstaende.pressed.connect(abstaende_umgeschaltet.emit)
	add_child(abstaende)

	add_child(GartenTheme.mache_sektion_titel("Pflanze auswählen & setzen"))
	var suche: LineEdit = GartenTheme.mache_eingabe(_suchtext, "Pflanze filtern...", 13)
	suche.clear_button_enabled = true
	suche.text_changed.connect(_on_suche)
	add_child(suche)

	var auswahl_aktiv: bool = canvas.werkzeug == GartenObjektFactory.WERKZEUG_AUSWAHL
	var auswahl: Button = GartenTheme.mache_button("Auswahl / Verschieben", "werkzeug_aktiv" if auswahl_aktiv else "neutral", 12)
	auswahl.pressed.connect(werkzeug_gewaehlt.emit.bind(GartenObjektFactory.WERKZEUG_AUSWAHL, ""))
	add_child(auswahl)

	_liste = VBoxContainer.new()
	_liste.add_theme_constant_override("separation", 8)
	add_child(_liste)
	_fuelle_liste()

	var db: Button = GartenTheme.mache_button("+ Pflanzen-Datenbank verwalten", "primaer", 12)
	db.pressed.connect(datenbank_gedrueckt.emit)
	add_child(db)


func _beet_info(beet: Dictionary) -> PanelContainer:
	var akz: Color = GartenTheme.akzent()
	var karte: PanelContainer = PanelContainer.new()
	karte.add_theme_stylebox_override("panel", GartenTheme.box(Color(akz, 0.14), akz, 8, 1, 12, 10))
	var spalte: VBoxContainer = VBoxContainer.new()
	spalte.add_theme_constant_override("separation", 2)
	karte.add_child(spalte)

	var gr: Vector2 = beet.get("groesse", Vector2.ZERO) as Vector2
	var anzahl: int = (beet.get("pflanzen", []) as Array).size()
	spalte.add_child(GartenTheme.mache_label(String(beet.get("name", "Pflanzbeet")), 15))
	spalte.add_child(GartenTheme.mache_label("%d × %d cm  ·  %d Pflanzen" % [int(roundf(gr.x)), int(roundf(gr.y)), anzahl], 12, true))
	return karte


func _on_suche(text: String) -> void:
	_suchtext = text
	_fuelle_liste()


func _fuelle_liste() -> void:
	GartenTheme.leere(_liste)
	var filter: String = _suchtext.to_lower().strip_edges()
	var treffer: int = 0
	for eintrag: PflanzeEintrag in _datenbank.sortierte_eintraege():
		if not filter.is_empty() and not eintrag.pflanzen_name.to_lower().contains(filter):
			continue
		treffer += 1
		var aktiv: bool = _canvas.werkzeug == GartenObjektFactory.WERKZEUG_PFLANZEN and _canvas.aktive_pflanze_id == eintrag.id
		var bild: TextureRect = GartenTheme.mache_vorschaubild(40.0, eintrag.bild_pfad)
		var btn: Button = GartenTheme.mache_listen_button(bild, eintrag.pflanzen_name, "Abstand: %d cm" % int(roundf(eintrag.abstand_cm)), aktiv)
		btn.tooltip_text = MischkulturService.mache_tooltip_fuer_pflanze(eintrag)
		btn.pressed.connect(werkzeug_gewaehlt.emit.bind(GartenObjektFactory.WERKZEUG_PFLANZEN, eintrag.id))
		_liste.add_child(btn)
	if treffer == 0:
		_liste.add_child(GartenTheme.mache_hinweis("Keine passende Pflanze gefunden."))
