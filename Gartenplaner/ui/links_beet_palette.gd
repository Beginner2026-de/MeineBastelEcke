class_name BeetPalette
extends VBoxContainer
## Linke Leiste, wenn ein Beet oder eine Rasenfläche geöffnet ist: Infos zur Fläche und Pflanzen zum Setzen.
## Zeigt nur an und meldet Klicks per Signal.

signal beet_verlassen()
signal abstaende_umgeschaltet()
signal werkzeug_gewaehlt(werkzeug: String, pflanze_id: String)
signal datenbank_gedrueckt()
signal sortieren_gedrueckt()
signal sortieren_rueckgaengig()

## So viele Pflanzen zeigt die Liste auf einmal (sonst wird das Neuaufbauen träge).
const SEITE: int = 60

## Filter bleiben erhalten, auch wenn die Leiste neu aufgebaut wird: einer für Beete, einer für Rasen.
## Im Rasen stehen anfangs die Bäume oben, im Beet alles.
static var _filter_beet: PflanzenFilter = PflanzenFilter.new()
static var _filter_rasen: PflanzenFilter = PflanzenFilter.new(PflanzenMerkmale.Art.BAEUME)
static var _angezeigt: int = SEITE

var _datenbank: PflanzenDatenbank
var _canvas: GartenCanvas
var _filter: PflanzenFilter
var _liste: VBoxContainer
var _treffer_lbl: Label


## kann_rueckgaengig: Für diese Fläche gibt es eine Sortierung, die man zurücknehmen kann.
func zeige(beet: Dictionary, datenbank: PflanzenDatenbank, canvas: GartenCanvas, kann_rueckgaengig: bool = false) -> void:
	_datenbank = datenbank
	_canvas = canvas
	var ist_rasen: bool = String(beet.get("typ", "")) == GartenObjektFactory.TYP_GRUENFLAECHE
	_filter = _filter_rasen if ist_rasen else _filter_beet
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

	var anzahl: int = (beet.get("pflanzen", []) as Array).size()
	var sortieren: Button = GartenTheme.mache_button("Rasen automatisch sortieren" if ist_rasen else "Beet automatisch sortieren", "primaer", 12)
	sortieren.tooltip_text = "Ordnet die gesetzten Pflanzen platzsparend neu an:\n" \
		+ "Wurzelbereiche berühren sich nicht, Blätter überlappen höchstens 10 %,\n" \
		+ "hohe Pflanzen nicht vor niedrige (oben = Norden), gute Nachbarn nah, schlechte weit weg.\n" \
		+ "Objekte auf der Fläche (Terrasse, Hütte, Beete ...) bleiben frei."
	sortieren.disabled = anzahl < 1
	sortieren.pressed.connect(sortieren_gedrueckt.emit)
	add_child(sortieren)
	if kann_rueckgaengig:
		var zurueck_sort: Button = GartenTheme.mache_button("Sortieren rückgängig", "ghost", 12)
		zurueck_sort.pressed.connect(sortieren_rueckgaengig.emit)
		add_child(zurueck_sort)
	add_child(_legende(ist_rasen))

	add_child(GartenTheme.mache_sektion_titel("Pflanze auswählen & setzen"))
	var filter_leiste: PflanzenFilterLeiste = PflanzenFilterLeiste.new()
	add_child(filter_leiste)
	filter_leiste.zeige(_filter, "Pflanze suchen...")
	filter_leiste.geaendert.connect(_on_filter_geaendert)

	var auswahl_aktiv: bool = canvas.werkzeug == GartenObjektFactory.WERKZEUG_AUSWAHL
	var auswahl: Button = GartenTheme.mache_button("Auswahl / Verschieben", "werkzeug_aktiv" if auswahl_aktiv else "neutral", 12)
	auswahl.pressed.connect(werkzeug_gewaehlt.emit.bind(GartenObjektFactory.WERKZEUG_AUSWAHL, ""))
	add_child(auswahl)

	_treffer_lbl = GartenTheme.mache_label("", 11, true)
	add_child(_treffer_lbl)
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


## Kurze Erklärung der Kreise.
func _legende(ist_rasen: bool) -> VBoxContainer:
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	box.add_child(GartenTheme.mache_hinweis("Gefüllter Kreis: Blätter bzw. Krone, ausgewachsen", 11))
	box.add_child(GartenTheme.mache_hinweis("Gestrichelt: Hauptwurzelbereich (bei Bäumen die Baumscheibe)", 11))
	if ist_rasen:
		box.add_child(GartenTheme.mache_hinweis("Gestrichelter Rahmen: Objekt auf dem Rasen, dort nichts pflanzen (Kronen dürfen darüber)", 11))
	var rot: Label = GartenTheme.mache_hinweis("Rot: zu eng gepflanzt", 11)
	rot.add_theme_color_override("font_color", GartenTheme.AKZENT_GEFAHR)
	box.add_child(rot)
	return box


func _on_filter_geaendert() -> void:
	_angezeigt = SEITE
	_fuelle_liste()


func _mehr_anzeigen() -> void:
	_angezeigt += SEITE
	_fuelle_liste()


func _fuelle_liste() -> void:
	GartenTheme.leere(_liste)
	var treffer: Array[PflanzeEintrag] = _filter.filtere(_datenbank.sortierte_eintraege())
	_treffer_lbl.text = "%d von %d Pflanzen" % [treffer.size(), _datenbank.eintraege.size()]
	for i: int in range(mini(treffer.size(), _angezeigt)):
		_liste.add_child(_pflanzen_knopf(treffer[i]))
	if treffer.is_empty():
		_liste.add_child(GartenTheme.mache_hinweis("Keine passende Pflanze gefunden. Filter zurücksetzen?"))
	elif treffer.size() > _angezeigt:
		var mehr: Button = GartenTheme.mache_button("%d weitere anzeigen" % (treffer.size() - _angezeigt), "ghost", 12)
		mehr.pressed.connect(_mehr_anzeigen)
		_liste.add_child(mehr)


func _pflanzen_knopf(eintrag: PflanzeEintrag) -> Button:
	var aktiv: bool = _canvas.werkzeug == GartenObjektFactory.WERKZEUG_PFLANZEN and _canvas.aktive_pflanze_id == eintrag.id
	var bild: TextureRect = GartenTheme.mache_vorschaubild(40.0, eintrag.bild_pfad)
	var untertitel: String = ""
	if eintrag.ist_gehoelz():
		untertitel = "Krone %s · %s hoch" % [PflanzeEintrag.laenge_text(eintrag.wuchs_breite_cm), PflanzeEintrag.laenge_text(eintrag.wuchs_hoehe_cm)]
	else:
		untertitel = "Abstand %s · %s hoch" % [PflanzeEintrag.laenge_text(eintrag.pflanzabstand_cm()), PflanzeEintrag.laenge_text(eintrag.wuchs_hoehe_cm)]
	var btn: Button = GartenTheme.mache_listen_button(bild, eintrag.pflanzen_name, untertitel, aktiv)
	btn.clip_text = true
	btn.tooltip_text = MischkulturService.mache_tooltip_fuer_pflanze(eintrag)
	btn.pressed.connect(werkzeug_gewaehlt.emit.bind(GartenObjektFactory.WERKZEUG_PFLANZEN, eintrag.id))
	return btn
