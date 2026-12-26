class_name PflanzenSteckbrief
extends VBoxContainer
## Rechte Leiste für eine angeklickte Pflanze im Beet:
## Zufriedenheit, Reiter (Info | Nachbarn | Passt dazu | Zeiten) und Position.

signal zurueck_gedrueckt()
signal nachbar_gewaehlt(instanz_id: String)
signal pflanze_setzen(pflanze_id: String)
signal in_datenbank_bearbeiten(pflanze_id: String)
signal position_geaendert()
signal entfernen_gedrueckt()

## Bleibt erhalten, damit beim Wechsel der Pflanze derselbe Reiter offen bleibt.
static var _letzter_reiter: int = 0

var _pflanze: Dictionary
var _pos_x: SpinBox
var _pos_y: SpinBox


func zeige(beet: Dictionary, instanz_id: String, datenbank: PflanzenDatenbank) -> void:
	_pflanze = GartenCanvas.finde_pflanze_im_beet(beet, instanz_id)
	add_theme_constant_override("separation", 10)

	var zurueck: Button = GartenTheme.mache_button("← Eigenschaften der Fläche", "ghost", 12)
	zurueck.pressed.connect(zurueck_gedrueckt.emit)
	add_child(zurueck)

	var eintrag: PflanzeEintrag = datenbank.finde_nach_id(String(_pflanze.get("pflanze_id", "")))
	if eintrag == null:
		add_child(GartenTheme.mache_hinweis("Pflanze wurde aus der Datenbank entfernt.", 13))
	else:
		var analyse: Dictionary = MischkulturService.analysiere_beet_nachbarn(beet, instanz_id, datenbank)
		add_child(_kopf(eintrag))
		add_child(_zufriedenheit(analyse))
		add_child(_reiter(eintrag, analyse, datenbank))
		var bearbeiten: Button = GartenTheme.mache_button("In Datenbank bearbeiten")
		bearbeiten.pressed.connect(in_datenbank_bearbeiten.emit.bind(eintrag.id))
		add_child(bearbeiten)

	_baue_position()
	var entfernen: Button = GartenTheme.mache_button("Pflanze entfernen", "gefahr")
	entfernen.pressed.connect(entfernen_gedrueckt.emit)
	add_child(entfernen)


func synchronisiere() -> void:
	var pos: Vector2 = _pflanze.get("pos", Vector2.ZERO) as Vector2
	_pos_x.set_value_no_signal(roundf(pos.x))
	_pos_y.set_value_no_signal(roundf(pos.y))


# --- Abschnitte ---

func _kopf(eintrag: PflanzeEintrag) -> Container:
	var zeile: HBoxContainer = HBoxContainer.new()
	zeile.add_theme_constant_override("separation", 10)
	zeile.add_child(GartenTheme.mache_vorschaubild(58.0, eintrag.bild_pfad))
	var texte: VBoxContainer = VBoxContainer.new()
	texte.alignment = BoxContainer.ALIGNMENT_CENTER
	texte.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texte.add_child(GartenTheme.mache_label(eintrag.pflanzen_name, 17))
	# Plaketten brechen in eine neue Zeile um, wenn die Leiste schmal ist
	var badges: HFlowContainer = HFlowContainer.new()
	badges.add_theme_constant_override("h_separation", 4)
	badges.add_theme_constant_override("v_separation", 4)
	badges.add_child(GartenTheme.mache_badge(eintrag.art_text(), PflanzenMerkmale.art_farbe(eintrag.art)))
	badges.add_child(GartenTheme.mache_badge("Abstand: " + PflanzeEintrag.laenge_text(eintrag.pflanzabstand_cm()), eintrag.farbe))
	# Warnung gleich oben, wenn die Pflanze in der Natur Probleme macht
	if eintrag.invasiv == PflanzeEintrag.Invasiv.POTENZIELL or eintrag.invasiv == PflanzeEintrag.Invasiv.JA:
		var warnung: PanelContainer = GartenTheme.mache_badge(PflanzenInvasiv.text(eintrag.invasiv), PflanzenInvasiv.farbe(eintrag.invasiv))
		warnung.tooltip_text = eintrag.invasiv_grund
		badges.add_child(warnung)
	texte.add_child(badges)
	zeile.add_child(texte)
	if eintrag.merkmale.is_empty():
		return zeile
	var spalte: VBoxContainer = VBoxContainer.new()
	spalte.add_theme_constant_override("separation", 6)
	spalte.add_child(zeile)
	spalte.add_child(GartenTheme.mache_merkmal_badges(eintrag.merkmale))
	return spalte


func _zufriedenheit(analyse: Dictionary) -> PanelContainer:
	var farbe: Color = GartenTheme.status_farbe(String(analyse.get("status", "")))
	var karte: PanelContainer = PanelContainer.new()
	karte.add_theme_stylebox_override("panel", GartenTheme.box(Color(farbe, 0.13), Color(farbe, 0.50), 8, 1, 10, 8))
	var spalte: VBoxContainer = VBoxContainer.new()
	spalte.add_theme_constant_override("separation", 5)
	karte.add_child(spalte)

	var kopf: HBoxContainer = HBoxContainer.new()
	var titel: Label = GartenTheme.mache_label("Zufriedenheit: " + String(analyse.get("label", "Neutral")), 12)
	titel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kopf.add_child(titel)
	kopf.add_child(GartenTheme.mache_label("%d%%" % int(analyse.get("score", 50)), 13, false, farbe))
	spalte.add_child(kopf)

	var balken: ProgressBar = ProgressBar.new()
	balken.value = float(analyse.get("score", 50))
	balken.show_percentage = false
	balken.custom_minimum_size = Vector2(0.0, 7.0)
	balken.add_theme_stylebox_override("background", GartenTheme.box(GartenTheme.basis_bg(), Color.TRANSPARENT, 99, 0, 0, 0))
	balken.add_theme_stylebox_override("fill", GartenTheme.box(farbe, Color.TRANSPARENT, 99, 0, 0, 0))
	spalte.add_child(balken)

	var zusammenfassung: String = "%d gut · %d kritisch" % [int(analyse.get("gute", 0)), int(analyse.get("schlechte", 0))]
	if int(analyse.get("zu_eng", 0)) > 0:
		zusammenfassung += " · %d zu eng" % int(analyse.get("zu_eng", 0))
	spalte.add_child(GartenTheme.mache_label(zusammenfassung, 11, true))
	return karte


func _reiter(eintrag: PflanzeEintrag, analyse: Dictionary, datenbank: PflanzenDatenbank) -> TabContainer:
	var tabs: TabContainer = TabContainer.new()
	GartenTheme.style_tabs(tabs, 12, 11, 7, 12)
	tabs.add_child(_reiter_info(eintrag))
	tabs.add_child(_reiter_nachbarn(analyse))
	tabs.add_child(_reiter_passt_dazu(eintrag, datenbank))
	tabs.add_child(_reiter_zeiten(eintrag))
	tabs.current_tab = clampi(_letzter_reiter, 0, tabs.get_tab_count() - 1)
	tabs.tab_changed.connect(_on_reiter_gewechselt)
	return tabs


func _on_reiter_gewechselt(index: int) -> void:
	_letzter_reiter = index


func _neuer_reiter(titel: String) -> VBoxContainer:
	var reiter: VBoxContainer = VBoxContainer.new()
	reiter.name = titel
	reiter.add_theme_constant_override("separation", 7)
	return reiter


func _reiter_info(eintrag: PflanzeEintrag) -> VBoxContainer:
	var reiter: VBoxContainer = _neuer_reiter("Info")
	reiter.add_child(GartenTheme.mache_info_zeile("Licht", eintrag.licht_text(), GartenTheme.AKZENT_AUSSAAT))
	reiter.add_child(GartenTheme.mache_info_zeile("Wasser", eintrag.wasser_text(), Color("#38bdf8")))
	reiter.add_child(GartenTheme.mache_info_zeile("Temperatur", eintrag.temperatur_text(), Color("#ef7d57")))
	reiter.add_child(GartenTheme.mache_info_zeile("Nährstoffe", eintrag.naehrstoff_text(), GartenTheme.AKZENT_ERNTE))
	reiter.add_child(GartenTheme.mache_info_zeile("Dauer", eintrag.lebensdauer_text(), GartenTheme.AKZENT_VORZUCHT))
	var grund: String = GartenStandort.grund(eintrag)
	reiter.add_child(GartenTheme.mache_info_zeile("Standort", "passt zur Region" if grund.is_empty() else grund,
		GartenTheme.akzent() if grund.is_empty() else GartenTheme.AKZENT_GEFAHR))
	reiter.add_child(GartenTheme.mache_info_zeile("Invasiv", PflanzenInvasiv.text(eintrag.invasiv), PflanzenInvasiv.farbe(eintrag.invasiv)))
	if not eintrag.invasiv_grund.is_empty():
		var hinweis: Label = GartenTheme.mache_hinweis(eintrag.invasiv_grund)
		hinweis.tooltip_text = PflanzenInvasiv.QUELLE
		reiter.add_child(hinweis)
	reiter.add_child(GartenTheme.mache_info_zeile("Wuchs", eintrag.wuchs_text(), eintrag.farbe))
	reiter.add_child(GartenTheme.mache_info_zeile("Wurzeln", eintrag.wurzel_text(), Color("#a0785a")))
	if eintrag.keimrate < 1.0:
		reiter.add_child(GartenTheme.mache_info_zeile("Keimrate", eintrag.keimrate_text(), GartenTheme.AKZENT_AUSSAAT))
	if not eintrag.bluete_monate.is_empty():
		reiter.add_child(GartenTheme.mache_info_zeile("Blüte", PflanzeEintrag.monate_text(eintrag.bluete_monate), GartenTheme.AKZENT_BLUETE))
	if not eintrag.familie.is_empty():
		reiter.add_child(GartenTheme.mache_info_zeile("Familie", eintrag.familie, GartenTheme.text_sekundaer()))
	if not eintrag.beschreibung.is_empty():
		reiter.add_child(HSeparator.new())
		reiter.add_child(GartenTheme.mache_hinweis(eintrag.beschreibung))
	if not eintrag.wiki_link.is_empty():
		reiter.add_child(GartenTheme.mache_link(_link_text(eintrag.wiki_link), eintrag.wiki_link, 12))
	return reiter


## "Mehr auf Wikipedia" für Wikipedia-Links, sonst "Mehr Infos".
static func _link_text(adresse: String) -> String:
	return "Mehr auf Wikipedia" if adresse.contains("wikipedia.org") else "Mehr Infos"


func _reiter_nachbarn(analyse: Dictionary) -> VBoxContainer:
	var reiter: VBoxContainer = _neuer_reiter("Nachbarn")
	var nachbarn: Array = analyse.get("nachbarn", [])
	if nachbarn.is_empty():
		reiter.add_child(GartenTheme.mache_hinweis("Aktuell keine anderen Pflanzen in unmittelbarer Nähe."))
		return reiter
	reiter.add_child(GartenTheme.mache_label("Über einen Namen fahren für die Begründung.", 11, true))
	for item: Variant in nachbarn:
		reiter.add_child(_nachbar_knopf(item as Dictionary))
	return reiter


func _nachbar_knopf(nb: Dictionary) -> Button:
	var status: String = String(nb.get("status", ""))
	var etikett: String = "Neutral"
	match status:
		MischkulturService.STATUS_GUT:
			etikett = "Gut"
		MischkulturService.STATUS_SCHLECHT:
			etikett = "Kritisch"
	var zu_eng: bool = bool(nb.get("zu_eng", false))
	if zu_eng:
		etikett += " · eng"

	var text: String = "%s  ·  %d cm (%s)" % [String(nb.get("name", "?")), int(roundf(float(nb.get("dist_cm", 0.0)))), etikett]
	var btn: Button = GartenTheme.mache_button(text, "neutral", 11)
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.tooltip_text = String(nb.get("grund", "")) + ("\nHinweis: Sehr geringer Abstand zur Nachbarpflanze." if zu_eng else "")
	var farbe: Color = GartenTheme.text_sekundaer() if status == MischkulturService.STATUS_NEUTRAL else GartenTheme.status_farbe(status)
	btn.add_theme_color_override("font_color", GartenTheme.lesbar(farbe.darkened(0.22) if GartenTheme.ist_hell() else farbe.lightened(0.22), [GartenTheme.karte_farbe()]))
	btn.pressed.connect(nachbar_gewaehlt.emit.bind(String(nb.get("instanz_id", ""))))
	return btn


func _reiter_passt_dazu(eintrag: PflanzeEintrag, datenbank: PflanzenDatenbank) -> VBoxContainer:
	var reiter: VBoxContainer = _neuer_reiter("Passt dazu")
	var empfehlungen: Dictionary = MischkulturService.sammle_empfehlungen(eintrag, datenbank)
	reiter.add_child(GartenTheme.mache_label("Maus über einen Namen halten für Details.", 11, true))
	_partner_abschnitt(reiter, "Gute Nachbarn", empfehlungen, MischkulturService.STATUS_GUT, true)
	_partner_abschnitt(reiter, "Neutral", empfehlungen, MischkulturService.STATUS_NEUTRAL, false)
	_partner_abschnitt(reiter, "Vermeiden", empfehlungen, MischkulturService.STATUS_SCHLECHT, false)
	return reiter


func _partner_abschnitt(reiter: VBoxContainer, titel: String, empfehlungen: Dictionary, status: String, immer_zeigen: bool) -> void:
	var partner: Array = empfehlungen.get(status, [])
	if partner.is_empty() and not immer_zeigen:
		return
	reiter.add_child(GartenTheme.mache_sektion_titel(titel))
	if partner.is_empty():
		reiter.add_child(GartenTheme.mache_label("Keine in der Datenbank eingetragen.", 11, true))
	for item: Variant in partner:
		reiter.add_child(_partner_zeile(item as Dictionary, status))


func _partner_zeile(partner: Dictionary, status: String) -> PanelContainer:
	var eintrag: PflanzeEintrag = partner["eintrag"] as PflanzeEintrag
	var farbe: Color = GartenTheme.text_sekundaer() if status == MischkulturService.STATUS_NEUTRAL else GartenTheme.status_farbe(status)

	var karte: PanelContainer = PanelContainer.new()
	karte.add_theme_stylebox_override("panel", GartenTheme.box(Color(farbe, 0.12 if GartenTheme.ist_hell() else 0.18), Color(farbe, 0.56), 6, 1, 10, 7))
	karte.tooltip_text = MischkulturService.mache_tooltip_fuer_pflanze(eintrag, String(partner.get("grund", "")))
	var zeile: HBoxContainer = HBoxContainer.new()
	zeile.add_theme_constant_override("separation", 7)
	zeile.mouse_filter = Control.MOUSE_FILTER_PASS
	karte.add_child(zeile)

	zeile.add_child(GartenTheme.mache_vorschaubild(22.0, eintrag.bild_pfad))
	var lbl: Label = GartenTheme.mache_label(eintrag.pflanzen_name, 12)
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.clip_text = true
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	zeile.add_child(lbl)

	# Gute und neutrale Partner kann man direkt ins Beet setzen
	if status != MischkulturService.STATUS_SCHLECHT:
		var setzen: Button = GartenTheme.mache_button("Setzen", "werkzeug_aktiv", 10)
		setzen.tooltip_text = "Klicke und platziere %s direkt im Beet." % eintrag.pflanzen_name
		setzen.pressed.connect(pflanze_setzen.emit.bind(eintrag.id))
		zeile.add_child(setzen)
	return karte


func _reiter_zeiten(eintrag: PflanzeEintrag) -> VBoxContainer:
	var reiter: VBoxContainer = _neuer_reiter("Zeiten")
	reiter.add_child(GartenTheme.mache_info_zeile("Vorzucht", PflanzeEintrag.monate_text(eintrag.vorzucht_monate), GartenTheme.AKZENT_VORZUCHT))
	reiter.add_child(GartenTheme.mache_info_zeile(eintrag.aussaat_wort(), PflanzeEintrag.monate_text(eintrag.aussaat_monate), GartenTheme.AKZENT_AUSSAAT))
	reiter.add_child(GartenTheme.mache_info_zeile("Ernte", PflanzeEintrag.monate_text(eintrag.ernte_monate), GartenTheme.AKZENT_ERNTE))
	if not eintrag.bluete_monate.is_empty():
		reiter.add_child(GartenTheme.mache_info_zeile("Blüte", PflanzeEintrag.monate_text(eintrag.bluete_monate), GartenTheme.AKZENT_BLUETE))
	var kalender: JahresKalenderBar = JahresKalenderBar.new()
	kalender.zeige_pflanze(eintrag)
	reiter.add_child(kalender)
	return reiter


func _baue_position() -> void:
	var pos: Vector2 = _pflanze.get("pos", Vector2.ZERO) as Vector2
	add_child(GartenTheme.mache_sektion_titel("Position auf der Fläche (cm)"))
	var raster: GridContainer = GartenTheme.mache_raster(2)
	_pos_x = GartenTheme.mache_cm_spin(pos.x, 0.0, 2000.0, 1.0)
	_pos_y = GartenTheme.mache_cm_spin(pos.y, 0.0, 2000.0, 1.0)
	_pos_x.value_changed.connect(_on_position.unbind(1))
	_pos_y.value_changed.connect(_on_position.unbind(1))
	raster.add_child(_pos_x)
	raster.add_child(_pos_y)
	add_child(raster)


func _on_position() -> void:
	_pflanze["pos"] = Vector2(_pos_x.value, _pos_y.value)
	position_geaendert.emit()
