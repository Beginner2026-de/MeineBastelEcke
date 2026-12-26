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

	var anzahl: int = (beet.get("pflanzen", []) as Array).size()
	if TouchAnpassung.aktiv:
		_baue_kopf_kompakt(beet, canvas, ist_rasen, anzahl, kann_rueckgaengig)
	else:
		_baue_kopf_breit(beet, canvas, ist_rasen, anzahl, kann_rueckgaengig)

	add_child(GartenTheme.mache_sektion_titel("Pflanze auswählen & setzen"))
	var filter_leiste: PflanzenFilterLeiste = PflanzenFilterLeiste.new()
	add_child(filter_leiste)
	filter_leiste.zeige(_filter, "Pflanze suchen...")
	filter_leiste.geaendert.connect(_on_filter_geaendert)

	var auswahl_aktiv: bool = canvas.werkzeug == GartenObjektFactory.WERKZEUG_AUSWAHL
	var auswahl: Button = GartenTheme.mache_button("Auswahl / Verschieben", "werkzeug_aktiv" if auswahl_aktiv else "neutral", 12)
	auswahl.pressed.connect(werkzeug_gewaehlt.emit.bind(GartenObjektFactory.WERKZEUG_AUSWAHL, ""))
	_treffer_lbl = GartenTheme.mache_label("", 11, true)
	# Lange Zeile ("… wegen Standort ausgeblendet") umbrechen statt die Leiste breiter zu machen
	_treffer_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if TouchAnpassung.aktiv:
		# Trefferzahl und Verschieben-Knopf teilen sich eine Zeile
		auswahl.text = "Verschieben"
		var zeile: HBoxContainer = HBoxContainer.new()
		zeile.add_theme_constant_override("separation", 6)
		add_child(zeile)
		_treffer_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		zeile.add_child(_treffer_lbl)
		zeile.add_child(auswahl)
	else:
		add_child(auswahl)
		add_child(_treffer_lbl)
	_liste = VBoxContainer.new()
	_liste.add_theme_constant_override("separation", 8)
	add_child(_liste)
	_fuelle_liste()

	var db: Button = GartenTheme.mache_button("+ Pflanzen-Datenbank verwalten", "primaer", 12)
	db.pressed.connect(datenbank_gedrueckt.emit)
	add_child(db)


## Am PC: Kopf der Leiste untereinander mit Legende.
func _baue_kopf_breit(beet: Dictionary, canvas: GartenCanvas, ist_rasen: bool, anzahl: int, kann_rueckgaengig: bool) -> void:
	var zurueck: Button = GartenTheme.mache_button("← Zurück zur Übersicht")
	zurueck.pressed.connect(beet_verlassen.emit)
	add_child(zurueck)
	add_child(_beet_info(beet))
	add_child(_abstaende_knopf(canvas, "Abstandskreise ausblenden", "Abstandskreise einblenden"))
	add_child(_sortieren_knopf(ist_rasen, anzahl, "Rasen automatisch sortieren" if ist_rasen else "Beet automatisch sortieren"))
	if kann_rueckgaengig:
		add_child(_rueckgaengig_knopf())
	add_child(_legende(ist_rasen))


## Auf Handy/Tablet: Zurück + Name in einer Zeile, Aktionen als kleine Knöpfe nebeneinander,
## die Legende öffnet sich erst auf Tipp.
func _baue_kopf_kompakt(beet: Dictionary, canvas: GartenCanvas, ist_rasen: bool, anzahl: int, kann_rueckgaengig: bool) -> void:
	var kopf: HBoxContainer = HBoxContainer.new()
	kopf.add_theme_constant_override("separation", 8)
	add_child(kopf)
	var zurueck: Button = GartenTheme.mache_button("←", "neutral", 15)
	zurueck.tooltip_text = "Zurück zur Übersicht"
	zurueck.custom_minimum_size.x = 44.0
	zurueck.pressed.connect(beet_verlassen.emit)
	kopf.add_child(zurueck)
	var texte: VBoxContainer = VBoxContainer.new()
	texte.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texte.alignment = BoxContainer.ALIGNMENT_CENTER
	texte.add_theme_constant_override("separation", 0)
	kopf.add_child(texte)
	var gr: Vector2 = beet.get("groesse", Vector2.ZERO) as Vector2
	var name_lbl: Label = GartenTheme.mache_label(String(beet.get("name", "Pflanzbeet")), 14)
	name_lbl.clip_text = true
	name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	texte.add_child(name_lbl)
	texte.add_child(GartenTheme.mache_label("%d × %d cm · %d Pflanzen" % [int(roundf(gr.x)), int(roundf(gr.y)), anzahl], 11, true))

	var aktionen: HBoxContainer = HBoxContainer.new()
	aktionen.add_theme_constant_override("separation", 6)
	add_child(aktionen)
	var abstaende: Button = _abstaende_knopf(canvas, "Abstände", "Abstände")
	abstaende.tooltip_text = "Abstandskreise ein- und ausblenden"
	aktionen.add_child(abstaende)
	aktionen.add_child(_sortieren_knopf(ist_rasen, anzahl, "Sortieren"))
	var legende_knopf: Button = GartenTheme.mache_button("?", "ghost", 14)
	legende_knopf.tooltip_text = "Was bedeuten die Kreise?"
	legende_knopf.custom_minimum_size.x = 40.0
	aktionen.add_child(legende_knopf)
	for b: Node in aktionen.get_children():
		if b != legende_knopf:
			(b as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if kann_rueckgaengig:
		add_child(_rueckgaengig_knopf())

	var fenster: PopupPanel = PopupPanel.new()
	fenster.add_theme_stylebox_override("panel", GartenTheme.box(GartenTheme.panel_farbe(), GartenTheme.akzent(), 12, 1, 14, 12))
	var inhalt: VBoxContainer = VBoxContainer.new()
	inhalt.add_theme_constant_override("separation", 8)
	inhalt.add_child(GartenTheme.mache_label("Legende", 15))
	inhalt.add_child(_legende(ist_rasen))
	fenster.add_child(inhalt)
	add_child(fenster)
	legende_knopf.pressed.connect(func() -> void:
		var breite: float = 320.0
		inhalt.custom_minimum_size.x = breite - 28.0
		var r: Rect2 = legende_knopf.get_global_rect()
		fenster.popup(Rect2i(Vector2i(int(r.position.x), int(r.end.y) + 4), Vector2i(int(breite), 0)))
		fenster.reset_size.call_deferred())


func _abstaende_knopf(canvas: GartenCanvas, text_an: String, text_aus: String) -> Button:
	var btn: Button = GartenTheme.mache_button(
		text_an if canvas.zeige_abstaende else text_aus,
		"werkzeug_aktiv" if canvas.zeige_abstaende else "neutral", 12)
	btn.pressed.connect(abstaende_umgeschaltet.emit)
	return btn


func _sortieren_knopf(ist_rasen: bool, anzahl: int, text: String) -> Button:
	var btn: Button = GartenTheme.mache_button(text, "primaer", 12)
	btn.tooltip_text = ("Ordnet die Pflanzen auf dem Rasen platzsparend neu an:\n" if ist_rasen else "Ordnet die gesetzten Pflanzen platzsparend neu an:\n") \
		+ "Wurzelbereiche berühren sich nicht, Blätter überlappen höchstens 10 %,\n" \
		+ "hohe Pflanzen nicht vor niedrige (oben = Norden), gute Nachbarn nah, schlechte weit weg.\n" \
		+ "Objekte auf der Fläche (Terrasse, Hütte, Beete ...) bleiben frei."
	btn.disabled = anzahl < 1
	btn.pressed.connect(sortieren_gedrueckt.emit)
	return btn


func _rueckgaengig_knopf() -> Button:
	var btn: Button = GartenTheme.mache_button("Sortieren rückgängig", "ghost", 12)
	btn.pressed.connect(sortieren_rueckgaengig.emit)
	return btn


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
	rot.add_theme_color_override("font_color", GartenTheme.lesbar(GartenTheme.AKZENT_GEFAHR))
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
	var treffer: Array[PflanzeEintrag] = []
	var verborgen: int = 0
	for e: PflanzeEintrag in _filter.filtere(_datenbank.sortierte_eintraege()):
		if GartenStandort.zeigen(e):
			treffer.append(e)
		else:
			verborgen += 1
	_treffer_lbl.text = "%d von %d Pflanzen" % [treffer.size(), _datenbank.eintraege.size()]
	if verborgen > 0:
		_treffer_lbl.text += " · %d wegen Standort ausgeblendet" % verborgen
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
