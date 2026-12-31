extends Control
## Gartenplaner – Hauptcontroller (Schaltzentrale).
##
##   ┌───────────────────────── Kopfleiste ─────────────────────────┐
##   │ linke Leiste │          GartenCanvas          │ rechte Leiste │
##   └───────────────────────── Statuszeile ────────────────────────┘
##
##   linke Leiste:  GartenWerkzeuge (Übersicht)  oder  BeetPalette (Beet geöffnet)
##   rechte Leiste: GartenEinstellungen | ObjektInspector | PflanzenSteckbrief
##
## So fließen die Daten – überall gleich:
##   1. Leisten und Canvas melden per Signal, was der Nutzer getan hat.
##   2. Dieses Skript reagiert darauf und ändert den Plan oder den Canvas-Zustand.
##   3. Der Canvas meldet zustand_geaendert  ->  _aktualisiere_leisten() baut die Leisten neu.
##
## Speichern & Laden: SaveManager + gemeinsame Popups (POPUP_ZUM_SPEICHERN / POPUP_ZUM_LADEN).
## Rückgängig: GartenVerlauf merkt sich nach jeder Änderung den Stand (_merke_jetzt / _merke_spaeter).
## Tastenkürzel (Strg+S, Strg+Z …) stehen in _unhandled_key_input.
## Meldungen ins Log: Loggie.

const HAUPTMENUE_SZENE: String = "res://Hauptmenü/hauptmenü.tscn"
const SPEICHER_APP: String = "garten"
const TOAST_DAUER: float = 3.2
## Eingaben in den Leisten (Tippen, SpinBox) werden erst nach dieser Pause zu einem Rückgängig-Schritt.
const MERK_PAUSE: float = 0.6
## Balken "Neue Version verfügbar" unter der Kopfleiste
const UPDATE_HINWEIS: PackedScene = preload("res://UI/update_hinweis/update_hinweis.tscn")
const EINSTELLUNGEN_SZENE: PackedScene = preload("res://settings/settings_scren.tscn")

# Daten
var _plan: GartenPlan
var _datenbank: PflanzenDatenbank
## Offene Einstellungen (hängen am Fenster, nicht am Gartenplaner)
var _einstellungen: Control = null

# Oberfläche
var _kopfleiste: GartenKopfleiste
var _canvas: GartenCanvas
var _links: VBoxContainer
var _rechts: VBoxContainer
## Die gerade gezeigte rechte Ansicht – für das Live-Nachführen beim Ziehen.
var _rechte_ansicht: Control = null
## Seitenleisten (Griff an der Innenkante mit Namen: antippen = einklappen, ziehen = Breite).
## Die rechte Leiste öffnet sich nie von selbst, nur über ihren Griff.
var _links_leiste: GartenSeitenleiste = null
var _rechts_leiste: GartenSeitenleiste = null
var _status_lbl: Label
var _cursor_lbl: Label
var _toast: PanelContainer
var _auswahl_anzeige: AuswahlAnzeige
var _toast_lbl: Label
var _toast_rest: float = 0.0
## Dateiname des geöffneten Speicherstands ("" = noch nie gespeichert, z. B. neuer Garten oder Beispiel).
## Ist einer offen, speichert "Speichern" ohne Nachfrage direkt dorthin.
var _speicher_datei: String = ""
## Nur am PC: Pfad der geöffneten .garten-Datei auf dem Rechner ("" = keine). Ist sie gesetzt, speichert
## "Speichern" dorthin statt in einen Speicherstand der App. Höchstens eins von beiden ist gesetzt.
var _externe_datei: String = ""
const DATEI_DIALOG: PackedScene = preload("res://Gartenplaner/ui/szenen/garten_datei_dialog.tscn")
## Positionen vor dem letzten automatischen Sortieren: {"beet_id": String, "positionen": {instanz_id: Vector2}}
var _sortier_backup: Dictionary = {}
var _verlauf: GartenVerlauf = GartenVerlauf.new()
## > 0: so viele Sekunden noch, bis der Stand für Rückgängig gemerkt wird
var _merk_rest: float = 0.0
## Rechtsklick-Menü auf der Zeichenfläche (nur PC)
var _kontext: PopupMenu = null
enum Kontext { BEPFLANZUNG_PLANEN, BEPFLANZEN, DUPLIZIEREN, NACH_VORN, NACH_HINTEN, LOESCHEN, EINPASSEN, IN_DATENBANK, SORTIEREN, ABSTAENDE, BEET_SCHLIESSEN }


func _ready() -> void:
	# Noch nicht übersetzt: ganz auf Deutsch lassen, statt einzelne gleichlautende Wörter
	# (z. B. "Speichern") aus locale/texte.csv zu übernehmen. Entfernen, sobald die Texte in der CSV stehen.
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_datenbank = GartenDatenbankService.lade_datenbank()
	_plan = _lade_zuletzt_bearbeiteten()
	if _plan == null:
		_plan = _lade_ersten_speicherstand()
	if _plan == null:
		_plan = GartenObjektFactory.erstelle_beispiel_plan()
	_verlauf.zuruecksetzen(_plan)
	_baue_oberflaeche()
	ThemeManager.theme_changed.connect(_on_theme_gewechselt)
	DateiBus.speicherstand_laden_gedrückt.connect(_on_speicherstand_laden)
	Loggie.info("Gartenplaner gestartet (", _datenbank.eintraege.size(), " Pflanzenarten)")
	if _speicher_datei != "" or _externe_datei != "":
		_zeige_toast("Gartenplan geladen: " + _plan.plan_name)


## Start: den Garten öffnen, der zuletzt gespeichert oder geöffnet wurde (Speicherstand oder Datei).
## null, wenn nichts gemerkt ist oder die Datei fehlt – dann gilt die alte Reihenfolge.
func _lade_zuletzt_bearbeiteten() -> GartenPlan:
	var zuletzt: Dictionary = GartenDatei.zuletzt()
	var pfad: String = String(zuletzt.get("pfad", ""))
	match String(zuletzt.get("art", "")):
		GartenDatei.ART_DATEI:
			if not GartenDatei.verfuegbar():
				return null
			var plan: GartenPlan = GartenDatei.lade(pfad)
			if plan != null:
				_externe_datei = pfad
			return plan
		GartenDatei.ART_INTERN:
			var voll: String = SaveManager.pfad_von(SPEICHER_APP, pfad)
			if not FileAccess.file_exists(voll):
				return null
			var plan: GartenPlan = SaveManager.laden(voll) as GartenPlan
			if plan != null:
				_speicher_datei = pfad
			return plan
	return null


## Start: gibt es eigene Gärten, wird direkt der erste der Speicherliste geöffnet (gleiche Reihenfolge
## wie im Laden-Fenster). Nur ohne Speicherstand – oder wenn keiner lesbar ist – kommt der Beispielgarten.
func _lade_ersten_speicherstand() -> GartenPlan:
	for pfad: String in SaveManager.liste(SPEICHER_APP):
		var plan: GartenPlan = SaveManager.laden(pfad) as GartenPlan
		if plan != null:
			_speicher_datei = SaveManager.name_aus_pfad(pfad)
			return plan
	return null


func _process(delta: float) -> void:
	if _merk_rest > 0.0:
		_merk_rest -= delta
		# Während noch gezogen wird, ist die Änderung nicht fertig
		if _merk_rest <= 0.0:
			if _canvas.zieht_gerade():
				_merk_rest = MERK_PAUSE
			else:
				_merke_jetzt()
	if _toast_rest <= 0.0:
		return
	_toast_rest -= delta
	if _toast_rest <= 0.0:
		_toast.visible = false


func _on_theme_gewechselt(_index: int) -> void:
	# Alle Farben stecken in den Styleboxen – am einfachsten alles neu bauen
	GartenTheme.leere(self)
	_baue_oberflaeche()


# =====================================================================
#  AUFBAU
# =====================================================================

func _baue_oberflaeche() -> void:
	var hintergrund: ColorRect = ColorRect.new()
	hintergrund.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hintergrund.color = GartenTheme.canvas_bg()
	add_child(hintergrund)

	var spalte: VBoxContainer = VBoxContainer.new()
	spalte.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	spalte.add_theme_constant_override("separation", 0)
	add_child(spalte)

	_kopfleiste = GartenKopfleiste.new()
	spalte.add_child(_kopfleiste)
	# Neue Version? Als eigene App ist das der einzige Ort, an dem man davon erfährt.
	spalte.add_child(_mache_update_hinweis())

	var mitte: HBoxContainer = HBoxContainer.new()
	mitte.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mitte.add_theme_constant_override("separation", 0)
	spalte.add_child(mitte)
	# Auf Handy/Tablet etwas schmalere Seitenleisten, damit die Zeichenfläche Platz behält
	_links_leiste = _mache_seitenleiste(mitte, "links", 270.0 if TouchAnpassung.aktiv else 262.0)
	_links = _links_leiste.inhalt
	mitte.add_child(_mache_canvas_bereich())
	# Handy/Tablet: Details anfangs zu, damit die Zeichenfläche Platz hat
	_rechts_leiste = _mache_seitenleiste(mitte, "rechts", 340.0 if TouchAnpassung.aktiv else 356.0, not TouchAnpassung.aktiv)
	_rechts = _rechts_leiste.inhalt
	_rechts_leiste.titel = "Details"

	spalte.add_child(_mache_statuszeile())

	_verbinde_signale()
	_kopfleiste.zeige_plan(_plan)
	_kopfleiste.zeige_verlauf(_verlauf.kann_rueckgaengig(), _verlauf.kann_wiederholen())
	_aktualisiere_leisten()
	# Erst nach dem ersten Layout kennt der Canvas seine Größe
	_canvas.ansicht_einpassen.call_deferred(false)


const SEITENLEISTE: PackedScene = preload("res://Gartenplaner/ui/szenen/seitenleiste.tscn")


## Seitenleiste aus szenen/seitenleiste.tscn: höchstens 1/3 der Fensterbreite, per Griff ein-/ausklappbar.
func _mache_seitenleiste(eltern: Control, seite: String, breite: float, start_offen: bool = true) -> GartenSeitenleiste:
	var leiste: GartenSeitenleiste = SEITENLEISTE.instantiate() as GartenSeitenleiste
	leiste.seite = seite
	leiste.breite_standard = breite
	leiste.start_offen = start_offen
	eltern.add_child(leiste)
	return leiste


func _mache_canvas_bereich() -> Control:
	var bereich: Control = Control.new()
	bereich.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bereich.size_flags_vertical = Control.SIZE_EXPAND_FILL

	_canvas = GartenCanvas.new()
	_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_canvas.plan = _plan
	_canvas.datenbank = _datenbank
	bereich.add_child(_canvas)

	# Kurze Meldung oben mittig über dem Canvas (unten liegt die Auswahl-Anzeige).
	# Auf Handy/Tablet seitlich Platz lassen: oben rechts liegt dort "Details".
	var oben: CenterContainer = CenterContainer.new()
	oben.set_anchors_preset(Control.PRESET_TOP_WIDE)
	oben.offset_top = 14.0
	oben.offset_bottom = 54.0
	oben.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bereich.add_child(oben)

	_toast = PanelContainer.new()
	_toast.visible = false
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.add_theme_stylebox_override("panel", GartenTheme.schatten_box(GartenTheme.panel_farbe(), GartenTheme.akzent(), 99, 14, 18, 8))
	_toast_lbl = GartenTheme.mache_label("", 13, false, GartenTheme.akzent())
	_toast.add_child(_toast_lbl)
	oben.add_child(_toast)

	if TouchAnpassung.aktiv:
		bereich.add_child(_mache_zoom_knoepfe())

	# Unten mittig: was ist ausgewählt / welches Werkzeug ist aktiv – mit "Fertig"
	_auswahl_anzeige = (load("res://Gartenplaner/ui/szenen/auswahl_anzeige.tscn") as PackedScene).instantiate() as AuswahlAnzeige
	_auswahl_anzeige.abwaehlen_gedrueckt.connect(_beende_auswahl)
	_auswahl_anzeige.form_gedrueckt.connect(_canvas.setze_form_modus.bind(true))
	_auswahl_anzeige.ecke_loeschen_gedrueckt.connect(_canvas.loesche_form_ecke)
	_auswahl_anzeige.rechteck_gedrueckt.connect(_canvas.setze_rechteck)
	bereich.add_child(_auswahl_anzeige)
	return bereich


## Handy/Tablet: Zoomen auch ohne Zwei-Finger-Geste (Skill ui-design: keine Funktion nur per Geste).
func _mache_zoom_knoepfe() -> VBoxContainer:
	var spalte: VBoxContainer = VBoxContainer.new()
	spalte.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	spalte.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	spalte.grow_vertical = Control.GROW_DIRECTION_BEGIN
	spalte.offset_right = -10.0
	spalte.offset_bottom = -10.0
	spalte.add_theme_constant_override("separation", 6)
	for teil: Array in [["+", 1.25, "Vergrößern"], ["−", 1.0 / 1.25, "Verkleinern"]]:
		var knopf: Button = GartenTheme.mache_button(String(teil[0]), "neutral", 18)
		knopf.tooltip_text = String(teil[2])
		knopf.accessibility_name = String(teil[2])
		knopf.pressed.connect(_canvas.zoom_faktor.bind(float(teil[1])))
		spalte.add_child(knopf)
	return spalte


## Rechte Leiste auf- oder einklappen (wie ein Tipp auf ihren Griff).
func _zeige_details(an: bool) -> void:
	_rechts_leiste.offen = an


## Name auf dem Griff der linken Leiste: zeigt, was gerade darin ist.
func _setze_leisten_titel() -> void:
	if _links_leiste != null:
		_links_leiste.titel = "Pflanzen" if _canvas.ist_beet_modus() else "Werkzeuge"


## Update-Hinweis aus der gemeinsamen Szene, Knöpfe und Text im Stil des Gartenplaners.
func _mache_update_hinweis() -> UpdateHinweis:
	var hinweis: UpdateHinweis = UPDATE_HINWEIS.instantiate() as UpdateHinweis
	# Erst nach _ready (Farben aus der Szene) die eigenen Stile setzen
	hinweis.ready.connect(func() -> void:
		GartenTheme.style_button(hinweis.get_node("%Herunterladen") as Button, "primaer")
		GartenTheme.style_button(hinweis.get_node("%Spaeter") as Button, "neutral")
		GartenTheme.style_button(hinweis.get_node("%Ueberspringen") as Button, "neutral")
		GartenTheme.style_label(hinweis.get_node("%Text") as Label, 15)
		GartenTheme.style_label(hinweis.get_node("%Anleitung") as Label, 13, true)
	)
	return hinweis


func _mache_statuszeile() -> PanelContainer:
	var rahmen: PanelContainer = PanelContainer.new()
	rahmen.custom_minimum_size = Vector2(0.0, 32.0)
	rahmen.add_theme_stylebox_override("panel", GartenTheme.box(GartenTheme.panel_farbe(), GartenTheme.rand_farbe(), 0, 1, 14, 5))
	var zeile: HBoxContainer = HBoxContainer.new()
	zeile.add_theme_constant_override("separation", 16)
	rahmen.add_child(zeile)

	_status_lbl = GartenTheme.mache_label("", 12, true)
	_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Lange Hinweise werden gekürzt, statt das Fenster breiter zu machen
	_status_lbl.clip_text = true
	_status_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	zeile.add_child(_status_lbl)
	_cursor_lbl = GartenTheme.mache_label("X: 0 cm   Y: 0 cm", 12)
	# Ohne Maus gibt es keinen Zeiger, dessen Position man anzeigen könnte
	_cursor_lbl.visible = not TouchAnpassung.aktiv
	zeile.add_child(_cursor_lbl)
	return rahmen


func _verbinde_signale() -> void:
	_kopfleiste.zurueck_gedrueckt.connect(_zurueck_zum_menue)
	_kopfleiste.einstellungen_gedrueckt.connect(_oeffne_einstellungen)
	_kopfleiste.zoom_gedrueckt.connect(_canvas.zoom_faktor)
	_kopfleiste.einpassen_gedrueckt.connect(_einpassen)
	_kopfleiste.fang_geaendert.connect(_on_fang_geaendert)
	_kopfleiste.masse_umgeschaltet.connect(_on_masse_umgeschaltet)
	_kopfleiste.datenbank_gedrueckt.connect(_oeffne_datenbank.bind(""))
	_kopfleiste.uebersicht_gedrueckt.connect(_oeffne_uebersicht)
	_kopfleiste.neu_gedrueckt.connect(_oeffne_neu_dialog)
	_kopfleiste.laden_gedrueckt.connect(_oeffne_laden)
	_kopfleiste.speichern_gedrueckt.connect(_oeffne_speichern)
	_kopfleiste.speichern_unter_gedrueckt.connect(_oeffne_speichern_unter)
	_kopfleiste.datei_speichern_gedrueckt.connect(_oeffne_datei_dialog.bind(true))
	_kopfleiste.datei_oeffnen_gedrueckt.connect(_oeffne_datei_dialog.bind(false))
	_kopfleiste.rueckgaengig_gedrueckt.connect(_rueckgaengig)
	_kopfleiste.wiederholen_gedrueckt.connect(_wiederholen)

	_canvas.zustand_geaendert.connect(_aktualisiere_leisten)
	_canvas.geometrie_geaendert.connect(_on_geometrie_geaendert)
	_canvas.objekt_erstellt.connect(_fuege_objekt_hinzu)
	_canvas.pflanze_platziert.connect(_setze_pflanze)
	_canvas.loeschen_angefordert.connect(_loesche_auswahl)
	_canvas.cursor_cm_geaendert.connect(_zeige_cursor)
	_canvas.zoom_geaendert.connect(_kopfleiste.zeige_zoom)
	_canvas.kontextmenue_angefordert.connect(_zeige_kontextmenue)
	_canvas.per_taste_verschoben.connect(_merke_spaeter)
	_canvas.bepflanzung_angefordert.connect(_oeffne_bepflanzung)


# =====================================================================
#  LEISTEN NEU AUFBAUEN
# =====================================================================

func _aktualisiere_leisten() -> void:
	_setze_leisten_titel()
	_aktualisiere_linke_leiste()
	_aktualisiere_rechte_leiste()
	_aktualisiere_statuszeile()
	_aktualisiere_auswahl_anzeige()


## Unten mittig: aktives Werkzeug hat Vorrang vor der Auswahl (es bestimmt, was ein Tipp bewirkt).
func _aktualisiere_auswahl_anzeige() -> void:
	if _auswahl_anzeige == null:
		return
	var werkzeug: String = _canvas.werkzeug
	if werkzeug == GartenObjektFactory.WERKZEUG_PFLANZEN and not _canvas.aktive_pflanze_id.is_empty():
		var eintrag: PflanzeEintrag = _datenbank.finde_nach_id(_canvas.aktive_pflanze_id)
		if eintrag != null:
			_auswahl_anzeige.zeige("Pflanzen setzen", eintrag.pflanzen_name, eintrag.farbe, "Fertig")
			return
	if werkzeug == GartenObjektFactory.TYP_DEKO:
		var deko: DekoEintrag = _datenbank.finde_deko(_canvas.aktive_deko_id)
		if deko != null:
			_auswahl_anzeige.zeige("Aufstellen", deko.deko_name, deko.farbe, "Fertig")
			return
	if werkzeug != GartenObjektFactory.WERKZEUG_AUSWAHL and werkzeug != GartenObjektFactory.WERKZEUG_PFLANZEN:
		_auswahl_anzeige.zeige("Zeichnen", GartenObjektFactory.typ_label(werkzeug), GartenObjektFactory.standard_farbe(werkzeug), "Fertig")
		return
	if _canvas.ist_beet_modus() and not _canvas.ausgewaehlte_pflanze_instanz_id.is_empty():
		var pflanze: Dictionary = GartenCanvas.finde_pflanze_im_beet(_canvas.finde_objekt(_canvas.aktives_beet_id), _canvas.ausgewaehlte_pflanze_instanz_id)
		var p_eintrag: PflanzeEintrag = _datenbank.finde_nach_id(String(pflanze.get("pflanze_id", "")))
		if p_eintrag != null:
			_auswahl_anzeige.zeige("Ausgewählt", p_eintrag.pflanzen_name, p_eintrag.farbe, "Abwählen")
			return
	var obj: Dictionary = _canvas.finde_objekt(_canvas.ausgewaehltes_objekt_id)
	if not _canvas.ist_beet_modus() and not obj.is_empty():
		var typ: String = String(obj.get("typ", ""))
		var farbe: Color = obj.get("farbe", GartenObjektFactory.standard_farbe(typ)) as Color
		if _canvas.form_modus:
			_auswahl_anzeige.zeige("Form ändern", String(obj.get("name", "Objekt")), farbe, "Fertig")
			_auswahl_anzeige.zeige_form_knoepfe(false, _canvas.kann_ecke_loeschen(), GartenGeometrie.hat_form(obj))
			return
		_auswahl_anzeige.zeige("Ausgewählt", String(obj.get("name", "Objekt")), farbe, "Abwählen")
		_auswahl_anzeige.zeige_form_knoepfe(GartenObjektFactory.kann_form(typ), false, false)
		return
	_auswahl_anzeige.zeige("", "", Color.TRANSPARENT, "")


## "Fertig"/"Abwählen": Werkzeug beenden und Auswahl aufheben – danach verschiebt Ziehen wieder die Ansicht.
func _beende_auswahl() -> void:
	# Im Form-Modus heißt der Knopf "Fertig" und beendet nur das Form-Ändern
	if _canvas.form_modus:
		_canvas.setze_form_modus(false)
		return
	_canvas.setze_werkzeug(GartenObjektFactory.WERKZEUG_AUSWAHL)
	if _canvas.ist_beet_modus():
		_canvas.waehle_pflanze("")
	else:
		_canvas.waehle_objekt("")


func _aktualisiere_linke_leiste() -> void:
	GartenTheme.leere(_links)
	if _canvas.ist_beet_modus():
		var palette: BeetPalette = BeetPalette.new()
		_links.add_child(palette)
		var kann_rueckgaengig: bool = String(_sortier_backup.get("beet_id", "")) == _canvas.aktives_beet_id
		palette.zeige(_canvas.finde_objekt(_canvas.aktives_beet_id), _datenbank, _canvas, kann_rueckgaengig)
		palette.beet_verlassen.connect(_canvas.verlasse_beet_modus.bind(true))
		palette.sortieren_gedrueckt.connect(_sortiere_beet)
		palette.sortieren_rueckgaengig.connect(_sortieren_rueckgaengig)
		palette.abstaende_umgeschaltet.connect(_schalte_abstaende)
		palette.werkzeug_gewaehlt.connect(_on_werkzeug_gewaehlt)
		palette.datenbank_gedrueckt.connect(_oeffne_datenbank.bind(""))
	else:
		var werkzeuge: GartenWerkzeuge = GartenWerkzeuge.new()
		_links.add_child(werkzeuge)
		werkzeuge.zeige(_plan, _canvas, _datenbank)
		werkzeuge.werkzeug_gewaehlt.connect(_on_werkzeug_gewaehlt)
		werkzeuge.deko_katalog_gedrueckt.connect(_oeffne_deko_katalog)
		werkzeuge.objekt_gewaehlt.connect(_waehle_objekt)
		werkzeuge.beet_oeffnen.connect(_canvas.zoome_auf_beet.bind(true))


func _aktualisiere_rechte_leiste() -> void:
	GartenTheme.leere(_rechts)
	var beet: Dictionary = _canvas.finde_objekt(_canvas.aktives_beet_id)
	var auswahl: Dictionary = _canvas.finde_objekt(_canvas.ausgewaehltes_objekt_id)
	var pflanze: Dictionary = GartenCanvas.finde_pflanze_im_beet(beet, _canvas.ausgewaehlte_pflanze_instanz_id)

	# Die Leiste bleibt offen oder zu, wie der Nutzer sie eingestellt hat – eine neue Auswahl ändert das nicht.
	if not pflanze.is_empty():
		_rechte_ansicht = _zeige_steckbrief(beet)
	elif not beet.is_empty():
		_rechte_ansicht = _zeige_objekt_inspector(beet, true)
	elif not auswahl.is_empty():
		_rechte_ansicht = _zeige_objekt_inspector(auswahl, false)
	else:
		_rechte_ansicht = _zeige_garten_einstellungen()


func _zeige_garten_einstellungen() -> Control:
	var ansicht: GartenEinstellungen = GartenEinstellungen.new()
	_rechts.add_child(ansicht)
	ansicht.zeige(_plan, _datenbank)
	ansicht.plan_geaendert.connect(_on_plan_geaendert)
	ansicht.standort_gedrueckt.connect(_oeffne_standort)
	return ansicht


const STANDORT_DIALOG: PackedScene = preload("res://Gartenplaner/ui/szenen/standort_dialog.tscn")


func _oeffne_standort() -> void:
	if _dialog_offen():
		return
	var dialog: StandortDialog = STANDORT_DIALOG.instantiate() as StandortDialog
	dialog.datenbank = _datenbank
	add_child(dialog)
	# Nach dem Schließen (Fertig oder Abbrechen) Listen und Steckbrief neu aufbauen
	dialog.tree_exited.connect(func() -> void:
		if is_inside_tree():
			_aktualisiere_leisten())


func _zeige_objekt_inspector(obj: Dictionary, im_beet_modus: bool) -> Control:
	var ansicht: ObjektInspector = ObjektInspector.new()
	_rechts.add_child(ansicht)
	ansicht.zeige(obj, _datenbank, im_beet_modus)
	ansicht.objekt_geaendert.connect(_on_objekt_bearbeitet)
	ansicht.beet_oeffnen.connect(_canvas.zoome_auf_beet.bind(true))
	ansicht.pflanze_gewaehlt.connect(_waehle_pflanze_in_beet)
	ansicht.bepflanzung_angefordert.connect(_oeffne_bepflanzung)
	ansicht.ebene_verschieben.connect(_verschiebe_ebene)
	ansicht.duplizieren.connect(_dupliziere_objekt)
	ansicht.loeschen.connect(_loesche_objekt)
	return ansicht


func _zeige_steckbrief(beet: Dictionary) -> Control:
	var beet_id: String = String(beet.get("id", ""))
	var inst_id: String = _canvas.ausgewaehlte_pflanze_instanz_id
	var ansicht: PflanzenSteckbrief = PflanzenSteckbrief.new()
	_rechts.add_child(ansicht)
	ansicht.zeige(beet, inst_id, _datenbank)
	ansicht.zurueck_gedrueckt.connect(_canvas.waehle_pflanze.bind(""))
	ansicht.nachbar_gewaehlt.connect(_canvas.waehle_pflanze)
	ansicht.pflanze_setzen.connect(_waehle_pflanzen_werkzeug)
	ansicht.in_datenbank_bearbeiten.connect(_oeffne_datenbank)
	ansicht.position_geaendert.connect(_canvas.queue_redraw)
	ansicht.position_geaendert.connect(_merke_spaeter)
	ansicht.entfernen_gedrueckt.connect(_entferne_pflanze.bind(beet_id, inst_id))
	return ansicht


func _aktualisiere_statuszeile() -> void:
	_status_lbl.text = _status_text_kurz() if TouchAnpassung.aktiv else _status_text()
	_status_lbl.tooltip_text = _status_lbl.text


## Handy/Tablet: ein kurzer Hinweis, der ganz in die Zeile passt (Skill ui-design: kurz statt abgeschnitten).
func _status_text_kurz() -> String:
	if _canvas.ist_beet_modus() and _canvas.werkzeug == GartenObjektFactory.WERKZEUG_PFLANZEN:
		var eintrag: PflanzeEintrag = _datenbank.finde_nach_id(_canvas.aktive_pflanze_id)
		return "Tippen, um %s zu pflanzen" % (eintrag.pflanzen_name if eintrag != null else "die Pflanze")
	if _canvas.ist_beet_modus():
		return "Pflanze antippen = Steckbrief  ·  ziehen = umsetzen"
	if _canvas.werkzeug == GartenObjektFactory.TYP_DEKO:
		return "Tippen zum Aufstellen"
	if _canvas.werkzeug != GartenObjektFactory.WERKZEUG_AUSWAHL:
		return "Ziehen zum Zeichnen, Tippen für Standardgröße"
	return "Beet antippen = bepflanzen  ·  zwei Finger = zoomen"


func _status_text() -> String:
	var flaeche: String = "Rasen" if String(_canvas.finde_objekt(_canvas.aktives_beet_id).get("typ", "")) == GartenObjektFactory.TYP_GRUENFLAECHE else "Beet"
	if _canvas.ist_beet_modus() and _canvas.werkzeug == GartenObjektFactory.WERKZEUG_PFLANZEN:
		var eintrag: PflanzeEintrag = _datenbank.finde_nach_id(_canvas.aktive_pflanze_id)
		var pflanzen_name: String = eintrag.pflanzen_name if eintrag != null else "Pflanze"
		return "%s: Klicke hinein, um %s zu pflanzen  ·  Esc beendet Pflanz-Werkzeug  ·  Mausrad zum Zoomen" % [flaeche, pflanzen_name]
	if _canvas.ist_beet_modus():
		return "%s: Pflanze anklicken für Steckbrief & Position  ·  Ziehen oder Pfeiltasten zum Verschieben  ·  Rechtsklick = Menü  ·  Esc = Übersicht" % flaeche
	if _canvas.werkzeug == GartenObjektFactory.TYP_DEKO:
		var deko: DekoEintrag = _datenbank.finde_deko(_canvas.aktive_deko_id)
		return "%s: Klicken zum Aufstellen oder Fläche aufziehen  ·  Esc zum Abbrechen" % (deko.deko_name if deko != null else "Deko")
	if _canvas.werkzeug != GartenObjektFactory.WERKZEUG_AUSWAHL:
		return "Zeichnen (%s): Auf der Fläche ziehen oder einfach klicken für Standardgröße  ·  Esc zum Abbrechen" % GartenObjektFactory.typ_label(_canvas.werkzeug)
	return "Auswählen & Ziehen (Pfeiltasten: fein)  ·  Klick auf Beet bzw. Doppelklick auf Rasen = Bepflanzen  ·  Rechtsklick = Menü  ·  Rechts/Mitte ziehen = Ansicht verschieben"


# =====================================================================
#  REAKTIONEN AUF SIGNALE
# =====================================================================

func _on_geometrie_geaendert(fertig: bool) -> void:
	if fertig:
		_merke_jetzt()
		_aktualisiere_leisten()
	elif _rechte_ansicht is ObjektInspector:
		(_rechte_ansicht as ObjektInspector).synchronisiere()
	elif _rechte_ansicht is PflanzenSteckbrief:
		(_rechte_ansicht as PflanzenSteckbrief).synchronisiere()


func _on_objekt_bearbeitet() -> void:
	_canvas.queue_redraw()
	_merke_spaeter()
	_aktualisiere_linke_leiste()


func _on_plan_geaendert(einpassen: bool) -> void:
	_kopfleiste.zeige_plan(_plan)
	_merke_spaeter()
	_canvas.queue_redraw()
	if einpassen:
		_canvas.ansicht_einpassen(true)


func _on_fang_geaendert(cm: float) -> void:
	_canvas.raster_snap_cm = cm


func _on_masse_umgeschaltet(an: bool) -> void:
	_canvas.zeige_masse = an
	_canvas.queue_redraw()


func _schalte_abstaende() -> void:
	_canvas.zeige_abstaende = not _canvas.zeige_abstaende
	_canvas.queue_redraw()
	_aktualisiere_linke_leiste()


func _zeige_cursor(pos_cm: Vector2) -> void:
	_cursor_lbl.text = "X: %d cm   Y: %d cm" % [int(roundf(pos_cm.x)), int(roundf(pos_cm.y))]


func _einpassen() -> void:
	if _canvas.ist_beet_modus():
		_canvas.zoome_auf_beet(_canvas.aktives_beet_id, true)
	else:
		_canvas.ansicht_einpassen(true)


## Einstellungen (Sprache, Theme …) über dem Garten. Sie hängen am Fenster statt am Gartenplaner,
## weil ein Theme-Wechsel den Gartenplaner komplett neu aufbaut.
func _oeffne_einstellungen() -> void:
	if _dialog_offen():
		return
	_einstellungen = (EINSTELLUNGEN_SZENE.instantiate() as Control)
	_einstellungen.set("als_fenster", true)
	get_tree().root.add_child(_einstellungen)


func _zurueck_zum_menue() -> void:
	# Als eigene App gibt es kein Hauptmenü: der Knopf beendet das Programm.
	if GartenKopfleiste.ist_eigene_app():
		get_tree().quit()
		return
	get_tree().change_scene_to_file(HAUPTMENUE_SZENE)


# =====================================================================
#  AKTIONEN AM PLAN
# =====================================================================

func _waehle_objekt(objekt_id: String) -> void:
	_canvas.setze_werkzeug(GartenObjektFactory.WERKZEUG_AUSWAHL)
	_canvas.waehle_objekt(objekt_id)


func _waehle_pflanze_in_beet(beet_id: String, instanz_id: String) -> void:
	if _canvas.aktives_beet_id != beet_id:
		_canvas.zoome_auf_beet(beet_id, true)
	_canvas.waehle_pflanze(instanz_id)


## Klick auf ein Werkzeug oder eine Pflanze in der linken Leiste.
## Nochmal auf das aktive Werkzeug / die aktive Pflanze klicken schaltet zurück auf Auswählen.
func _on_werkzeug_gewaehlt(neues_werkzeug: String, pflanze_id: String) -> void:
	var aktive_id: String = _canvas.aktive_deko_id if neues_werkzeug == GartenObjektFactory.TYP_DEKO else _canvas.aktive_pflanze_id
	var schon_aktiv: bool = _canvas.werkzeug == neues_werkzeug and aktive_id == pflanze_id
	if schon_aktiv and neues_werkzeug != GartenObjektFactory.WERKZEUG_AUSWAHL:
		_canvas.setze_werkzeug(GartenObjektFactory.WERKZEUG_AUSWAHL)
		_zeige_toast("Werkzeug abgewählt")
	else:
		_canvas.setze_werkzeug(neues_werkzeug, pflanze_id)


func _waehle_pflanzen_werkzeug(pflanze_id: String) -> void:
	_canvas.setze_werkzeug(GartenObjektFactory.WERKZEUG_PFLANZEN, pflanze_id)
	var eintrag: PflanzeEintrag = _datenbank.finde_nach_id(pflanze_id)
	if eintrag != null:
		_zeige_toast(("Tippe" if TouchAnpassung.aktiv else "Klicke") + " ins Beet, um %s zu pflanzen!" % eintrag.pflanzen_name)


func _fuege_objekt_hinzu(obj: Dictionary) -> void:
	_plan.objekte.append(obj)
	var gr: Vector2 = obj["groesse"] as Vector2
	_zeige_toast("%s hinzugefügt (%d × %d cm)" % [String(obj.get("name", "Objekt")), int(roundf(gr.x)), int(roundf(gr.y))])
	_canvas.setze_werkzeug(GartenObjektFactory.WERKZEUG_AUSWAHL)
	_canvas.waehle_objekt(String(obj.get("id", "")))
	_merke_jetzt()


func _dupliziere_objekt(objekt_id: String) -> void:
	var kopie: Dictionary = GartenObjektFactory.kopiere_objekt(_canvas.finde_objekt(objekt_id))
	_plan.objekte.append(kopie)
	_canvas.waehle_objekt(String(kopie["id"]))
	_merke_jetzt()


func _loesche_objekt(objekt_id: String) -> void:
	var index: int = _canvas.finde_objekt_index(objekt_id)
	if index < 0:
		return
	_plan.objekte.remove_at(index)
	if _canvas.aktives_beet_id == objekt_id:
		_canvas.verlasse_beet_modus(true)
	_canvas.waehle_objekt("")
	_merke_jetzt()
	_zeige_toast("Gelöscht  ·  Strg+Z oder Rückgängig holt es zurück" if not TouchAnpassung.aktiv else "Gelöscht  ·  Rückgängig-Pfeil oben holt es zurück")


## Entf/Rücktaste: im Beet die Pflanze, sonst das Objekt löschen.
func _loesche_auswahl() -> void:
	if _canvas.ist_beet_modus():
		if not _canvas.ausgewaehlte_pflanze_instanz_id.is_empty():
			_entferne_pflanze(_canvas.aktives_beet_id, _canvas.ausgewaehlte_pflanze_instanz_id)
	elif not _canvas.ausgewaehltes_objekt_id.is_empty():
		_loesche_objekt(_canvas.ausgewaehltes_objekt_id)


## richtung: +1 = nach vorn (später zeichnen), -1 = nach hinten
func _verschiebe_ebene(objekt_id: String, richtung: int) -> void:
	var index: int = _canvas.finde_objekt_index(objekt_id)
	var ziel: int = clampi(index + richtung, 0, _plan.objekte.size() - 1)
	if index < 0 or ziel == index:
		return
	var obj: Dictionary = _plan.objekte[index]
	_plan.objekte.remove_at(index)
	_plan.objekte.insert(ziel, obj)
	_merke_jetzt()
	_canvas.queue_redraw()
	_aktualisiere_linke_leiste()


func _setze_pflanze(beet_id: String, pflanze_id: String, lokal_pos: Vector2) -> void:
	var beet: Dictionary = _canvas.finde_objekt(beet_id)
	var liste: Array = beet.get("pflanzen", [])
	var inst_id: String = GartenDatenbankService.generiere_id("inst")
	liste.append({"instanz_id": inst_id, "pflanze_id": pflanze_id, "pos": lokal_pos, "notiz": ""})
	beet["pflanzen"] = liste
	var eintrag: PflanzeEintrag = _datenbank.finde_nach_id(pflanze_id)
	if eintrag != null:
		_zeige_toast("%s gepflanzt!" % eintrag.pflanzen_name)
	_canvas.waehle_pflanze(inst_id)
	_merke_jetzt()


func _entferne_pflanze(beet_id: String, instanz_id: String) -> void:
	var beet: Dictionary = _canvas.finde_objekt(beet_id)
	var liste: Array = beet.get("pflanzen", [])
	liste.erase(GartenCanvas.finde_pflanze_im_beet(beet, instanz_id))
	_canvas.waehle_pflanze("")
	_merke_jetzt()


## Ordnet die Pflanzen des offenen Beets mit BeetSortierer neu an.
# =====================================================================
#  BEPFLANZUNG PLANEN (Rechtsklick / lange drücken auf einem Beet)
# =====================================================================

const BEPFLANZEN_DIALOG: PackedScene = preload("res://Gartenplaner/ui/szenen/beet_bepflanzen_dialog.tscn")


func _oeffne_bepflanzung(beet_id: String) -> void:
	var beet: Dictionary = _canvas.finde_objekt(beet_id)
	if beet.is_empty() or not GartenObjektFactory.ist_bepflanzbar(String(beet.get("typ", ""))) or _dialog_offen():
		return
	var dialog: BeetBepflanzenDialog = BEPFLANZEN_DIALOG.instantiate() as BeetBepflanzenDialog
	dialog.beet = beet
	dialog.datenbank = _datenbank
	dialog.hindernisse = BeetSortierer.hindernisse_fuer(_plan, beet)
	add_child(dialog)
	dialog.bepflanzen.connect(_bepflanze_beet)


func _bepflanze_beet(beet_id: String, pflanzen: Array[Dictionary], ersetzen: bool) -> void:
	var beet: Dictionary = _canvas.finde_objekt(beet_id)
	if beet.is_empty():
		return
	var liste: Array = [] if ersetzen else beet.get("pflanzen", [])
	var basis_id: String = GartenDatenbankService.generiere_id("inst")
	for i: int in range(pflanzen.size()):
		var p: Dictionary = pflanzen[i]
		liste.append({"instanz_id": "%s_%d" % [basis_id, i], "pflanze_id": String(p["pflanze_id"]),
			"pos": p["pos"], "notiz": ""})
	beet["pflanzen"] = liste
	if _canvas.ist_beet_modus():
		_canvas.waehle_pflanze("")
	_zeige_toast("%d Pflanzen gesetzt" % pflanzen.size())
	Loggie.info("Beet %s bepflanzt: %d Pflanzen (ersetzen: %s)" % [beet_id, pflanzen.size(), str(ersetzen)])
	_merke_jetzt()
	_canvas.queue_redraw()
	_aktualisiere_leisten()


func _sortiere_beet() -> void:
	var beet: Dictionary = _canvas.finde_objekt(_canvas.aktives_beet_id)
	var liste: Array = beet.get("pflanzen", [])
	if liste.is_empty():
		return
	var vorher: Dictionary = {}
	for item: Variant in liste:
		var pflanze: Dictionary = item as Dictionary
		vorher[String(pflanze.get("instanz_id", ""))] = pflanze.get("pos", Vector2.ZERO)

	var ergebnis: Dictionary = BeetSortierer.sortiere(beet, _datenbank, BeetSortierer.hindernisse_fuer(_plan, beet))
	var positionen: Dictionary = ergebnis["positionen"]
	for item: Variant in liste:
		var pflanze: Dictionary = item as Dictionary
		var inst_id: String = String(pflanze.get("instanz_id", ""))
		if positionen.has(inst_id):
			pflanze["pos"] = positionen[inst_id]
	_sortier_backup = {"beet_id": String(beet.get("id", "")), "positionen": vorher}

	var nicht_platziert: int = (ergebnis["nicht_platziert"] as Array).size()
	var text: String = ""
	if nicht_platziert > 0:
		text = "Sortiert: %d von %d Pflanzen passen nicht ohne Überlappung (rot markiert)" % [nicht_platziert, liste.size()]
	else:
		text = "Sortiert: alle %d Pflanzen passen" % liste.size()
	if int(ergebnis["gute_paare"]) > 0:
		text += "  ·  %d gute Nachbarschaften" % int(ergebnis["gute_paare"])
	if int(ergebnis["schlechte_paare"]) > 0:
		text += "  ·  %d ungünstige ließen sich nicht trennen" % int(ergebnis["schlechte_paare"])
	Loggie.info(text)
	_zeige_toast(text)
	_merke_jetzt()
	_canvas.queue_redraw()
	_aktualisiere_leisten()


func _sortieren_rueckgaengig() -> void:
	var beet: Dictionary = _canvas.finde_objekt(String(_sortier_backup.get("beet_id", "")))
	var vorher: Dictionary = _sortier_backup.get("positionen", {})
	for item: Variant in beet.get("pflanzen", []):
		var pflanze: Dictionary = item as Dictionary
		var inst_id: String = String(pflanze.get("instanz_id", ""))
		if vorher.has(inst_id):
			pflanze["pos"] = vorher[inst_id]
	_sortier_backup = {}
	_zeige_toast("Sortieren rückgängig gemacht")
	_merke_jetzt()
	_canvas.queue_redraw()
	_aktualisiere_leisten()


func _setze_plan(neuer_plan: GartenPlan) -> void:
	_sortier_backup = {}
	_plan = neuer_plan
	_merk_rest = 0.0
	_verlauf.zuruecksetzen(_plan)
	_kopfleiste.zeige_plan(_plan)
	_kopfleiste.zeige_verlauf(false, false)
	_canvas.setze_plan(_plan)


# =====================================================================
#  DIALOGE, SPEICHERN & LADEN
# =====================================================================

func _oeffne_datenbank(vorauswahl_id: String) -> void:
	var dialog: PflanzenDbDialog = PflanzenDbDialog.new()
	dialog.datenbank = _datenbank
	add_child(dialog)
	if not vorauswahl_id.is_empty():
		dialog.oeffne_mit_pflanze(vorauswahl_id)
	dialog.datenbank_geaendert.connect(_on_datenbank_geaendert)


func _oeffne_deko_katalog() -> void:
	var dialog: PflanzenDbDialog = PflanzenDbDialog.new()
	dialog.datenbank = _datenbank
	dialog.start_mit_deko = true
	add_child(dialog)
	dialog.datenbank_geaendert.connect(_on_datenbank_geaendert)


func _oeffne_uebersicht() -> void:
	var dialog: AnbauUebersichtDialog = AnbauUebersichtDialog.new()
	dialog.plan = _plan
	dialog.datenbank = _datenbank
	add_child(dialog)


func _on_datenbank_geaendert() -> void:
	GartenDatenbankService.cache_leeren()
	_canvas.queue_redraw()
	_aktualisiere_leisten()


func _oeffne_neu_dialog() -> void:
	var dialog: GartenNeuDialog = GartenNeuDialog.new()
	dialog.vorschlag_breite = _plan.breite_cm
	dialog.vorschlag_laenge = _plan.laenge_cm
	add_child(dialog)
	dialog.bestaetigt.connect(_lege_neuen_garten_an)


func _lege_neuen_garten_an(plan_name: String, breite_cm: float, laenge_cm: float) -> void:
	var plan: GartenPlan = GartenPlan.new()
	plan.plan_name = plan_name
	plan.breite_cm = breite_cm
	plan.laenge_cm = laenge_cm
	_setze_plan(plan)
	# Neuer Garten: beim ersten Speichern nach dem Namen fragen
	_speicher_datei = ""
	_schliesse_externe_datei()
	Loggie.info("Neuer Garten angelegt: %s (%d × %d cm)" % [plan_name, int(breite_cm), int(laenge_cm)])
	_zeige_toast("Neue Gartenfläche (%d × %d cm) angelegt" % [int(roundf(breite_cm)), int(roundf(laenge_cm))])


## Ist ein Speicherstand (oder am PC eine Datei) offen, direkt dorthin speichern; sonst nach dem Namen fragen.
func _oeffne_speichern() -> void:
	if not _externe_datei.is_empty():
		_schreibe_datei(_externe_datei)
		return
	if not _speicher_datei.is_empty():
		_schreibe_plan(_speicher_datei)
		return
	var fenster: POPUP_ZUM_SPEICHERN = POPUP_ZUM_SPEICHERN.oeffnen(_plan.plan_name)
	fenster.name_bestaetigt.connect(_speichere_plan)


## Immer nach dem Namen fragen (Kopie unter neuem Namen).
func _oeffne_speichern_unter() -> void:
	var fenster: POPUP_ZUM_SPEICHERN = POPUP_ZUM_SPEICHERN.oeffnen(_plan.plan_name)
	fenster.name_bestaetigt.connect(_speichere_plan)


## Speichern unter einem (neuen) Namen; danach ist dieser Speicherstand der geöffnete.
func _speichere_plan(speicher_name: String) -> void:
	_plan.plan_name = speicher_name
	_schreibe_plan(speicher_name.validate_filename())


func _schreibe_plan(datei_name: String) -> void:
	var fehler: Error = SaveManager.speichern(_plan, SPEICHER_APP, datei_name)
	if fehler == OK:
		_speicher_datei = datei_name
		_schliesse_externe_datei()
		GartenDatei.merke(GartenDatei.ART_INTERN, datei_name)
	_kopfleiste.zeige_plan(_plan)
	_aktualisiere_rechte_leiste()
	_zeige_toast(SaveManager.meldung(fehler))


func _oeffne_laden() -> void:
	POPUP_ZUM_LADEN.oeffnen(SPEICHER_APP)


## Kommt vom Lade-Popup über den DateiBus.
func _on_speicherstand_laden(pfad: String) -> void:
	if SaveManager.app_aus_pfad(pfad) != SPEICHER_APP:
		return
	var plan: GartenPlan = SaveManager.laden(pfad) as GartenPlan
	if plan == null:
		_zeige_toast("Fehler: Datei konnte nicht geladen werden")
		return
	_setze_plan(plan)
	_speicher_datei = SaveManager.name_aus_pfad(pfad)
	_schliesse_externe_datei()
	GartenDatei.merke(GartenDatei.ART_INTERN, _speicher_datei)
	_zeige_toast("Gartenplan geladen: " + plan.plan_name)


## PC und Android: Dateidialog zum Speichern (speichern = true) oder Öffnen einer .garten-Datei.
func _oeffne_datei_dialog(speichern: bool) -> void:
	if not GartenDatei.verfuegbar() or _dialog_offen():
		return
	var dialog: FileDialog = DATEI_DIALOG.instantiate() as FileDialog
	dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE if speichern else FileDialog.FILE_MODE_OPEN_FILE
	dialog.title = "Garten als Datei speichern" if speichern else "Gartendatei öffnen"
	dialog.ok_button_text = "Speichern" if speichern else "Öffnen"
	if OS.has_feature("android"):
		# Android kennt die Endung .garten nicht (kein Dateityp) – mit Filter wäre nichts auswählbar.
		# Was keine Gartendatei ist, lehnt das Laden ab. Den Ordner merkt sich die Dateiauswahl selbst.
		dialog.filters = PackedStringArray()
	elif not _externe_datei.is_empty():
		dialog.current_dir = _externe_datei.get_base_dir()
	else:
		dialog.current_dir = GartenDatei.letzter_ordner()
	if speichern:
		var vorschlag: String = GartenDatei.anzeige_name(_externe_datei) if not _externe_datei.is_empty() else _plan.plan_name.validate_filename()
		dialog.current_file = vorschlag if vorschlag.ends_with("." + GartenDatei.ENDUNG) else vorschlag + "." + GartenDatei.ENDUNG
	add_child(dialog)
	# Nach Auswahl oder Abbrechen wieder entfernen (auch beim Dialog des Betriebssystems)
	dialog.file_selected.connect(func(pfad: String) -> void:
		dialog.queue_free()
		if speichern:
			_schreibe_datei(pfad)
		else:
			_lade_datei(pfad))
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered()


## Speichert den Plan in eine .garten-Datei; danach ist sie die geöffnete (Speichern schreibt dorthin).
func _schreibe_datei(pfad: String) -> void:
	var ziel: String = GartenDatei.mit_endung(pfad)
	var fehler: Error = GartenDatei.speichere(_plan, ziel)
	if fehler == OK:
		_wechsle_externe_datei(ziel)
		GartenDatei.merke(GartenDatei.ART_DATEI, ziel)
		_zeige_toast("Gespeichert: " + GartenDatei.anzeige_name(ziel))
	else:
		_zeige_toast("Fehler beim Speichern (" + error_string(fehler) + ")")


func _lade_datei(pfad: String) -> void:
	var plan: GartenPlan = GartenDatei.lade(pfad)
	if plan == null:
		_zeige_toast("Fehler: Das ist keine lesbare Gartenplan-Datei")
		return
	_setze_plan(plan)
	_wechsle_externe_datei(pfad)
	GartenDatei.merke(GartenDatei.ART_DATEI, pfad)
	_zeige_toast("Gartenplan geladen: " + GartenDatei.anzeige_name(pfad))


## Keine Datei mehr offen (neuer Garten oder Speicherstand der App): Android-Zugriff freigeben.
func _schliesse_externe_datei() -> void:
	GartenDatei.behalte_zugriff(_externe_datei, false)
	_externe_datei = ""


## Neue geöffnete Datei: auf Android den Zugriff dauerhaft behalten und den der alten Datei freigeben.
func _wechsle_externe_datei(pfad: String) -> void:
	if _externe_datei != pfad:
		GartenDatei.behalte_zugriff(_externe_datei, false)
		GartenDatei.behalte_zugriff(pfad, true)
	_externe_datei = pfad
	_speicher_datei = ""


func _zeige_toast(text: String) -> void:
	_toast_lbl.text = text
	_toast.visible = true
	_toast_rest = TOAST_DAUER


# =====================================================================
#  RÜCKGÄNGIG / WIEDERHOLEN
# =====================================================================

## Stand sofort merken (nach abgeschlossenen Aktionen wie Pflanzen, Löschen, Ziehen).
func _merke_jetzt() -> void:
	_merk_rest = 0.0
	_verlauf.merke(_plan)
	_kopfleiste.zeige_verlauf(_verlauf.kann_rueckgaengig(), _verlauf.kann_wiederholen())


## Stand nach einer kurzen Pause merken – fasst Tippen und SpinBox-Klicks zu einem Schritt zusammen.
func _merke_spaeter() -> void:
	_merk_rest = MERK_PAUSE


func _rueckgaengig() -> void:
	_merke_jetzt()
	if _verlauf.rueckgaengig(_plan):
		_nach_verlauf("Rückgängig gemacht")
	else:
		_zeige_toast("Nichts mehr zum Rückgängigmachen")


func _wiederholen() -> void:
	_merke_jetzt()
	if _verlauf.wiederholen(_plan):
		_nach_verlauf("Wiederholt")
	else:
		_zeige_toast("Nichts zum Wiederholen")


## Nach Rückgängig/Wiederholen: Auswahl auf Dinge prüfen, die es nicht mehr gibt, und alles neu zeigen.
func _nach_verlauf(text: String) -> void:
	_sortier_backup = {}
	if _canvas.ist_beet_modus() and _canvas.finde_objekt(_canvas.aktives_beet_id).is_empty():
		_canvas.verlasse_beet_modus(false)
	if not _canvas.ausgewaehltes_objekt_id.is_empty() and _canvas.finde_objekt(_canvas.ausgewaehltes_objekt_id).is_empty():
		_canvas.waehle_objekt("")
	var beet: Dictionary = _canvas.finde_objekt(_canvas.aktives_beet_id)
	if not _canvas.ausgewaehlte_pflanze_instanz_id.is_empty() \
			and GartenCanvas.finde_pflanze_im_beet(beet, _canvas.ausgewaehlte_pflanze_instanz_id).is_empty():
		_canvas.waehle_pflanze("")
	_kopfleiste.zeige_plan(_plan)
	_kopfleiste.zeige_verlauf(_verlauf.kann_rueckgaengig(), _verlauf.kann_wiederholen())
	_canvas.queue_redraw()
	_aktualisiere_leisten()
	_zeige_toast(text)


# =====================================================================
#  TASTENKÜRZEL
# =====================================================================

## Kommt erst hier an, wenn kein Textfeld die Taste schon benutzt hat (Strg+Z im Textfeld bleibt dort).
func _unhandled_key_input(event: InputEvent) -> void:
	var taste: InputEventKey = event as InputEventKey
	if taste == null or not taste.pressed or _dialog_offen():
		return
	if not taste.is_command_or_control_pressed():
		return
	# Gedrückt halten wiederholt nur Rückgängig/Wiederholen und Zoom, nie Speichern oder Dialoge
	var wiederholbar: Array[Key] = [KEY_Z, KEY_Y, KEY_PLUS, KEY_EQUAL, KEY_KP_ADD, KEY_MINUS, KEY_KP_SUBTRACT]
	if taste.echo and not wiederholbar.has(taste.keycode):
		return
	var umschalt: bool = taste.shift_pressed
	var erledigt: bool = true
	match taste.keycode:
		KEY_S:
			if umschalt:
				_oeffne_speichern_unter()
			else:
				_oeffne_speichern()
		KEY_O:
			_oeffne_laden()
		KEY_N:
			_oeffne_neu_dialog()
		KEY_Z:
			if umschalt:
				_wiederholen()
			else:
				_rueckgaengig()
		KEY_Y:
			_wiederholen()
		KEY_D:
			if not _canvas.ist_beet_modus() and not _canvas.ausgewaehltes_objekt_id.is_empty():
				_dupliziere_objekt(_canvas.ausgewaehltes_objekt_id)
		KEY_PLUS, KEY_EQUAL, KEY_KP_ADD:
			_canvas.zoom_faktor(1.25)
		KEY_MINUS, KEY_KP_SUBTRACT:
			_canvas.zoom_faktor(1.0 / 1.25)
		KEY_0, KEY_KP_0:
			_einpassen()
		KEY_F:
			_fokus_auf_suche()
		_:
			erledigt = false
	if erledigt:
		get_viewport().set_input_as_handled()


## Strg+F: ins Suchfeld der linken Leiste (nur im Beet gibt es eins).
func _fokus_auf_suche() -> void:
	for feld: Node in _links.find_children("*", "LineEdit", true, false):
		(feld as LineEdit).grab_focus()
		return
	_zeige_toast("Suche gibt es im geöffneten Beet und in der Pflanzen-Datenbank")


# =====================================================================
#  RECHTSKLICK-MENÜ (PC)
# =====================================================================

## Zeigt die Befehle für das, was unter der Maus liegt (der Canvas hat es schon ausgewählt).
## Jeder Eintrag gibt es auch anders (Knopf oder Kürzel) – das Menü ist nur der schnellere Weg.
func _zeige_kontextmenue(pos_bildschirm: Vector2) -> void:
	if _kontext == null:
		_kontext = PopupMenu.new()
		_kontext.add_theme_font_size_override("font_size", GartenTheme.schrift(14))
		_kontext.add_theme_constant_override("v_separation", 10)
		_kontext.id_pressed.connect(_on_kontextmenue)
		add_child(_kontext)
	_kontext.clear()
	var strg: int = KEY_MASK_CMD_OR_CTRL
	if _canvas.ist_beet_modus():
		if not _canvas.ausgewaehlte_pflanze_instanz_id.is_empty():
			_kontext.add_item("In der Datenbank bearbeiten…", Kontext.IN_DATENBANK)
			_kontext.add_separator()
			_kontext.add_item("Pflanze entfernen", Kontext.LOESCHEN, KEY_DELETE)
		else:
			_kontext.add_item("Bepflanzung planen…", Kontext.BEPFLANZUNG_PLANEN)
			_kontext.add_item("Beet automatisch sortieren", Kontext.SORTIEREN)
			_kontext.add_item("Abstandskreise ausblenden" if _canvas.zeige_abstaende else "Abstandskreise einblenden", Kontext.ABSTAENDE)
			_kontext.add_separator()
			_kontext.add_item("Beet schließen", Kontext.BEET_SCHLIESSEN, KEY_ESCAPE)
	else:
		var obj: Dictionary = _canvas.finde_objekt(_canvas.ausgewaehltes_objekt_id)
		if obj.is_empty():
			_kontext.add_item("Ganzen Garten zeigen", Kontext.EINPASSEN, (strg | KEY_0) as Key)
		else:
			var typ: String = String(obj.get("typ", ""))
			if typ == GartenObjektFactory.TYP_PFLANZBEET or typ == GartenObjektFactory.TYP_GRUENFLAECHE:
				_kontext.add_item("Bepflanzung planen…", Kontext.BEPFLANZUNG_PLANEN)
				_kontext.add_item("Beet öffnen" if typ == GartenObjektFactory.TYP_PFLANZBEET else "Rasen öffnen", Kontext.BEPFLANZEN)
			_kontext.add_item("Duplizieren", Kontext.DUPLIZIEREN, (strg | KEY_D) as Key)
			_kontext.add_separator()
			_kontext.add_item("Nach vorn", Kontext.NACH_VORN)
			_kontext.add_item("Nach hinten", Kontext.NACH_HINTEN)
			_kontext.add_separator()
			_kontext.add_item("Löschen", Kontext.LOESCHEN, KEY_DELETE)
	_kontext.reset_size()
	_kontext.position = Vector2i(_canvas.get_screen_position() + pos_bildschirm)
	_kontext.popup()


func _on_kontextmenue(id: int) -> void:
	var objekt_id: String = _canvas.ausgewaehltes_objekt_id
	match id:
		Kontext.BEPFLANZUNG_PLANEN:
			_oeffne_bepflanzung(_canvas.aktives_beet_id if _canvas.ist_beet_modus() else objekt_id)
		Kontext.BEPFLANZEN:
			_canvas.zoome_auf_beet(objekt_id, true)
		Kontext.DUPLIZIEREN:
			_dupliziere_objekt(objekt_id)
		Kontext.NACH_VORN:
			_verschiebe_ebene(objekt_id, 1)
		Kontext.NACH_HINTEN:
			_verschiebe_ebene(objekt_id, -1)
		Kontext.LOESCHEN:
			_loesche_auswahl()
		Kontext.EINPASSEN:
			_einpassen()
		Kontext.IN_DATENBANK:
			var pflanze: Dictionary = GartenCanvas.finde_pflanze_im_beet(_canvas.finde_objekt(_canvas.aktives_beet_id), _canvas.ausgewaehlte_pflanze_instanz_id)
			_oeffne_datenbank(String(pflanze.get("pflanze_id", "")))
		Kontext.SORTIEREN:
			_sortiere_beet()
		Kontext.ABSTAENDE:
			_schalte_abstaende()
		Kontext.BEET_SCHLIESSEN:
			_canvas.verlasse_beet_modus(true)


## Solange ein Fenster über dem Garten liegt, gelten die Kürzel des Gartens nicht.
func _dialog_offen() -> bool:
	if is_instance_valid(_einstellungen) and _einstellungen.is_inside_tree():
		return true
	for kind: Node in get_children():
		if kind is PflanzenDbDialog or kind is AnbauUebersichtDialog or kind is GartenNeuDialog or kind is BeetBepflanzenDialog or kind is StandortDialog \
				or kind is FileDialog:
			return true
	return false
