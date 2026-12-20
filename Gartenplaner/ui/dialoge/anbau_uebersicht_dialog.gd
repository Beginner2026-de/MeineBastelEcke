class_name AnbauUebersichtDialog
extends ColorRect
## Übersicht über alle geplanten Pflanzen des Gartens:
##   - was diesen und nächsten Monat zu tun ist
##   - wie viele Pflanzen im Plan stehen und wie viele man vorziehen bzw. säen sollte
##   - Zeitstrahl über das Jahr mit einer Linie für heute
## Liest nur, ändert nichts am Plan.

signal geschlossen()

const MONAT_LANG: Array[String] = ["Januar", "Februar", "März", "April", "Mai", "Juni",
	"Juli", "August", "September", "Oktober", "November", "Dezember"]

var plan: GartenPlan = null
var datenbank: PflanzenDatenbank = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color(0.02, 0.04, 0.03, 0.68)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_baue_ui()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and (event as InputEventKey).pressed and (event as InputEventKey).keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_on_schliessen()


func _on_schliessen() -> void:
	geschlossen.emit()
	queue_free()


# =====================================================================
#  AUFBAU
# =====================================================================

func _baue_ui() -> void:
	var daten: Dictionary = AnbauUebersichtService.sammle(plan, datenbank)
	var zeilen: Array[Dictionary] = []
	zeilen.assign(daten["zeilen"])
	var heute: float = AnbauUebersichtService.heute_als_monat()
	var monat: int = clampi(floori(heute) + 1, 1, 12)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var modal: PanelContainer = PanelContainer.new()
	modal.custom_minimum_size = GartenTheme.fenster_groesse(Vector2(1240.0, 820.0), self)
	modal.add_theme_stylebox_override("panel", GartenTheme.schatten_box(GartenTheme.panel_farbe(), GartenTheme.rand_farbe(), 10, 28, 0, 0))
	center.add_child(modal)

	var spalte: VBoxContainer = VBoxContainer.new()
	spalte.add_theme_constant_override("separation", 0)
	modal.add_child(spalte)
	spalte.add_child(_baue_kopf())

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	spalte.add_child(scroll)

	var rand: MarginContainer = MarginContainer.new()
	rand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for seite: String in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		rand.add_theme_constant_override(seite, 20)
	scroll.add_child(rand)

	var inhalt: VBoxContainer = VBoxContainer.new()
	inhalt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inhalt.add_theme_constant_override("separation", 14)
	rand.add_child(inhalt)

	if zeilen.is_empty():
		inhalt.add_child(GartenTheme.mache_hinweis("Im Plan stehen noch keine Pflanzen. Öffne ein Beet und setze Pflanzen, dann erscheinen sie hier.", 14))
		return

	inhalt.add_child(_kennzahlen(zeilen))
	var monate: HBoxContainer = HBoxContainer.new()
	monate.add_theme_constant_override("separation", 14)
	monate.add_child(_monats_karte("Jetzt im " + MONAT_LANG[monat - 1], zeilen, monat, true))
	var naechster: int = monat % 12 + 1
	monate.add_child(_monats_karte("Als Nächstes im " + MONAT_LANG[naechster - 1], zeilen, naechster, false))
	inhalt.add_child(monate)

	inhalt.add_child(GartenTheme.mache_sektion_titel("Pflanzen im Plan"))
	inhalt.add_child(_pflanzen_tabelle(zeilen))
	inhalt.add_child(GartenTheme.mache_hinweis(
		"„Vorziehen / säen“ = geplante Anzahl ÷ Keimrate, aufgerundet, plus %d als Reserve, falls Jungpflanzen eingehen. " % AnbauUebersichtService.RESERVE
		+ "Gekaufte Bäume, Sträucher und Stauden (Anwachsrate 100 %) zählen ohne Reserve. "
		+ "Bei Knollen, Steckzwiebeln und Ablegern gilt die Keimrate als Anwachsrate.", 11))

	inhalt.add_child(GartenTheme.mache_sektion_titel("Zeitstrahl"))
	inhalt.add_child(_legende())
	var zeitstrahl: AnbauZeitstrahl = AnbauZeitstrahl.new()
	zeitstrahl.zeige(zeilen, heute)
	inhalt.add_child(zeitstrahl)

	var unbekannt: Dictionary = daten["unbekannt"]
	if not unbekannt.is_empty():
		inhalt.add_child(GartenTheme.mache_hinweis(
			"%d Pflanzen im Plan stehen nicht mehr in der Datenbank und fehlen in dieser Übersicht." % _summe(unbekannt), 11))


func _baue_kopf() -> PanelContainer:
	var kopf: PanelContainer = PanelContainer.new()
	kopf.add_theme_stylebox_override("panel", GartenTheme.box(GartenTheme.karte_farbe(), GartenTheme.rand_farbe(), 8, 0, 22, 14))
	var zeile: HBoxContainer = HBoxContainer.new()
	zeile.add_theme_constant_override("separation", 12)
	kopf.add_child(zeile)

	var texte: VBoxContainer = VBoxContainer.new()
	texte.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texte.add_child(GartenTheme.mache_label("Anbau-Übersicht", 21))
	var datum: Dictionary = Time.get_date_dict_from_system()
	var plan_name: String = plan.plan_name if plan != null else ""
	texte.add_child(GartenTheme.mache_label("%s  ·  Stand: %d. %s %d" % [
		plan_name, int(datum["day"]), MONAT_LANG[int(datum["month"]) - 1], int(datum["year"])], 12, true))
	zeile.add_child(texte)

	var schliessen: Button = GartenTheme.mache_button("Schließen", "neutral", 14)
	schliessen.pressed.connect(_on_schliessen)
	zeile.add_child(schliessen)
	return kopf


func _kennzahlen(zeilen: Array[Dictionary]) -> HBoxContainer:
	var pflanzen: int = 0
	var vorziehen: int = 0
	var direkt: int = 0
	for z: Dictionary in zeilen:
		pflanzen += int(z["anzahl"])
		if bool(z["vorziehen"]):
			vorziehen += int(z["anzahl_anbau"])
		else:
			direkt += int(z["anzahl_anbau"])
	var leiste: HBoxContainer = HBoxContainer.new()
	leiste.add_theme_constant_override("separation", 10)
	leiste.add_child(GartenTheme.mache_badge("%d Pflanzen geplant" % pflanzen, GartenTheme.akzent()))
	leiste.add_child(GartenTheme.mache_badge("%d Sorten" % zeilen.size(), GartenTheme.akzent()))
	leiste.add_child(GartenTheme.mache_badge("%d vorziehen" % vorziehen, GartenTheme.AKZENT_VORZUCHT))
	leiste.add_child(GartenTheme.mache_badge("%d direkt säen / setzen" % direkt, GartenTheme.AKZENT_AUSSAAT))
	return leiste


## Karte mit den drei Aufgaben eines Monats.
func _monats_karte(titel: String, zeilen: Array[Dictionary], monat: int, hervorheben: bool) -> PanelContainer:
	var akz: Color = GartenTheme.akzent()
	var karte: PanelContainer = PanelContainer.new()
	karte.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var hintergrund: Color = Color(akz, 0.12) if hervorheben else GartenTheme.karte_farbe()
	karte.add_theme_stylebox_override("panel", GartenTheme.box(hintergrund, akz if hervorheben else GartenTheme.rand_farbe(), 8, 1, 14, 12))
	var spalte: VBoxContainer = VBoxContainer.new()
	spalte.add_theme_constant_override("separation", 8)
	karte.add_child(spalte)
	spalte.add_child(GartenTheme.mache_label(titel, 16))

	var aufgaben: Dictionary = AnbauUebersichtService.aufgaben_im_monat(zeilen, monat)
	var gesamt: int = 0
	for art: String in ["vorziehen", "aussaat", "ernte", "bluete"]:
		var liste: Array = aufgaben[art]
		gesamt += liste.size()
		if liste.is_empty():
			continue
		spalte.add_child(_aufgaben_zeile(art, liste))
	if gesamt == 0:
		spalte.add_child(GartenTheme.mache_hinweis("Nichts zu tun – Zeit zum Planen und Saatgut bestellen.", 12))
	return karte


func _aufgaben_zeile(art: String, liste: Array) -> HBoxContainer:
	var titel: Dictionary = {"vorziehen": "Vorziehen", "aussaat": "Säen / Pflanzen", "ernte": "Ernten", "bluete": "Blüht"}
	var farben: Dictionary = {"vorziehen": GartenTheme.AKZENT_VORZUCHT, "aussaat": GartenTheme.AKZENT_AUSSAAT,
		"ernte": GartenTheme.AKZENT_ERNTE, "bluete": GartenTheme.AKZENT_BLUETE}
	var zeile: HBoxContainer = HBoxContainer.new()
	zeile.add_theme_constant_override("separation", 10)
	var kopf: HBoxContainer = GartenTheme.mache_punkt_label(String(titel[art]), farben[art] as Color)
	kopf.custom_minimum_size = Vector2(130.0, 0.0)
	zeile.add_child(kopf)

	var teile: PackedStringArray = PackedStringArray()
	for item: Variant in liste:
		var z: Dictionary = item as Dictionary
		var e: PflanzeEintrag = z["eintrag"]
		match art:
			"vorziehen":
				teile.append("%s (%d)" % [e.pflanzen_name, int(z["anzahl_anbau"])])
			"aussaat":
				# Vorgezogene werden ausgepflanzt (so viele wie geplant), alles andere direkt gesät
				var anzahl: int = int(z["anzahl"]) if bool(z["vorziehen"]) else int(z["anzahl_anbau"])
				teile.append("%s (%d)" % [e.pflanzen_name, anzahl])
			_:
				teile.append(e.pflanzen_name)
	var text: Label = GartenTheme.mache_label(", ".join(teile), 13)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	zeile.add_child(text)
	return zeile


func _pflanzen_tabelle(zeilen: Array[Dictionary]) -> GridContainer:
	var tabelle: GridContainer = GridContainer.new()
	tabelle.columns = 7
	tabelle.add_theme_constant_override("h_separation", 18)
	tabelle.add_theme_constant_override("v_separation", 6)
	for kopf: String in ["Pflanze", "Im Plan", "Anbau", "Vorziehen / säen", "Keimrate", "Wann", "Beete"]:
		tabelle.add_child(GartenTheme.mache_sektion_titel(kopf))

	for z: Dictionary in zeilen:
		var e: PflanzeEintrag = z["eintrag"]
		var vorziehen: bool = bool(z["vorziehen"])

		var pflanze: HBoxContainer = HBoxContainer.new()
		pflanze.add_theme_constant_override("separation", 8)
		pflanze.custom_minimum_size = Vector2(200.0, 0.0)
		pflanze.add_child(GartenTheme.mache_vorschaubild(28.0, e.bild_pfad))
		pflanze.add_child(GartenTheme.mache_label(e.pflanzen_name, 14))
		tabelle.add_child(pflanze)

		tabelle.add_child(_zahl(str(int(z["anzahl"]))))

		var anbau: HBoxContainer = GartenTheme.mache_punkt_label(
			"Vorziehen" if vorziehen else ("Pflanzen" if e.aussaat_wort() == "Pflanzen" else "Direkt säen"),
			GartenTheme.AKZENT_VORZUCHT if vorziehen else GartenTheme.AKZENT_AUSSAAT)
		tabelle.add_child(anbau)

		var anzahl_lbl: Label = _zahl(str(int(z["anzahl_anbau"])))
		anzahl_lbl.add_theme_color_override("font_color", GartenTheme.lesbar(GartenTheme.akzent()))
		anzahl_lbl.mouse_filter = Control.MOUSE_FILTER_PASS
		anzahl_lbl.tooltip_text = "%d geplant ÷ %s Keimrate = %.1f → aufgerundet, plus %d Reserve" % [
			int(z["anzahl"]), e.keimrate_text(), float(int(z["anzahl"])) / maxf(e.keimrate, 0.05), AnbauUebersichtService.reserve(e.keimrate)]
		tabelle.add_child(anzahl_lbl)

		tabelle.add_child(GartenTheme.mache_label(e.keimrate_text(), 13, true))
		var monate: Array[int] = e.vorzucht_monate if vorziehen else e.aussaat_monate
		tabelle.add_child(GartenTheme.mache_label(PflanzeEintrag.monate_text(monate), 13, true))

		var beete: Label = GartenTheme.mache_label(", ".join(z["beete"] as PackedStringArray), 12, true)
		beete.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		beete.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tabelle.add_child(beete)
	return tabelle


func _zahl(text: String) -> Label:
	var lbl: Label = GartenTheme.mache_label(text, 15)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return lbl


func _legende() -> HBoxContainer:
	var leiste: HBoxContainer = HBoxContainer.new()
	leiste.add_theme_constant_override("separation", 18)
	leiste.add_child(GartenTheme.mache_punkt_label("Vorzucht", GartenTheme.AKZENT_VORZUCHT))
	leiste.add_child(GartenTheme.mache_punkt_label("Aussaat / Pflanzen", GartenTheme.AKZENT_AUSSAAT))
	leiste.add_child(GartenTheme.mache_punkt_label("Ernte", GartenTheme.AKZENT_ERNTE))
	leiste.add_child(GartenTheme.mache_punkt_label("Blüte", GartenTheme.AKZENT_BLUETE))
	leiste.add_child(GartenTheme.mache_punkt_label("Heute", GartenTheme.AKZENT_GEFAHR))
	return leiste


static func _summe(werte: Dictionary) -> int:
	var summe: int = 0
	for wert: Variant in werte.values():
		summe += int(wert)
	return summe
