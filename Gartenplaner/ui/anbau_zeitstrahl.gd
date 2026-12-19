class_name AnbauZeitstrahl
extends Control
## Zeitstrahl über das Jahr: pro Pflanze eine Zeile mit bis zu vier Balken (Vorzucht, Aussaat/Pflanzen, Ernte, Blüte).
## Eine senkrechte Linie zeigt das heutige Datum, der laufende Monat ist hinterlegt.

const MONAT_KURZ: Array[String] = ["Jan", "Feb", "Mär", "Apr", "Mai", "Jun", "Jul", "Aug", "Sep", "Okt", "Nov", "Dez"]
const NAMEN_BREITE: float = 190.0
const KOPF_HOEHE: float = 26.0
const ZEILEN_HOEHE: float = 38.0
const BALKEN_HOEHE: float = 5.0
const BALKEN_ABSTAND: float = 3.0

## Zeilen aus AnbauUebersichtService.sammle()
var _zeilen: Array[Dictionary] = []
## Heute als Position im Jahr (0.0–12.0), siehe AnbauUebersichtService.heute_als_monat()
var _heute: float = 0.0
var _hover_zeile: int = -1


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	size_flags_horizontal = Control.SIZE_EXPAND_FILL


func zeige(zeilen: Array[Dictionary], heute: float) -> void:
	_zeilen = zeilen
	_heute = clampf(heute, 0.0, 12.0)
	custom_minimum_size = Vector2(NAMEN_BREITE + 12.0 * 40.0, KOPF_HOEHE + ZEILEN_HOEHE * float(maxi(_zeilen.size(), 1)) + 6.0)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var zeile: int = floori(((event as InputEventMouseMotion).position.y - KOPF_HOEHE) / ZEILEN_HOEHE)
		if zeile < 0 or zeile >= _zeilen.size():
			zeile = -1
		if zeile != _hover_zeile:
			_hover_zeile = zeile
			tooltip_text = _tooltip(zeile)
			queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT and _hover_zeile != -1:
		_hover_zeile = -1
		queue_redraw()


func _tooltip(zeile: int) -> String:
	if zeile < 0:
		return ""
	var e: PflanzeEintrag = _zeilen[zeile]["eintrag"]
	return "%s\nVorzucht: %s\n%s: %s\nErnte: %s\nBlüte: %s" % [
		e.pflanzen_name,
		PflanzeEintrag.monate_text(e.vorzucht_monate),
		e.aussaat_wort(),
		PflanzeEintrag.monate_text(e.aussaat_monate),
		PflanzeEintrag.monate_text(e.ernte_monate),
		PflanzeEintrag.monate_text(e.bluete_monate)]


func _draw() -> void:
	var font: Font = ThemeDB.fallback_font
	var monat_breite: float = (size.x - NAMEN_BREITE) / 12.0
	if monat_breite < 8.0:
		return
	var text_farbe: Color = GartenTheme.text_primaer()
	var text_leise: Color = GartenTheme.text_sekundaer()
	var linie: Color = GartenTheme.rand_farbe()
	var akt_monat: int = clampi(floori(_heute), 0, 11)

	# Laufenden Monat hinterlegen
	draw_rect(Rect2(NAMEN_BREITE + float(akt_monat) * monat_breite, 0.0, monat_breite, size.y), Color(GartenTheme.akzent(), 0.10), true)

	# Kopf mit Monatsnamen und senkrechte Trennlinien
	for m: int in range(12):
		var x: float = NAMEN_BREITE + float(m) * monat_breite
		var txt: String = MONAT_KURZ[m]
		var tw: float = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		draw_string(font, Vector2(x + (monat_breite - tw) * 0.5, 17.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12,
			GartenTheme.akzent() if m == akt_monat else text_leise)
		draw_line(Vector2(x, KOPF_HOEHE - 4.0), Vector2(x, size.y), Color(linie, 0.5), 1.0)

	# Zeilen
	for i: int in range(_zeilen.size()):
		var z: Dictionary = _zeilen[i]
		var e: PflanzeEintrag = z["eintrag"]
		var y: float = KOPF_HOEHE + float(i) * ZEILEN_HOEHE
		if i == _hover_zeile:
			draw_rect(Rect2(0.0, y, size.x, ZEILEN_HOEHE), Color(GartenTheme.akzent(), 0.08), true)
		elif i % 2 == 1:
			draw_rect(Rect2(0.0, y, size.x, ZEILEN_HOEHE), Color(linie, 0.18), true)

		# Name mit Farbpunkt und Anzahl
		draw_circle(Vector2(10.0, y + ZEILEN_HOEHE * 0.5), 5.0, e.farbe)
		var name_txt: String = "%s  ×%d" % [e.pflanzen_name, int(z["anzahl"])]
		draw_string(font, Vector2(22.0, y + ZEILEN_HOEHE * 0.5 + 5.0), name_txt, HORIZONTAL_ALIGNMENT_LEFT, NAMEN_BREITE - 28.0, 13, text_farbe)

		var balken_y: float = y + (ZEILEN_HOEHE - BALKEN_HOEHE * 4.0 - BALKEN_ABSTAND * 3.0) * 0.5
		_zeichne_balken(e.vorzucht_monate, balken_y, monat_breite, GartenTheme.AKZENT_VORZUCHT)
		_zeichne_balken(e.aussaat_monate, balken_y + BALKEN_HOEHE + BALKEN_ABSTAND, monat_breite, GartenTheme.AKZENT_AUSSAAT)
		_zeichne_balken(e.ernte_monate, balken_y + (BALKEN_HOEHE + BALKEN_ABSTAND) * 2.0, monat_breite, GartenTheme.AKZENT_ERNTE)
		_zeichne_balken(e.bluete_monate, balken_y + (BALKEN_HOEHE + BALKEN_ABSTAND) * 3.0, monat_breite, GartenTheme.AKZENT_BLUETE)

	if _zeilen.is_empty():
		draw_string(font, Vector2(NAMEN_BREITE + 12.0, KOPF_HOEHE + 22.0), "Noch keine Pflanzen im Plan.", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, text_leise)

	# Heute: senkrechter Strich über alle Zeilen
	var heute_x: float = NAMEN_BREITE + _heute * monat_breite
	var gefahr: Color = GartenTheme.AKZENT_GEFAHR
	draw_line(Vector2(heute_x, KOPF_HOEHE - 6.0), Vector2(heute_x, size.y), gefahr, 2.0)
	draw_colored_polygon(PackedVector2Array([
		Vector2(heute_x - 5.0, KOPF_HOEHE - 10.0), Vector2(heute_x + 5.0, KOPF_HOEHE - 10.0), Vector2(heute_x, KOPF_HOEHE - 3.0)]), gefahr)


## Zusammenhängende Monate als ein abgerundeter Balken.
func _zeichne_balken(monate: Array[int], y: float, monat_breite: float, farbe: Color) -> void:
	var aktiv: Array[bool] = []
	aktiv.resize(12)
	for m: int in monate:
		if m >= 1 and m <= 12:
			aktiv[m - 1] = true
	var start: int = -1
	for m: int in range(13):
		var an: bool = m < 12 and aktiv[m]
		if an and start < 0:
			start = m
		elif not an and start >= 0:
			var sb: StyleBoxFlat = StyleBoxFlat.new()
			sb.bg_color = farbe
			sb.set_corner_radius_all(3)
			var x0: float = NAMEN_BREITE + float(start) * monat_breite + 2.0
			var breite: float = float(m - start) * monat_breite - 4.0
			draw_style_box(sb, Rect2(x0, y, breite, BALKEN_HOEHE))
			start = -1
