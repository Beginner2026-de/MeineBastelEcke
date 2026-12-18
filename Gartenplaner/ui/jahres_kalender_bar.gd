class_name JahresKalenderBar
extends Control

const MONAT_KURZ: Array[String] = ["J", "F", "M", "A", "M", "J", "J", "A", "S", "O", "N", "D"]
const MONAT_NAMEN: Dictionary = {
	"januar": 0, "jan": 0, "jänner": 0,
	"februar": 1, "feb": 1,
	"märz": 2, "maerz": 2, "mrz": 2, "mär": 2,
	"april": 3, "apr": 3,
	"mai": 4,
	"juni": 5, "jun": 5,
	"juli": 6, "jul": 6,
	"august": 7, "aug": 7,
	"september": 8, "sep": 8, "sept": 8,
	"oktober": 9, "okt": 9,
	"november": 10, "nov": 10,
	"dezember": 11, "dez": 11,
}

var _vorzucht: Array[bool] = []
var _aussaat: Array[bool] = []
var _ernte: Array[bool] = []
var _kompakt: bool = false


func _init() -> void:
	custom_minimum_size = Vector2(180.0, 62.0)
	_reset_arrays()


func _reset_arrays() -> void:
	_vorzucht.resize(12)
	_aussaat.resize(12)
	_ernte.resize(12)
	for i: int in range(12):
		_vorzucht[i] = false
		_aussaat[i] = false
		_ernte[i] = false


func setze_zeitraeume(vorzucht_txt: String, aussaat_txt: String, ernte_txt: String, kompakt: bool = false) -> void:
	_kompakt = kompakt
	custom_minimum_size = Vector2(140.0, 26.0) if kompakt else Vector2(180.0, 64.0)
	_vorzucht = parse_monate(vorzucht_txt)
	_aussaat = parse_monate(aussaat_txt)
	_ernte = parse_monate(ernte_txt)
	queue_redraw()


static func parse_monate(text: String) -> Array[bool]:
	var monate: Array[bool] = []
	monate.resize(12)
	for i: int in range(12):
		monate[i] = false
	var clean: String = text.to_lower().strip_edges()
	if clean.is_empty() or clean.contains("keine") or clean.contains("nein") or clean == "-":
		return monate
	if clean.contains("ganzjährig") or clean.contains("ganzjaehrig"):
		for i: int in range(12):
			monate[i] = true
		return monate

	# Erkenne Bereiche wie "februar – märz" oder "mai-okt" oder einzelne Monate
	var norm: String = clean.replace("–", "-").replace("—", "-").replace(" bis ", "-")
	norm = norm.replace("(", " ").replace(")", " ").replace(",", " ").replace(";", " ").replace(".", " ")
	var teile: PackedStringArray = norm.split(" ", false)

	var gefundene_indizes: Array[int] = []
	var ist_bereich_nach: Array[bool] = []
	for teil: String in teile:
		if teil == "-":
			if not ist_bereich_nach.is_empty():
				ist_bereich_nach[ist_bereich_nach.size() - 1] = true
			continue
		if teil.contains("-"):
			var sub: PackedStringArray = teil.split("-", false)
			if sub.size() == 2:
				var m1: int = _wort_zu_monat(sub[0])
				var m2: int = _wort_zu_monat(sub[1])
				if m1 >= 0 and m2 >= 0:
					_markiere_bereich(monate, m1, m2)
					continue
		var m: int = _wort_zu_monat(teil)
		if m >= 0:
			gefundene_indizes.append(m)
			ist_bereich_nach.append(false)

	var idx: int = 0
	while idx < gefundene_indizes.size():
		if idx < gefundene_indizes.size() - 1 and ist_bereich_nach[idx]:
			_markiere_bereich(monate, gefundene_indizes[idx], gefundene_indizes[idx + 1])
			idx += 2
		else:
			monate[gefundene_indizes[idx]] = true
			idx += 1
	return monate


static func _wort_zu_monat(wort: String) -> int:
	var w: String = wort.strip_edges()
	if MONAT_NAMEN.has(w):
		return int(MONAT_NAMEN[w])
	for schluessel: Variant in MONAT_NAMEN.keys():
		var k: String = String(schluessel)
		if k.length() >= 4 and w.begins_with(k):
			return int(MONAT_NAMEN[k])
	return -1


static func _markiere_bereich(monate: Array[bool], start: int, ende: int) -> void:
	if start <= ende:
		for i: int in range(start, ende + 1):
			monate[i] = true
	else:
		for i: int in range(start, 12):
			monate[i] = true
		for i: int in range(0, ende + 1):
			monate[i] = true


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
		return

	var kopf_h: float = 16.0
	var reihe_h: float = (h - kopf_h - 10.0) / 3.0
	for i: int in range(12):
		var x: float = float(i) * (zell_w + gap)
		var m_txt: String = MONAT_KURZ[i]
		var tw: float = font.get_string_size(m_txt, HORIZONTAL_ALIGNMENT_CENTER, -1, 10).x
		draw_string(font, Vector2(x + (zell_w - tw) * 0.5, 11.0), m_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, text_col)

		var y_v: float = kopf_h
		var y_a: float = kopf_h + reihe_h + 3.0
		var y_e: float = kopf_h + (reihe_h + 3.0) * 2.0

		_draw_pill(Rect2(x, y_v, zell_w, reihe_h), GartenTheme.AKZENT_VORZUCHT if _vorzucht[i] else leer_col)
		_draw_pill(Rect2(x, y_a, zell_w, reihe_h), GartenTheme.AKZENT_AUSSAAT if _aussaat[i] else leer_col)
		_draw_pill(Rect2(x, y_e, zell_w, reihe_h), GartenTheme.AKZENT_ERNTE if _ernte[i] else leer_col)


func _draw_pill(rect: Rect2, col: Color) -> void:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(3)
	draw_style_box(sb, rect)
