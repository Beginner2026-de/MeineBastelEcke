class_name GartenTheme
extends RefCounted

# Moderne Akzentfarben für den Gartenplaner
const AKZENT_GRUEN: Color = Color("#3eb875")
const AKZENT_GRUEN_HOVER: Color = Color("#4ecc86")
const AKZENT_GRUEN_DUNKEL: Color = Color("#2a8c57")

const AKZENT_VORZUCHT: Color = Color("#8f7cf5")
const AKZENT_AUSSAAT: Color = Color("#f0a23a")
const AKZENT_ERNTE: Color = Color("#46c26e")

const AKZENT_GEFAHR: Color = Color("#e05252")
const AKZENT_GEFAHR_HOVER: Color = Color("#ef6767")


static func basis_bg() -> Color:
	return RenderingServer.get_default_clear_color()


static func ist_hell() -> bool:
	return basis_bg().get_luminance() > 0.55


static func panel_farbe() -> Color:
	var bg: Color = basis_bg()
	if ist_hell():
		return Color(1.0, 1.0, 1.0, 0.98)
	return bg.lightened(0.065)


static func karte_farbe() -> Color:
	var bg: Color = basis_bg()
	if ist_hell():
		return Color("#f4f6f8")
	return bg.lightened(0.11)


static func karte_hover_farbe() -> Color:
	var bg: Color = basis_bg()
	if ist_hell():
		return Color("#e8edf2")
	return bg.lightened(0.17)


static func rand_farbe() -> Color:
	var bg: Color = basis_bg()
	if ist_hell():
		return Color("#d5dce3")
	return bg.lightened(0.18)


static func text_primaer() -> Color:
	if ist_hell():
		return Color("#16202a")
	return Color("#eef2f6")


static func text_sekundaer() -> Color:
	if ist_hell():
		return Color("#5c6a78")
	return Color("#96a3b0")


static func canvas_bg() -> Color:
	var bg: Color = basis_bg()
	if ist_hell():
		return Color("#e3e9e4")
	return bg.darkened(0.22)


static func box(
	hintergrund: Color,
	rand: Color = Color.TRANSPARENT,
	radius: int = 8,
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
	radius: int = 12,
	schatten_groesse: int = 18,
	pad_x: int = 14,
	pad_y: int = 12
) -> StyleBoxFlat:
	var s: StyleBoxFlat = box(hintergrund, rand, radius, 1, pad_x, pad_y)
	s.shadow_color = Color(0.0, 0.0, 0.0, 0.28 if not ist_hell() else 0.14)
	s.shadow_size = schatten_groesse
	s.shadow_offset = Vector2(0.0, 6.0)
	return s


static func style_button(
	btn: Button,
	typ: String = "neutral",
	radius: int = 8,
	pad_x: int = 12,
	pad_y: int = 7,
	schrift_groesse: int = 15
) -> void:
	var normal_bg: Color = karte_farbe()
	var hover_bg: Color = karte_hover_farbe()
	var press_bg: Color = karte_hover_farbe().lightened(0.06)
	var border_col: Color = rand_farbe()
	var text_col: Color = text_primaer()
	var border_hover: Color = AKZENT_GRUEN

	match typ:
		"primaer":
			normal_bg = AKZENT_GRUEN
			hover_bg = AKZENT_GRUEN_HOVER
			press_bg = AKZENT_GRUEN_DUNKEL
			border_col = AKZENT_GRUEN_DUNKEL
			border_hover = Color(1.0, 1.0, 1.0, 0.35)
			text_col = Color("#0c1f14")
		"gefahr":
			normal_bg = Color(AKZENT_GEFAHR.r, AKZENT_GEFAHR.g, AKZENT_GEFAHR.b, 0.18)
			hover_bg = AKZENT_GEFAHR
			press_bg = AKZENT_GEFAHR.darkened(0.18)
			border_col = Color(AKZENT_GEFAHR.r, AKZENT_GEFAHR.g, AKZENT_GEFAHR.b, 0.55)
			border_hover = AKZENT_GEFAHR_HOVER
			text_col = Color("#ffdede") if not ist_hell() else Color("#9e1c1c")
		"werkzeug_aktiv":
			normal_bg = Color(AKZENT_GRUEN.r, AKZENT_GRUEN.g, AKZENT_GRUEN.b, 0.22)
			hover_bg = Color(AKZENT_GRUEN.r, AKZENT_GRUEN.g, AKZENT_GRUEN.b, 0.30)
			press_bg = Color(AKZENT_GRUEN.r, AKZENT_GRUEN.g, AKZENT_GRUEN.b, 0.36)
			border_col = AKZENT_GRUEN
			border_hover = AKZENT_GRUEN_HOVER
			text_col = text_primaer()
		"ghost":
			normal_bg = Color(0.0, 0.0, 0.0, 0.0)
			hover_bg = karte_hover_farbe()
			press_bg = karte_farbe()
			border_col = Color(0.0, 0.0, 0.0, 0.0)
			border_hover = rand_farbe()
			text_col = text_primaer()
		_:
			pass

	var sb_norm: StyleBoxFlat = box(normal_bg, border_col, radius, 1, pad_x, pad_y)
	var sb_hover: StyleBoxFlat = box(hover_bg, border_hover, radius, 1, pad_x, pad_y)
	var sb_press: StyleBoxFlat = box(press_bg, border_hover, radius, 1, pad_x, pad_y)
	var sb_dis: StyleBoxFlat = box(Color(normal_bg.r, normal_bg.g, normal_bg.b, 0.35), Color(border_col.r, border_col.g, border_col.b, 0.25), radius, 1, pad_x, pad_y)

	btn.add_theme_stylebox_override("normal", sb_norm)
	btn.add_theme_stylebox_override("hover", sb_hover)
	btn.add_theme_stylebox_override("pressed", sb_press)
	btn.add_theme_stylebox_override("focus", sb_hover)
	btn.add_theme_stylebox_override("disabled", sb_dis)
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", Color.WHITE if typ == "gefahr" else text_col)
	btn.add_theme_color_override("font_pressed_color", Color.WHITE if typ == "gefahr" else text_col)
	btn.add_theme_color_override("font_focus_color", text_col)
	btn.add_theme_color_override("font_disabled_color", text_sekundaer())
	btn.add_theme_font_size_override("font_size", schrift_groesse)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func style_input(ctrl: Control, pad_x: int = 10, pad_y: int = 6, schrift_groesse: int = 15) -> void:
	var bg: Color = basis_bg().darkened(0.1) if not ist_hell() else Color("#ffffff")
	var sb_norm: StyleBoxFlat = box(bg, rand_farbe(), 7, 1, pad_x, pad_y)
	var sb_focus: StyleBoxFlat = box(bg, AKZENT_GRUEN, 7, 1, pad_x, pad_y)
	ctrl.add_theme_stylebox_override("normal", sb_norm)
	ctrl.add_theme_stylebox_override("focus", sb_focus)
	ctrl.add_theme_color_override("font_color", text_primaer())
	ctrl.add_theme_color_override("font_placeholder_color", text_sekundaer())
	ctrl.add_theme_font_size_override("font_size", schrift_groesse)


static func style_label(lbl: Label, groesse: int = 14, sekundaer: bool = false, farbe: Color = Color.TRANSPARENT) -> void:
	lbl.add_theme_font_size_override("font_size", groesse)
	if farbe.a > 0.0:
		lbl.add_theme_color_override("font_color", farbe)
	else:
		lbl.add_theme_color_override("font_color", text_sekundaer() if sekundaer else text_primaer())


static func mache_sektion_titel(text: String) -> Label:
	var lbl: Label = Label.new()
	lbl.text = text.to_upper()
	style_label(lbl, 11, true)
	return lbl


static func mache_badge(text: String, akzent: Color) -> PanelContainer:
	var pc: PanelContainer = PanelContainer.new()
	pc.add_theme_stylebox_override(
		"panel",
		box(Color(akzent.r, akzent.g, akzent.b, 0.18), Color(akzent.r, akzent.g, akzent.b, 0.48), 99, 1, 9, 3)
	)
	var lbl: Label = Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", akzent.lightened(0.28) if not ist_hell() else akzent.darkened(0.25))
	pc.add_child(lbl)
	return pc
