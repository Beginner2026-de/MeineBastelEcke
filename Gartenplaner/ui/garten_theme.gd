class_name GartenTheme
extends RefCounted

# Semantische Farben für den Pflanzenkalender & Lösch-Aktionen
# (UI-Grundfarben und Hauptakzent kommen direkt aus ThemeManager!)
const AKZENT_VORZUCHT: Color = Color("#8f7cf5")
const AKZENT_AUSSAAT: Color = Color("#f0a23a")
const AKZENT_ERNTE: Color = Color("#46c26e")
const AKZENT_BLUETE: Color = Color("#e45fa0")

const AKZENT_GEFAHR: Color = Color("#e05252")
const AKZENT_GEFAHR_HOVER: Color = Color("#ef6767")


## Lesbarkeit (Skill ui-design): Text braucht mindestens 4,5:1 Kontrast und 12 px Schrift.
const MIN_KONTRAST_TEXT: float = 4.5
const MIN_SCHRIFT: int = 12
## Auf Touch-Geräten wird jede Schrift so viel größer (zusätzlich zur Untergrenze von 12 sp)
const TOUCH_SCHRIFT_FAKTOR: float = 1.15


static func basis_bg() -> Color:
	return ThemeManager.color_bg_dark


static func ist_hell() -> bool:
	return ThemeManager.color_bg_dark.get_luminance() > 0.55


static func panel_farbe() -> Color:
	return ThemeManager.color_bg_panel


static func karte_farbe() -> Color:
	return ThemeManager.color_surface


static func karte_hover_farbe() -> Color:
	return ThemeManager.color_surface_hover


static func karte_aktiv_farbe() -> Color:
	return ThemeManager.color_surface_active


static func rand_farbe() -> Color:
	# Klar sichtbare Rahmen auf dunklen & hellen Themes
	var b: Color = ThemeManager.color_border
	if b.is_equal_approx(ThemeManager.color_bg_panel):
		return ThemeManager.color_surface.lightened(0.10)
	if not ist_hell():
		return b.lightened(0.12)
	return b


static func text_primaer() -> Color:
	return ThemeManager.color_text_primary


static func text_sekundaer() -> Color:
	var farbe: Color = ThemeManager.color_text_secondary
	if not ist_hell():
		farbe = farbe.lerp(ThemeManager.color_text_primary, 0.25)
	# Auch auf Karten (z. B. Listeneinträgen) noch gut lesbar
	return lesbar(farbe)


static func akzent() -> Color:
	return ThemeManager.color_accent


static func akzent_hover() -> Color:
	var a: Color = ThemeManager.color_accent
	return a.darkened(0.10) if ist_hell() else a.lightened(0.14)


static func akzent_dunkel() -> Color:
	return ThemeManager.color_accent.darkened(0.22)


## Textfarbe auf Akzentflächen: dunkel oder hell – je nachdem, was mehr Kontrast hat.
static func akzent_text() -> Color:
	var dunkel: Color = Color("#0f172a")
	var hell: Color = Color("#f8fafc")
	return dunkel if kontrast(dunkel, akzent()) >= kontrast(hell, akzent()) else hell


# --- Kontrast nach WCAG ---

static func _leuchtdichte(f: Color) -> float:
	var kanal: Callable = func(v: float) -> float: return v / 12.92 if v <= 0.04045 else pow((v + 0.055) / 1.055, 2.4)
	return 0.2126 * float(kanal.call(f.r)) + 0.7152 * float(kanal.call(f.g)) + 0.0722 * float(kanal.call(f.b))


## Kontrastverhältnis 1 … 21 zwischen zwei (deckenden) Farben.
static func kontrast(a: Color, b: Color) -> float:
	var la: float = _leuchtdichte(a)
	var lb: float = _leuchtdichte(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


## Flächen, auf denen Text in den Leisten und Dialogen meist steht.
static func text_flaechen() -> Array[Color]:
	var panel: Color = panel_farbe()
	return [panel, karte_farbe(), panel.blend(Color(akzent(), 0.14))]


## Gibt die Farbe zurück – nur so weit aufgehellt bzw. abgedunkelt, dass Text darauf überall lesbar ist.
## So bleibt der Farbton (z. B. Rosa für Blumen) erkennbar, erfüllt aber 4,5:1.
static func lesbar(farbe: Color, hintergruende: Array[Color] = [], ziel: float = MIN_KONTRAST_TEXT) -> Color:
	if hintergruende.is_empty():
		hintergruende = text_flaechen()
	var richtung: Color = Color.WHITE if _leuchtdichte(hintergruende[0]) < 0.18 else Color.BLACK
	for schritt: int in range(21):
		var versuch: Color = farbe.lerp(richtung, float(schritt) * 0.05)
		var ok: bool = true
		for h: Color in hintergruende:
			if kontrast(versuch, h) < ziel:
				ok = false
				break
		if ok:
			return Color(versuch, farbe.a)
	return richtung


## Dunkelt bzw. hellt eine Fläche ab, bis der Text darauf 4,5:1 erreicht (für Akzent- und Gefahr-Knöpfe).
static func flaeche_fuer_text(flaeche: Color, text: Color) -> Color:
	var heller_text: bool = _leuchtdichte(text) > _leuchtdichte(flaeche)
	for schritt: int in range(21):
		var versuch: Color = flaeche.darkened(schritt * 0.03) if heller_text else flaeche.lightened(schritt * 0.03)
		if kontrast(text, versuch) >= MIN_KONTRAST_TEXT:
			return versuch
	return flaeche


static func canvas_bg() -> Color:
	return ThemeManager.color_bg_dark


static func box(
	hintergrund: Color,
	rand: Color = Color.TRANSPARENT,
	radius: int = 6,
	rand_breite: int = 1,
	pad_x: int = 10,
	pad_y: int = 8
) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = hintergrund
	s.border_color = rand
	if rand.a > 0.0 and rand_breite > 0:
		s.set_border_width_all(rand_breite)
	s.set_corner_radius_all(radius)
	s.content_margin_left = float(pad_x)
	s.content_margin_right = float(pad_x)
	s.content_margin_top = float(pad_y)
	s.content_margin_bottom = float(pad_y)
	return s


static func schatten_box(
	hintergrund: Color,
	rand: Color,
	radius: int = 8,
	schatten_groesse: int = 18,
	pad_x: int = 14,
	pad_y: int = 12
) -> StyleBoxFlat:
	var s: StyleBoxFlat = box(hintergrund, rand, radius, 1, pad_x, pad_y)
	s.shadow_color = Color(0.0, 0.0, 0.0, 0.30 if not ist_hell() else 0.14)
	s.shadow_size = schatten_groesse
	s.shadow_offset = Vector2(0.0, 6.0)
	return s


static func style_button(
	btn: Button,
	typ: String = "neutral",
	radius: int = 6,
	pad_x: int = 12,
	pad_y: int = 7,
	schrift_groesse: int = 15
) -> void:
	var akz: Color = akzent()
	var akz_hov: Color = akzent_hover()
	var akz_dk: Color = akzent_dunkel()

	var normal_bg: Color = karte_farbe()
	var hover_bg: Color = karte_hover_farbe()
	var press_bg: Color = karte_aktiv_farbe()
	var border_col: Color = rand_farbe()
	var border_hover: Color = akz
	var text_col: Color = text_primaer()
	var hover_text_col: Color = text_primaer()
	var press_text_col: Color = text_primaer()

	match typ:
		"primaer":
			text_col = akzent_text()
			hover_text_col = text_col
			press_text_col = text_col
			normal_bg = flaeche_fuer_text(akz, text_col)
			hover_bg = flaeche_fuer_text(akz_hov, text_col)
			press_bg = flaeche_fuer_text(akz_dk, text_col)
			border_col = akz_dk
			border_hover = Color(1.0, 1.0, 1.0, 0.35)
		"gefahr":
			normal_bg = Color(AKZENT_GEFAHR.r, AKZENT_GEFAHR.g, AKZENT_GEFAHR.b, 0.18)
			hover_bg = flaeche_fuer_text(AKZENT_GEFAHR, Color.WHITE)
			press_bg = flaeche_fuer_text(AKZENT_GEFAHR.darkened(0.18), Color.WHITE)
			border_col = Color(AKZENT_GEFAHR.r, AKZENT_GEFAHR.g, AKZENT_GEFAHR.b, 0.55)
			border_hover = AKZENT_GEFAHR_HOVER
			text_col = Color("#ffdede") if not ist_hell() else Color("#9e1c1c")
			hover_text_col = Color.WHITE
			press_text_col = Color.WHITE
		"werkzeug_aktiv":
			normal_bg = Color(akz.r, akz.g, akz.b, 0.22)
			hover_bg = Color(akz.r, akz.g, akz.b, 0.32)
			press_bg = Color(akz.r, akz.g, akz.b, 0.38)
			border_col = akz
			border_hover = akz_hov
		"ghost":
			normal_bg = Color(0.0, 0.0, 0.0, 0.0)
			hover_bg = karte_hover_farbe()
			press_bg = karte_aktiv_farbe()
			border_col = Color(0.0, 0.0, 0.0, 0.0)
			border_hover = rand_farbe()
		_:
			pass

	var sb_norm: StyleBoxFlat = box(normal_bg, border_col, radius, 1, pad_x, pad_y)
	sb_norm.border_width_bottom = 2 if typ == "neutral" else 1
	var sb_hover: StyleBoxFlat = box(hover_bg, border_hover, radius, 1, pad_x, pad_y)
	sb_hover.border_width_bottom = 2 if typ == "neutral" else 1
	var sb_press: StyleBoxFlat = box(press_bg, border_hover, radius, 1, pad_x, pad_y)
	var sb_dis: StyleBoxFlat = box(Color(normal_bg.r, normal_bg.g, normal_bg.b, 0.35), Color(border_col.r, border_col.g, border_col.b, 0.25), radius, 1, pad_x, pad_y)

	btn.add_theme_stylebox_override("normal", sb_norm)
	btn.add_theme_stylebox_override("hover", sb_hover)
	btn.add_theme_stylebox_override("pressed", sb_press)
	btn.add_theme_stylebox_override("focus", fokus_rahmen(radius))
	btn.add_theme_stylebox_override("disabled", sb_dis)
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", hover_text_col)
	btn.add_theme_color_override("font_pressed_color", press_text_col)
	btn.add_theme_color_override("font_focus_color", text_col)
	btn.add_theme_color_override("font_disabled_color", text_sekundaer())
	btn.add_theme_font_size_override("font_size", schrift(schrift_groesse))
	# Normaler Pfeil: Die Hand ist am Desktop für Links reserviert (Skill ui-design-pc)
	btn.mouse_default_cursor_shape = Control.CURSOR_ARROW


## Tastatur-Fokus: deutlicher Rahmen in Akzentfarbe, der über dem Knopf liegt – anders als Hover.
## Auf Handy/Tablet unsichtbar (dort gibt es keinen Tastaturfokus, nur Tippen).
## Schriftgröße für ein Steuerelement. Am PC mindestens MIN_SCHRIFT px. Auf Handy/Tablet wird alles
## etwas größer und mindestens 12 sp – die Abstufung (Titel größer als Text) bleibt erhalten.
static func schrift(groesse: int) -> int:
	var g: int = maxi(groesse, MIN_SCHRIFT)
	if not TouchAnpassung.aktiv:
		return g
	return maxi(roundi(float(g) * TOUCH_SCHRIFT_FAKTOR), TouchAnpassung.min_schrift())


## Auf Handy/Tablet: Innenabstand oben/unten, damit eine Zeile mit dieser Schrift ein volles Tippziel ergibt.
static func tipp_polster(schrift_px: int, polster: int) -> int:
	if not TouchAnpassung.aktiv:
		return polster
	return maxi(polster, ceili((TouchAnpassung.min_tipp() - float(schrift_px) * 1.4) * 0.5))


static func fokus_rahmen(radius: int = 7) -> StyleBox:
	if TouchAnpassung.aktiv:
		return StyleBoxEmpty.new()
	var rahmen: StyleBoxFlat = StyleBoxFlat.new()
	rahmen.draw_center = false
	rahmen.border_color = akzent()
	rahmen.set_border_width_all(2)
	rahmen.set_corner_radius_all(radius + 2)
	rahmen.set_expand_margin_all(2.0)
	return rahmen


static func style_input(ctrl: Control, pad_x: int = 10, pad_y: int = 6, schrift_groesse: int = 15) -> void:
	var bg: Color = ThemeManager.color_bg_dark
	var sb_norm: StyleBoxFlat = box(bg, rand_farbe(), 4, 1, pad_x, pad_y)
	var sb_focus: StyleBoxFlat = box(bg, akzent(), 4, 2, pad_x, pad_y)
	ctrl.add_theme_stylebox_override("normal", sb_norm)
	ctrl.add_theme_stylebox_override("focus", sb_focus)
	ctrl.add_theme_color_override("font_color", text_primaer())
	ctrl.add_theme_color_override("font_placeholder_color", text_sekundaer())
	ctrl.add_theme_font_size_override("font_size", schrift(schrift_groesse))


static func style_tabs(
	tabs: TabContainer,
	font_groesse: int = 12,
	pad_x: int = 12,
	pad_y: int = 7,
	panel_pad: int = 12
) -> void:
	pad_y = tipp_polster(schrift(font_groesse), pad_y)
	var rand_c: Color = rand_farbe()
	var panel_bg: Color = karte_farbe()
	var unsel_bg: Color = ThemeManager.color_bg_dark.lerp(ThemeManager.color_bg_panel, 0.45)
	var hov_bg: Color = karte_hover_farbe()

	# Ausgewählter Tab: sauber erhöht, bündig mit dem Panel, ohne klobigen blauen Balken oben
	var tab_sel: StyleBoxFlat = StyleBoxFlat.new()
	tab_sel.bg_color = panel_bg
	tab_sel.border_color = rand_c.lightened(0.14) if not ist_hell() else rand_c.darkened(0.08)
	tab_sel.border_width_left = 1
	tab_sel.border_width_top = 1
	tab_sel.border_width_right = 1
	tab_sel.border_width_bottom = 0
	tab_sel.corner_radius_top_left = 7
	tab_sel.corner_radius_top_right = 7
	tab_sel.corner_radius_bottom_left = 0
	tab_sel.corner_radius_bottom_right = 0
	tab_sel.content_margin_left = float(pad_x)
	tab_sel.content_margin_right = float(pad_x)
	tab_sel.content_margin_top = float(pad_y)
	tab_sel.content_margin_bottom = float(pad_y + 1)
	tab_sel.expand_margin_bottom = 1.0

	# Nicht ausgewählte Tabs: ruhig, gut lesbar, klarer Abstand
	var tab_unsel: StyleBoxFlat = StyleBoxFlat.new()
	tab_unsel.bg_color = unsel_bg
	tab_unsel.border_color = rand_c
	tab_unsel.set_border_width_all(1)
	tab_unsel.border_width_bottom = 0
	tab_unsel.corner_radius_top_left = 7
	tab_unsel.corner_radius_top_right = 7
	tab_unsel.corner_radius_bottom_left = 0
	tab_unsel.corner_radius_bottom_right = 0
	tab_unsel.content_margin_left = float(pad_x)
	tab_unsel.content_margin_right = float(pad_x)
	tab_unsel.content_margin_top = float(pad_y)
	tab_unsel.content_margin_bottom = float(pad_y)

	# Hover-Tab
	var tab_hov: StyleBoxFlat = tab_unsel.duplicate() as StyleBoxFlat
	tab_hov.bg_color = hov_bg
	tab_hov.border_color = rand_c.lightened(0.12) if not ist_hell() else rand_c.darkened(0.06)

	# Focus ohne extra Rahmen
	var tab_foc: StyleBoxFlat = tab_sel.duplicate() as StyleBoxFlat

	# Tabbar-Hintergrund transparent, Panel darunter sauber gerahmt
	var bar_bg: StyleBoxEmpty = StyleBoxEmpty.new()

	var panel_sb: StyleBoxFlat = StyleBoxFlat.new()
	panel_sb.bg_color = panel_bg
	panel_sb.border_color = tab_sel.border_color
	panel_sb.set_border_width_all(1)
	panel_sb.corner_radius_top_left = 0
	panel_sb.corner_radius_top_right = 8
	panel_sb.corner_radius_bottom_left = 8
	panel_sb.corner_radius_bottom_right = 8
	panel_sb.content_margin_left = float(panel_pad)
	panel_sb.content_margin_right = float(panel_pad)
	panel_sb.content_margin_top = float(panel_pad)
	panel_sb.content_margin_bottom = float(panel_pad)

	tabs.add_theme_stylebox_override("tab_selected", tab_sel)
	tabs.add_theme_stylebox_override("tab_unselected", tab_unsel)
	tabs.add_theme_stylebox_override("tab_hovered", tab_hov)
	tabs.add_theme_stylebox_override("tab_focus", tab_foc)
	tabs.add_theme_stylebox_override("tabbar_background", bar_bg)
	tabs.add_theme_stylebox_override("panel", panel_sb)

	tabs.add_theme_color_override("font_selected_color", text_primaer())
	tabs.add_theme_color_override("font_hovered_color", text_primaer())
	tabs.add_theme_color_override("font_unselected_color", text_sekundaer())
	tabs.add_theme_font_size_override("font_size", schrift(font_groesse))
	tabs.add_theme_constant_override("side_margin", 0)

	var tb: TabBar = tabs.get_tab_bar()
	if tb != null:
		tb.add_theme_constant_override("h_separation", 6)
		tb.add_theme_stylebox_override("tab_selected", tab_sel)
		tb.add_theme_stylebox_override("tab_unselected", tab_unsel)
		tb.add_theme_stylebox_override("tab_hovered", tab_hov)
		tb.add_theme_stylebox_override("tab_focus", tab_foc)
		tb.add_theme_color_override("font_selected_color", text_primaer())
		tb.add_theme_color_override("font_hovered_color", text_primaer())
		tb.add_theme_color_override("font_unselected_color", text_sekundaer())
		tb.add_theme_font_size_override("font_size", schrift(font_groesse))


## farbe: eigene Textfarbe (z. B. Akzent oder Art-Farbe) – wird bei Bedarf lesbar gemacht.
static func style_label(lbl: Label, groesse: int = 14, sekundaer: bool = false, farbe: Color = Color.TRANSPARENT) -> void:
	lbl.add_theme_font_size_override("font_size", schrift(groesse))
	if farbe.a > 0.0:
		lbl.add_theme_color_override("font_color", lesbar(farbe))
	else:
		lbl.add_theme_color_override("font_color", text_sekundaer() if sekundaer else text_primaer())


static func mache_sektion_titel(text: String) -> Label:
	var lbl: Label = Label.new()
	lbl.text = text.to_upper()
	style_label(lbl, 11, true)
	return lbl


## Filter-Chip (Pille) mit farbigem Punkt, wie in PflanzenFilterLeiste und DekoFilterLeiste.
static func mache_filter_chip(text: String, aktiv: bool, punkt: Color = Color.TRANSPARENT) -> Button:
	var btn: Button = Button.new()
	btn.text = ("● " if punkt.a > 0.0 else "") + text
	# Mit der Maus mind. 28 px hoch (auf Handy/Tablet sorgt TouchAnpassung für die Höhe)
	style_button(btn, "werkzeug_aktiv" if aktiv else "neutral", 99, 9, 5, 12)
	btn.custom_minimum_size.y = maxf(btn.custom_minimum_size.y, 28.0)
	if punkt.a > 0.0 and not aktiv:
		var farbe: Color = punkt.lightened(0.2) if not ist_hell() else punkt.darkened(0.25)
		btn.add_theme_color_override("font_color", lesbar(farbe, [karte_farbe()]))
	return btn


static func mache_badge(text: String, badge_farbe: Color) -> PanelContainer:
	var pc: PanelContainer = PanelContainer.new()
	var flaeche: Color = Color(badge_farbe.r, badge_farbe.g, badge_farbe.b, 0.18)
	pc.add_theme_stylebox_override("panel", box(flaeche, Color(badge_farbe.r, badge_farbe.g, badge_farbe.b, 0.48), 99, 1, 9, 3))
	var lbl: Label = Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", schrift(MIN_SCHRIFT))
	# Abzeichen liegen auf Leisten oder Karten – auf beiden lesbar
	var unter: Array[Color] = [panel_farbe().blend(flaeche), karte_farbe().blend(flaeche)]
	lbl.add_theme_color_override("font_color", lesbar(badge_farbe.lightened(0.28) if not ist_hell() else badge_farbe.darkened(0.25), unter))
	pc.add_child(lbl)
	return pc


# --- Fertige Bausteine: damit alle Leisten & Dialoge gleich aussehen ---

static func mache_label(text: String, groesse: int = 13, sekundaer: bool = false, farbe: Color = Color.TRANSPARENT) -> Label:
	var lbl: Label = Label.new()
	lbl.text = text
	style_label(lbl, groesse, sekundaer, farbe)
	return lbl


## Anklickbarer Link in Akzentfarbe, öffnet die Adresse im Browser.
static func mache_link(text: String, adresse: String, groesse: int = 13) -> LinkButton:
	var link: LinkButton = LinkButton.new()
	link.text = text
	link.tooltip_text = adresse
	link.underline = LinkButton.UNDERLINE_MODE_ALWAYS
	link.add_theme_font_size_override("font_size", schrift(groesse))
	for farbe_name: String in ["font_color", "font_focus_color"]:
		link.add_theme_color_override(farbe_name, akzent())
	for farbe_name: String in ["font_hover_color", "font_pressed_color"]:
		link.add_theme_color_override(farbe_name, akzent().lightened(0.25))
	link.pressed.connect(PflanzenWiki.oeffne.bind(adresse))
	return link


## Grauer Hinweistext mit Zeilenumbruch.
static func mache_hinweis(text: String, groesse: int = 12) -> Label:
	var lbl: Label = mache_label(text, groesse, true)
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return lbl


## typ: "neutral", "primaer", "gefahr", "werkzeug_aktiv", "ghost"
static func mache_button(text: String, typ: String = "neutral", schrift_groesse: int = 13) -> Button:
	var btn: Button = Button.new()
	btn.text = text
	style_button(btn, typ, 7, 10, 6, schrift_groesse)
	return btn


## Wunschgröße eines Fensters, aber nie größer als der Bildschirm (wichtig auf Handys).
static func fenster_groesse(wunsch: Vector2, ctrl: Control) -> Vector2:
	return wunsch.min(ctrl.get_viewport_rect().size - Vector2(24.0, 24.0))


static func mache_checkbox(text: String, schrift_groesse: int = 13) -> CheckBox:
	var check: CheckBox = CheckBox.new()
	check.text = text
	check.add_theme_font_size_override("font_size", schrift(schrift_groesse))
	for farbe_name: String in ["font_color", "font_pressed_color", "font_hover_color", "font_hover_pressed_color", "font_focus_color"]:
		check.add_theme_color_override(farbe_name, text_primaer())
	var leer: StyleBoxEmpty = StyleBoxEmpty.new()
	var hover: StyleBoxFlat = box(Color(akzent(), 0.08), Color.TRANSPARENT, 6, 0, 4, 2)
	for zustand: String in ["normal", "pressed"]:
		check.add_theme_stylebox_override(zustand, leer)
	check.add_theme_stylebox_override("focus", fokus_rahmen(6))
	check.add_theme_stylebox_override("hover", hover)
	check.add_theme_stylebox_override("hover_pressed", hover)
	return check


static func mache_eingabe(text: String, platzhalter: String = "", schrift_groesse: int = 14) -> LineEdit:
	var edit: LineEdit = LineEdit.new()
	edit.text = text
	edit.placeholder_text = platzhalter
	style_input(edit, 10, 7, schrift_groesse)
	return edit


static func mache_auswahl(eintraege: Array[String], gewaehlt: int, schrift_groesse: int = 13) -> OptionButton:
	var auswahl: OptionButton = OptionButton.new()
	for text: String in eintraege:
		auswahl.add_item(text)
	auswahl.selected = gewaehlt
	style_button(auswahl, "neutral", 7, 10, 6, schrift_groesse)
	return auswahl


static func mache_cm_spin(wert: float, min_wert: float, max_wert: float, schritt: float) -> SpinBox:
	var sb: SpinBox = SpinBox.new()
	sb.min_value = min_wert
	sb.max_value = max_wert
	sb.step = schritt
	sb.value = wert
	sb.suffix = " cm"
	sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sb.custom_minimum_size = Vector2(0.0, 34.0)
	style_spin_pfeile(sb)
	return sb


## Pfeile der Zahlenfelder in Textfarbe (die Standard-Pfeile sind im hellen Theme kaum zu sehen).
static func style_spin_pfeile(sb: SpinBox) -> void:
	for seite: String in ["up", "down"]:
		sb.add_theme_color_override(seite + "_icon_modulate", text_sekundaer())
		sb.add_theme_color_override(seite + "_hover_icon_modulate", akzent())
		sb.add_theme_color_override(seite + "_pressed_icon_modulate", akzent())
		sb.add_theme_color_override(seite + "_disabled_icon_modulate", Color(text_sekundaer(), 0.35))


static func mache_raster(spalten: int) -> GridContainer:
	var grid: GridContainer = GridContainer.new()
	grid.columns = spalten
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	return grid


static func mache_abstand(hoehe: float) -> Control:
	var c: Control = Control.new()
	c.custom_minimum_size = Vector2(0.0, hoehe)
	return c


## Farbiger Punkt + Text, z. B. als Überschrift "● Gute Nachbarn".
static func mache_punkt_label(text: String, punkt_farbe: Color) -> HBoxContainer:
	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	hb.add_child(_mache_punkt(punkt_farbe))
	hb.add_child(mache_label(text, 12))
	return hb


## Farbiger Punkt + "Titel:" + Wert, z. B. "● Sonne:  Vollsonnig".
static func mache_info_zeile(titel: String, wert: String, punkt_farbe: Color) -> HBoxContainer:
	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	hb.add_child(_mache_punkt(punkt_farbe))
	var titel_lbl: Label = mache_label(titel + ":", 12, true)
	titel_lbl.custom_minimum_size = Vector2(74.0, 0.0)
	hb.add_child(titel_lbl)
	var wert_lbl: Label = mache_label(wert if not wert.is_empty() else "–", 12)
	wert_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wert_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hb.add_child(wert_lbl)
	return hb


## "Bezeichnung ........ Wert"
static func mache_stat_zeile(bezeichnung: String, wert: String) -> HBoxContainer:
	var hb: HBoxContainer = HBoxContainer.new()
	var l: Label = mache_label(bezeichnung, 12, true)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(l)
	hb.add_child(mache_label(wert, 13))
	return hb


static func mache_vorschaubild(kantenlaenge: float, bild_pfad: String) -> TextureRect:
	var bild: TextureRect = TextureRect.new()
	bild.custom_minimum_size = Vector2(kantenlaenge, kantenlaenge)
	bild.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bild.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bild.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	bild.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bild.texture = GartenDatenbankService.lade_textur(bild_pfad)
	return bild


static func leere(container: Node) -> void:
	for kind: Node in container.get_children():
		kind.queue_free()


## Farbe für eine Mischkultur-Bewertung (gut / schlecht / neutral).
static func status_farbe(status: String) -> Color:
	match status:
		MischkulturService.STATUS_GUT:
			return AKZENT_ERNTE
		MischkulturService.STATUS_SCHLECHT:
			return AKZENT_GEFAHR
		_:
			return AKZENT_AUSSAAT


static func _mache_punkt(farbe: Color) -> ColorRect:
	var punkt: ColorRect = ColorRect.new()
	punkt.custom_minimum_size = Vector2(8.0, 8.0)
	punkt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	punkt.color = farbe
	punkt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return punkt


## Großer Listen-Knopf: Symbol links, Titel (und optional Untertitel) rechts daneben.
## aktiv = hervorgehoben (z. B. gewähltes Werkzeug).
static func mache_listen_button(symbol: Control, titel: String, untertitel: String, aktiv: bool) -> Button:
	var btn: Button = Button.new()
	# Der sichtbare Text steckt in eigenen Labels – Screenreader bekommen ihn hier
	btn.accessibility_name = titel if untertitel.is_empty() else "%s, %s" % [titel, untertitel]
	btn.custom_minimum_size = Vector2(0.0, 38.0 if untertitel.is_empty() else 54.0)
	style_button(btn, "werkzeug_aktiv" if aktiv else "neutral", 9, 10, 6, 13)

	var zeile: HBoxContainer = HBoxContainer.new()
	zeile.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	zeile.offset_left = 10.0
	zeile.offset_right = -8.0
	zeile.add_theme_constant_override("separation", 10)
	zeile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(zeile)

	symbol.mouse_filter = Control.MOUSE_FILTER_IGNORE
	symbol.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	zeile.add_child(symbol)

	var texte: VBoxContainer = VBoxContainer.new()
	texte.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texte.alignment = BoxContainer.ALIGNMENT_CENTER
	texte.add_theme_constant_override("separation", 2)
	texte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	zeile.add_child(texte)

	var titel_lbl: Label = mache_label(titel, 13)
	titel_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texte.add_child(titel_lbl)
	if not untertitel.is_empty():
		var unter_lbl: Label = mache_label(untertitel, 11, true)
		unter_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		texte.add_child(unter_lbl)
	return btn


## Merkmale als kleine farbige Abzeichen, die umbrechen.
static func mache_merkmal_badges(merkmale: Array[String]) -> HFlowContainer:
	var fluss: HFlowContainer = HFlowContainer.new()
	fluss.add_theme_constant_override("h_separation", 4)
	fluss.add_theme_constant_override("v_separation", 4)
	for m: String in PflanzenMerkmale.sortiert_mit_abgeleiteten(merkmale):
		var badge: PanelContainer = mache_badge(PflanzenMerkmale.merkmal_text(m), PflanzenMerkmale.merkmal_farbe(m))
		badge.tooltip_text = String(PflanzenMerkmale.merkmal(m).get("info", ""))
		fluss.add_child(badge)
	return fluss


## Kleines Farbfeld, z. B. als Symbol für ein Werkzeug.
static func mache_farbfeld(farbe: Color, rund: bool = false) -> PanelContainer:
	var feld: PanelContainer = PanelContainer.new()
	feld.custom_minimum_size = Vector2(16.0, 16.0)
	feld.add_theme_stylebox_override("panel", box(farbe, Color(1.0, 1.0, 1.0, 0.25), 8 if rund else 4, 1, 0, 0))
	return feld
