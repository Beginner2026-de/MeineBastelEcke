class_name JahresKalenderBar
extends Control
## Zeigt Vorzucht, Aussaat, Ernte und (falls vorhanden) Blüte als Reihen über die zwölf Monate.

const MONAT_KURZ: Array[String] = ["J", "F", "M", "A", "M", "J", "J", "A", "S", "O", "N", "D"]

var _vorzucht: Array[bool] = []
var _aussaat: Array[bool] = []
var _ernte: Array[bool] = []
var _bluete: Array[bool] = []
var _mit_bluete: bool = false
var _kompakt: bool = false


func _init() -> void:
	custom_minimum_size = Vector2(180.0, _kopf_hoehe() + 48.0)
	_reset_arrays()


func _reset_arrays() -> void:
	_vorzucht.resize(12)
	_aussaat.resize(12)
	_ernte.resize(12)
	_bluete.resize(12)
	for i: int in range(12):
		_vorzucht[i] = false
		_aussaat[i] = false
		_ernte[i] = false
		_bluete[i] = false


## Monate als Nummern 1–12, so wie sie in PflanzeEintrag stehen.
## Ohne Blütemonate bleibt es bei drei Reihen.
func setze_monate(vorzucht: Array[int], aussaat: Array[int], ernte: Array[int], kompakt: bool = false, bluete: Array[int] = []) -> void:
	_kompakt = kompakt
	_mit_bluete = not bluete.is_empty()
	var reihen: float = 4.0 if _mit_bluete else 3.0
	custom_minimum_size = Vector2(140.0, 5.0 + reihen * 7.0) if kompakt else Vector2(180.0, _kopf_hoehe() + reihen * 16.0)
	_reset_arrays()
	_markiere(_vorzucht, vorzucht)
	_markiere(_aussaat, aussaat)
	_markiere(_ernte, ernte)
	_markiere(_bluete, bluete)
	queue_redraw()


func zeige_pflanze(eintrag: PflanzeEintrag, kompakt: bool = false) -> void:
	setze_monate(eintrag.vorzucht_monate, eintrag.aussaat_monate, eintrag.ernte_monate, kompakt, eintrag.bluete_monate)


## Monatsbuchstaben in lesbarer Größe (mind. 12 px bzw. 12 sp, Skill ui-design)
func _monat_schrift() -> int:
	return GartenTheme.schrift(12)


func _kopf_hoehe() -> float:
	return float(_monat_schrift()) + 6.0


static func _markiere(ziel: Array[bool], monate: Array[int]) -> void:
	for m: int in monate:
		if m >= 1 and m <= 12:
			ziel[m - 1] = true


func _draw() -> void:
	var font: Font = ThemeDB.fallback_font
	var w: float = size.x
	var h: float = size.y
	if w < 40.0 or h < 16.0:
		return

	var gap: float = 2.0
	var zell_w: float = (w - gap * 11.0) / 12.0
	var leer_col: Color = GartenTheme.karte_farbe()
	var text_col: Color = GartenTheme.text_sekundaer()

	if _kompakt:
		var zeile_h: float = 5.0
		var y0: float = 2.0
		for i: int in range(12):
			var x: float = float(i) * (zell_w + gap)
			draw_rect(Rect2(x, y0, zell_w, zeile_h), GartenTheme.AKZENT_VORZUCHT if _vorzucht[i] else leer_col, true)
			draw_rect(Rect2(x, y0 + zeile_h + 2.0, zell_w, zeile_h), GartenTheme.AKZENT_AUSSAAT if _aussaat[i] else leer_col, true)
			draw_rect(Rect2(x, y0 + (zeile_h + 2.0) * 2.0, zell_w, zeile_h), GartenTheme.AKZENT_ERNTE if _ernte[i] else leer_col, true)
			if _mit_bluete:
				draw_rect(Rect2(x, y0 + (zeile_h + 2.0) * 3.0, zell_w, zeile_h), GartenTheme.AKZENT_BLUETE if _bluete[i] else leer_col, true)
		return

	var kopf_h: float = _kopf_hoehe()
	var m_schrift: int = _monat_schrift()
	var m_y: float = (kopf_h - 3.0 + font.get_ascent(m_schrift) - font.get_descent(m_schrift)) * 0.5
	var reihen: float = 4.0 if _mit_bluete else 3.0
	var reihe_h: float = (h - kopf_h - 3.0 * (reihen - 1.0)) / reihen
	for i: int in range(12):
		var x: float = float(i) * (zell_w + gap)
		var m_txt: String = MONAT_KURZ[i]
		var tw: float = font.get_string_size(m_txt, HORIZONTAL_ALIGNMENT_CENTER, -1, m_schrift).x
		draw_string(font, Vector2(x + (zell_w - tw) * 0.5, m_y), m_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, m_schrift, text_col)

		var y_v: float = kopf_h
		var y_a: float = kopf_h + reihe_h + 3.0
		var y_e: float = kopf_h + (reihe_h + 3.0) * 2.0

		_draw_pill(Rect2(x, y_v, zell_w, reihe_h), GartenTheme.AKZENT_VORZUCHT if _vorzucht[i] else leer_col)
		_draw_pill(Rect2(x, y_a, zell_w, reihe_h), GartenTheme.AKZENT_AUSSAAT if _aussaat[i] else leer_col)
		_draw_pill(Rect2(x, y_e, zell_w, reihe_h), GartenTheme.AKZENT_ERNTE if _ernte[i] else leer_col)
		if _mit_bluete:
			_draw_pill(Rect2(x, kopf_h + (reihe_h + 3.0) * 3.0, zell_w, reihe_h), GartenTheme.AKZENT_BLUETE if _bluete[i] else leer_col)


func _draw_pill(rect: Rect2, col: Color) -> void:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(3)
	draw_style_box(sb, rect)
