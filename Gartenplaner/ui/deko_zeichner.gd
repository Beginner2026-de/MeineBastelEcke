class_name DekoZeichner
extends RefCounted
## Zeichnet Deko-Objekte von oben (Stuhl, Grill, Sandkasten, Teich, ...).
##
## Wie ObjektZeichner: Der Aufrufer setzt die Transformation auf die Objektmitte,
## r ist ein Rechteck um (0, 0) in cm. farbe ist die Objektfarbe (Alpha schon eingerechnet),
## alpha gilt für alle festen Zusatzfarben (Sand, Wasser, Glas, ...).

const SAND: Color = Color("#e6cf96")
const WASSER: Color = Color("#3d8fc6")
const GLAS: Color = Color("#bfe3ee")
const GRUEN: Color = Color("#4f9a48")
const STEIN: Color = Color("#9aa0a4")
const DUNKEL: Color = Color("#2b2b2b")
const HOLZ: Color = Color("#8a5a35")


static func zeichne(ci: CanvasItem, stil: String, r: Rect2, farbe: Color, alpha: float) -> void:
	var methode: String = "_" + stil
	var z: DekoZeichner = DekoZeichner.new()
	if z.has_method(methode):
		z.call(methode, ci, r, farbe, alpha)
	else:
		_kasten(ci, r, farbe, 0.12)


# =====================================================================
#  Bausteine
# =====================================================================

static func _a(c: Color, alpha: float) -> Color:
	return Color(c.r, c.g, c.b, c.a * alpha)


## Linienbreite passend zur Objektgröße.
static func _lw(r: Rect2, anteil: float = 0.035) -> float:
	return maxf(0.8, minf(r.size.x, r.size.y) * anteil)


static func _schatten(ci: CanvasItem, r: Rect2, alpha: float, radius: float = 0.12) -> void:
	var versatz: Vector2 = Vector2.ONE * maxf(2.0, minf(r.size.x, r.size.y) * 0.06)
	_box(ci, Rect2(r.position + versatz, r.size), Color(0.0, 0.0, 0.0, 0.25 * alpha), Color.TRANSPARENT, radius, 0.0)


## Rechteck mit runden Ecken; radius als Anteil der kürzeren Seite.
static func _box(ci: CanvasItem, r: Rect2, fuell: Color, rand: Color, radius: float, rand_breite: float) -> void:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = fuell
	sb.border_color = rand
	sb.set_border_width_all(int(roundf(rand_breite)))
	sb.set_corner_radius_all(int(minf(r.size.x, r.size.y) * radius))
	sb.anti_aliasing = true
	ci.draw_style_box(sb, r)


static func _kasten(ci: CanvasItem, r: Rect2, farbe: Color, radius: float) -> void:
	_schatten(ci, r, farbe.a, radius)
	_box(ci, r, farbe, farbe.darkened(0.35), radius, _lw(r, 0.04))


static func _ellipse(ci: CanvasItem, mitte: Vector2, halb: Vector2, farbe: Color, punkte: int = 28) -> void:
	var poly: PackedVector2Array = PackedVector2Array()
	for i: int in range(punkte):
		var w: float = TAU * float(i) / float(punkte)
		poly.append(mitte + Vector2(cos(w) * halb.x, sin(w) * halb.y))
	ci.draw_colored_polygon(poly, farbe)


static func _ellipse_rand(ci: CanvasItem, mitte: Vector2, halb: Vector2, farbe: Color, breite: float, punkte: int = 32) -> void:
	var poly: PackedVector2Array = PackedVector2Array()
	for i: int in range(punkte + 1):
		var w: float = TAU * float(i) / float(punkte)
		poly.append(mitte + Vector2(cos(w) * halb.x, sin(w) * halb.y))
	ci.draw_polyline(poly, farbe, breite, true)


## Unregelmäßige, runde Form (Teich, Laubhaufen, Stein) aus Zufall mit fester Saat.
static func _klecks(mitte: Vector2, halb: Vector2, saat: float, zacken: float = 0.12) -> PackedVector2Array:
	var poly: PackedVector2Array = PackedVector2Array()
	for i: int in range(24):
		var w: float = TAU * float(i) / 24.0
		var m: float = 1.0 - zacken + zacken * (sin(w * 3.0 + saat) * 0.6 + cos(w * 5.0 + saat * 1.7) * 0.4)
		poly.append(mitte + Vector2(cos(w) * halb.x * m, sin(w) * halb.y * m))
	return poly


static func _streifen(ci: CanvasItem, r: Rect2, anzahl: int, farbe: Color, breite: float, waagrecht: bool) -> void:
	for i: int in range(1, anzahl):
		var t: float = float(i) / float(anzahl)
		if waagrecht:
			var y: float = r.position.y + r.size.y * t
			ci.draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), farbe, breite)
		else:
			var x: float = r.position.x + r.size.x * t
			ci.draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), farbe, breite)


static func _teil(r: Rect2, x: float, y: float, w: float, h: float) -> Rect2:
	return Rect2(r.position + r.size * Vector2(x, y), r.size * Vector2(w, h))


static func _min_halb(r: Rect2) -> float:
	return minf(r.size.x, r.size.y) * 0.5


# =====================================================================
#  Sitzen & Liegen
# =====================================================================

func _stuhl(ci: CanvasItem, r: Rect2, f: Color, a: float) -> void:
	_schatten(ci, r, a)
	var sitz: Rect2 = _teil(r, 0.0, 0.22, 1.0, 0.78)
	_box(ci, sitz, f, f.darkened(0.35), 0.15, _lw(r))
	_streifen(ci, sitz.grow(-_lw(r)), 4, f.darkened(0.25), _lw(r, 0.025), false)
	_box(ci, _teil(r, 0.0, 0.0, 1.0, 0.18), f.darkened(0.15), f.darkened(0.4), 0.3, _lw(r))


func _liegestuhl(ci: CanvasItem, r: Rect2, f: Color, a: float) -> void:
	_schatten(ci, r, a)
	var lang: bool = r.size.y >= r.size.x
	var kopf: Rect2 = _teil(r, 0.0, 0.0, 1.0, 0.32) if lang else _teil(r, 0.0, 0.0, 0.32, 1.0)
	var rest: Rect2 = _teil(r, 0.0, 0.34, 1.0, 0.66) if lang else _teil(r, 0.34, 0.0, 0.66, 1.0)
	_box(ci, rest, f, f.darkened(0.35), 0.12, _lw(r))
	_box(ci, kopf, f.darkened(0.12), f.darkened(0.4), 0.18, _lw(r))
	_streifen(ci, rest, 6, f.darkened(0.2), _lw(r, 0.02), lang)
	_box(ci, kopf.grow(-_lw(r) * 2.0), f.lightened(0.2), Color.TRANSPARENT, 0.3, 0.0)


func _bank(ci: CanvasItem, r: Rect2, f: Color, a: float) -> void:
	_schatten(ci, r, a)
	var sitz: Rect2 = _teil(r, 0.0, 0.3, 1.0, 0.7)
	_box(ci, sitz, f, f.darkened(0.35), 0.08, _lw(r))
	_streifen(ci, sitz, 4, f.darkened(0.3), _lw(r, 0.03), true)
	_box(ci, _teil(r, 0.0, 0.0, 1.0, 0.22), f.darkened(0.15), f.darkened(0.4), 0.2, _lw(r))


func _sessel(ci: CanvasItem, r: Rect2, f: Color, a: float) -> void:
	_schatten(ci, r, a, 0.2)
	_box(ci, r, f.darkened(0.15), f.darkened(0.4), 0.2, _lw(r))
	_box(ci, _teil(r, 0.15, 0.25, 0.7, 0.7), f.lightened(0.18), f.darkened(0.2), 0.18, _lw(r, 0.02))


func _sofa(ci: CanvasItem, r: Rect2, f: Color, a: float) -> void:
	_schatten(ci, r, a, 0.15)
	_box(ci, r, f.darkened(0.15), f.darkened(0.4), 0.15, _lw(r))
	var sitz: Rect2 = Rect2(r.position + Vector2(r.size.y * 0.18, r.size.y * 0.28), Vector2(r.size.x - r.size.y * 0.36, r.size.y * 0.66))
	var teile: int = maxi(2, int(roundf(sitz.size.x / maxf(sitz.size.y, 1.0))))
	for i: int in range(teile):
		var w: float = sitz.size.x / float(teile)
		_box(ci, Rect2(sitz.position + Vector2(w * float(i) + 1.0, 0.0), Vector2(w - 2.0, sitz.size.y)), f.lightened(0.18), f.darkened(0.2), 0.2, _lw(r, 0.02))


func _haengematte(ci: CanvasItem, r: Rect2, f: Color, a: float) -> void:
	var holz: Color = _a(HOLZ, a)
	var lw: float = _lw(r, 0.06)
	_box(ci, _teil(r, 0.0, 0.0, 0.06, 1.0), holz, holz.darkened(0.3), 0.3, 1.0)
	_box(ci, _teil(r, 0.94, 0.0, 0.06, 1.0), holz, holz.darkened(0.3), 0.3, 1.0)
	var mitte: Vector2 = r.get_center()
	ci.draw_line(Vector2(r.position.x + r.size.x * 0.06, mitte.y), Vector2(r.position.x + r.size.x * 0.2, mitte.y), holz.darkened(0.2), lw * 0.4)
	ci.draw_line(Vector2(r.end.x - r.size.x * 0.06, mitte.y), Vector2(r.end.x - r.size.x * 0.2, mitte.y), holz.darkened(0.2), lw * 0.4)
	_ellipse(ci, mitte + Vector2(2.0, 3.0), Vector2(r.size.x * 0.32, r.size.y * 0.34), Color(0.0, 0.0, 0.0, 0.2 * a))
	_ellipse(ci, mitte, Vector2(r.size.x * 0.32, r.size.y * 0.34), f)
	for i: int in range(-2, 3):
		var x: float = mitte.x + r.size.x * 0.06 * float(i)
		ci.draw_line(Vector2(x, mitte.y - r.size.y * 0.3), Vector2(x, mitte.y + r.size.y * 0.3), f.darkened(0.2), _lw(r, 0.015))


# =====================================================================
#  Essen & Grillen
# =====================================================================

func _tisch_eckig(ci: CanvasItem, r: Rect2, f: Color, a: float) -> void:
	_kasten(ci, r, f, 0.06)
	_streifen(ci, r.grow(-_lw(r)), maxi(3, int(r.size.y / 14.0)), f.darkened(0.25), _lw(r, 0.015), true)


func _tisch_rund(ci: CanvasItem, r: Rect2, f: Color, a: float) -> void:
	var halb: Vector2 = r.size * 0.5
	_ellipse(ci, r.get_center() + Vector2.ONE * halb.x * 0.08, halb, Color(0.0, 0.0, 0.0, 0.25 * a))
	_ellipse(ci, r.get_center(), halb, f)
	_ellipse_rand(ci, r.get_center(), halb * 0.98, f.darkened(0.35), _lw(r))
	for i: int in range(-2, 3):
		var y: float = r.get_center().y + halb.y * 0.32 * float(i)
		var dx: float = halb.x * sqrt(maxf(0.0, 1.0 - pow((y - r.get_center().y) / halb.y, 2.0))) * 0.92
		ci.draw_line(Vector2(r.get_center().x - dx, y), Vector2(r.get_center().x + dx, y), f.darkened(0.22), _lw(r, 0.015))
	ci.draw_circle(r.get_center(), _min_halb(r) * 0.06, f.darkened(0.45))


func _bierzeltgarnitur(ci: CanvasItem, r: Rect2, f: Color, a: float) -> void:
	_tisch_eckig(ci, _teil(r, 0.0, 0.3, 1.0, 0.4), f, a)
	for y: float in [0.0, 0.82]:
		var bank: Rect2 = _teil(r, 0.0, y, 1.0, 0.18)
		_kasten(ci, bank, f.darkened(0.08), 0.1)
		_streifen(ci, bank, 2, f.darkened(0.3), _lw(r, 0.01), true)


func _grill_kugel(ci: CanvasItem, r: Rect2, f: Color, a: float) -> void:
	var m: Vector2 = r.get_center()
	var halb: Vector2 = r.size * 0.5
	_ellipse(ci, m + halb * 0.08, halb, Color(0.0, 0.0, 0.0, 0.3 * a))
	_ellipse(ci, m, halb, f)
	_ellipse(ci, m, halb * 0.8, f.lightened(0.12))
	for i: int in range(-3, 4):
		var y: float = m.y + halb.y * 0.2 * float(i)
		var dx: float = halb.x * 0.8 * sqrt(maxf(0.0, 1.0 - pow(0.25 * float(i), 2.0)))
		ci.draw_line(Vector2(m.x - dx, y), Vector2(m.x + dx, y), _a(Color("#b0b0b0"), a), _lw(r, 0.02))
	_box(ci, Rect2(m + Vector2(-halb.x * 0.25, -halb.y * 1.05), Vector2(halb.x * 0.5, halb.y * 0.14)), _a(Color("#c0c0c0"), a), Color.TRANSPARENT, 0.4, 0.0)


func _grill_gas(ci: CanvasItem, r: Rect2, f: Color, a: float) -> void:
	_schatten(ci, r, a, 0.05)
	var links: Rect2 = _teil(r, 0.0, 0.1, 0.22, 0.8)
	var rechts: Rect2 = _teil(r, 0.78, 0.1, 0.22, 0.8)
	var haupt: Rect2 = _teil(r, 0.2, 0.0, 0.6, 1.0)
	_box(ci, links, f.lightened(0.25), f.darkened(0.3), 0.05, _lw(r))
	_box(ci, rechts, f.lightened(0.25), f.darkened(0.3), 0.05, _lw(r))
	_box(ci, haupt, f, f.darkened(0.4), 0.08, _lw(r))
	var rost: Rect2 = haupt.grow(-_lw(r) * 3.0)
	rost.size.y *= 0.75
	_box(ci, rost, f.darkened(0.3), Color.TRANSPARENT, 0.04, 0.0)
	_streifen(ci, rost, 8, _a(Color("#a0a0a0"), a), _lw(r, 0.015), false)
	for i: int in range(4):
		ci.draw_circle(Vector2(haupt.position.x + haupt.size.x * (0.2 + 0.2 * float(i)), haupt.end.y - haupt.size.y * 0.1), _lw(r, 0.05), _a(Color("#d0d0d0"), a))


func _feuerschale(ci: CanvasItem, r: Rect2, f: Color, a: float) -> void:
	var m: Vector2 = r.get_center()
	var halb: Vector2 = r.size * 0.5
	_ellipse(ci, m + halb * 0.08, halb, Color(0.0, 0.0, 0.0, 0.3 * a))
	_ellipse(ci, m, halb, f)
	_ellipse(ci, m, halb * 0.78, _a(Color("#3a2418"), a))
	_ellipse(ci, m, halb * 0.5, _a(Color("#e0601e"), a))
	_ellipse(ci, m, halb * 0.28, _a(Color("#f8c040"), a))
	for w: float in [0.3, 1.4, 2.5]:
		var d: Vector2 = Vector2(cos(w), sin(w)) * halb * 0.6
		ci.draw_line(m - d, m + d, _a(Color("#5a3a20"), a), _lw(r, 0.07))


func _pizzaofen(ci: CanvasItem, r: Rect2, f: Color, a: float) -> void:
	_schatten(ci, r, a, 0.1)
	_box(ci, _teil(r, 0.0, 0.0, 1.0, 1.0), f.darkened(0.2), f.darkened(0.4), 0.1, _lw(r))
	var m: Vector2 = r.get_center() - Vector2(0.0, r.size.y * 0.06)
	_ellipse(ci, m, r.size * Vector2(0.42, 0.38), f)
	_ellipse(ci, m - r.size * Vector2(0.1, 0.1), r.size * Vector2(0.18, 0.14), f.lightened(0.15))
	_box(ci, _teil(r, 0.35, 0.82, 0.3, 0.16), _a(DUNKEL, a), Color.TRANSPARENT, 0.4, 0.0)
	ci.draw_circle(m, _min_halb(r) * 0.1, f.darkened(0.45))


# =====================================================================
#  Spielen
# =====================================================================

func _sandkasten(ci: CanvasItem, r: Rect2, f: Color, a: float) -> void:
	_kasten(ci, r, f, 0.05)
	var rand: float = minf(r.size.x, r.size.y) * 0.1
	var innen: Rect2 = r.grow(-rand)
	_box(ci, innen, _a(SAND, a), _a(SAND.darkened(0.2), a), 0.04, 1.0)
	for i: int in range(30):
		var p: Vector2 = innen.position + innen.size * Vector2(fposmod(float(i) * 0.618, 1.0), fposmod(float(i) * 0.381 + 0.1, 1.0))
		ci.draw_circle(p, _lw(r, 0.012), _a(SAND.darkened(0.25), a))
	for ecke: Vector2 in [innen.position, Vector2(innen.end.x, innen.position.y), innen.end, Vector2(innen.position.x, innen.end.y)]:
		var richtung: Vector2 = (innen.get_center() - ecke).normalized()
		var s: float = minf(innen.size.x, innen.size.y) * 0.22
		ci.draw_colored_polygon(PackedVector2Array([ecke, ecke + Vector2(richtung.x * s * 1.41, 0.0), ecke + Vector2(0.0, richtung.y * s * 1.41)]), f.lightened(0.1))


func _sandflaeche(ci: CanvasItem, r: Rect2, f: Color, a: float) -> void:
	var m: Vector2 = r.get_center()
	ci.draw_colored_polygon(_klecks(m + Vector2.ONE * 3.0, r.size * 0.5, 1.3), Color(0.0, 0.0, 0.0, 0.15 * a))
	ci.draw_colored_polygon(_klecks(m, r.size * 0.5, 1.3), f)
	for i: int in range(40):
		var p: Vector2 = m + Vector2(cos(float(i) * 2.4), sin(float(i) * 2.4)) * r.size * 0.4 * sqrt(float(i) / 40.0)
		ci.draw_circle(p, _lw(r, 0.012), f.darkened(0.25))
	for p: Vector2 in [m + r.size * Vector2(0.25, -0.2), m + r.size * Vector2(-0.3, 0.15)]:
		ci.draw_colored_polygon(_klecks(p, r.size * 0.07, 2.0, 0.2), _a(STEIN, a))


func _rutsche(ci: CanvasItem, r: Rect2, f: Color, a: float) -> void:
	_schatten(ci, r, a, 0.05)
	var holz: Color = _a(HOLZ, a)
	var leiter: Rect2 = _teil(r, 0.1, 0.0, 0.8, 0.28)
	var lw: float = _lw(r, 0.08)
	ci.draw_line(leiter.position, Vector2(leiter.position.x, leiter.end.y), holz, lw)
	ci.draw_line(Vector2(leiter.end.x, leiter.position.y), leiter.end, holz, lw)
	for i: int in range(1, 5):
		var y: float = leiter.position.y + leiter.size.y * float(i) / 5.0
		ci.draw_line(Vector2(leiter.position.x, y), Vector2(leiter.end.x, y), holz.lightened(0.1), lw * 0.6)
	_box(ci, _teil(r, 0.0, 0.26, 1.0, 0.14), holz, holz.darkened(0.3), 0.1, 1.0)
	var bahn: Rect2 = _teil(r, 0.1, 0.38, 0.8, 0.62)
	_box(ci, bahn, f, f.darkened(0.35), 0.25, _lw(r))
	_box(ci, bahn.grow(-lw), f.lightened(0.25), Color.TRANSPARENT, 0.3, 0.0)


func _schaukel(ci: CanvasItem, r: Rect2, f: Color, a: float) -> void:
	var holz: Color = f
	var lw: float = _lw(r, 0.07)
	var m: Vector2 = r.get_center()
	for x: float in [r.position.x + lw, r.end.x - lw]:
		ci.draw_line(Vector2(x, r.position.y), Vector2(x, m.y), holz, lw)
		ci.draw_line(Vector2(x, r.end.y), Vector2(x, m.y), holz, lw)
	ci.draw_line(Vector2(r.position.x, m.y), Vector2(r.end.x, m.y), holz.darkened(0.2), lw * 1.3)
	for t: float in [0.3, 0.7]:
		var x: float = r.position.x + r.size.x * t
		var sitz: Rect2 = Rect2(Vector2(x - r.size.x * 0.08, m.y - r.size.y * 0.08), Vector2(r.size.x * 0.16, r.size.y * 0.16))
		_box(ci, sitz, _a(Color("#e0503a"), a), _a(Color("#a03020"), a), 0.2, 1.0)


func _trampolin(ci: CanvasItem, r: Rect2, f: Color, a: float) -> void:
	var m: Vector2 = r.get_center()
	var halb: Vector2 = r.size * 0.5
	_ellipse(ci, m + halb * 0.05, halb, Color(0.0, 0.0, 0.0, 0.2 * a), 40)
	_ellipse(ci, m, halb, f, 40)
	_ellipse(ci, m, halb * 0.86, _a(Color("#c8c8c8"), a), 40)
	for i: int in range(36):
		var w: float = TAU * float(i) / 36.0
		var d: Vector2 = Vector2(cos(w), sin(w))
		ci.draw_line(m + d * halb * 0.74, m + d * halb * 0.86, _a(Color("#808080"), a), _lw(r, 0.008))
	_ellipse(ci, m, halb * 0.74, _a(DUNKEL, a), 40)


func _spielhaus(ci: CanvasItem, r: Rect2, f: Color, a: float) -> void:
	_schatten(ci, r, a, 0.02)
	var oben: Rect2 = _teil(r, 0.0, 0.0, 1.0, 0.5)
	var unten: Rect2 = _teil(r, 0.0, 0.5, 1.0, 0.5)
	_box(ci, oben, _a(Color("#d0503a"), a), Color.TRANSPARENT, 0.0, 0.0)
	_box(ci, unten, _a(Color("#a83a2a"), a), Color.TRANSPARENT, 0.0, 0.0)
	_streifen(ci, r, 8, _a(Color("#802a1a"), a * 0.5), _lw(r, 0.01), true)
	ci.draw_line(Vector2(r.position.x, r.get_center().y), Vector2(r.end.x, r.get_center().y), f.lightened(0.3), _lw(r, 0.04))
	ci.draw_rect(r, f.darkened(0.3), false, _lw(r, 0.03))


func _klettergeruest(ci: CanvasItem, r: Rect2, f: Color, a: float) -> void:
	_schatten(ci, r, a, 0.02)
	var turm: Rect2 = _teil(r, 0.0, 0.0, 0.55, 0.6)
	_box(ci, turm, f, f.darkened(0.4), 0.04, _lw(r))
	ci.draw_line(turm.position, turm.end, f.darkened(0.3), _lw(r, 0.02))
	ci.draw_line(Vector2(turm.end.x, turm.position.y), Vector2(turm.position.x, turm.end.y), f.darkened(0.3), _lw(r, 0.02))
	var netz: Rect2 = _teil(r, 0.6, 0.05, 0.38, 0.9)
	for i: int in range(6):
		var t: float = float(i) / 5.0
		ci.draw_line(Vector2(netz.position.x + netz.size.x * t, netz.position.y), Vector2(netz.position.x + netz.size.x * t, netz.end.y), _a(Color("#d8c8a0"), a), _lw(r, 0.012))
		ci.draw_line(Vector2(netz.position.x, netz.position.y + netz.size.y * t), Vector2(netz.end.x, netz.position.y + netz.size.y * t), _a(Color("#d8c8a0"), a), _lw(r, 0.012))
	var leiter: Rect2 = _teil(r, 0.1, 0.62, 0.35, 0.38)
	ci.draw_rect(leiter, f, false, _lw(r, 0.03))
	_streifen(ci, leiter, 4, f, _lw(r, 0.02), true)


func _wippe(ci: CanvasItem, r: Rect2, f: Color, a: float) -> void:
	_kasten(ci, _teil(r, 0.0, 0.25, 1.0, 0.5), f, 0.4)
	ci.draw_circle(r.get_center(), _min_halb(r) * 0.9, _a(HOLZ, a))
	for x: float in [0.12, 0.88]:
		ci.draw_line(r.position + r.size * Vector2(x, 0.0), r.position + r.size * Vector2(x, 1.0), _a(DUNKEL, a), _lw(r, 0.1))


func _fussballtor(ci: CanvasItem, r: Rect2, f: Color, a: float) -> void:
	var netz: Color = _a(Color("#e8e8e8"), a * 0.6)
	for i: int in range(1, 10):
		var x: float = r.position.x + r.size.x * float(i) / 10.0
		ci.draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), netz, _lw(r, 0.01))
	for i: int in range(1, 5):
		var y: float = r.position.y + r.size.y * float(i) / 5.0
		ci.draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), netz, _lw(r, 0.01))
	var lw: float = _lw(r, 0.07)
	ci.draw_polyline(PackedVector2Array([r.end - Vector2(0.0, 0.0), Vector2(r.end.x, r.position.y), r.position, Vector2(r.position.x, r.end.y)]), netz, _lw(r, 0.02))
	ci.draw_line(Vector2(r.position.x, r.end.y), r.end, f, lw)


# =====================================================================
#  Wasser
# =====================================================================

func _teich(ci: CanvasItem, r: Rect2, f: Color, a: float) -> void:
	var m: Vector2 = r.get_center()
	var halb: Vector2 = r.size * 0.5
	ci.draw_colored_polygon(_klecks(m, halb, 0.7, 0.14), _a(Color("#8a8a7a"), a))
	ci.draw_colored_polygon(_klecks(m, halb * 0.9, 0.7, 0.14), f)
	ci.draw_colored_polygon(_klecks(m + halb * Vector2(0.08, 0.06), halb * 0.55, 1.9, 0.1), f.darkened(0.2))
	ci.draw_colored_polygon(_klecks(m - halb * Vector2(0.2, 0.25), halb * Vector2(0.25, 0.12), 3.0, 0.1), Color(1.0, 1.0, 1.0, 0.18 * a))
	for p: Vector2 in [Vector2(0.35, 0.2), Vector2(-0.3, 0.35), Vector2(0.1, -0.4)]:
		ci.draw_circle(m + halb * p, _min_halb(r) * 0.1, _a(GRUEN, a))
		ci.draw_circle(m + halb * p + Vector2(_min_halb(r) * 0.04, 0.0), _min_halb(r) * 0.03, _a(Color("#f0a0c0"), a))
	for w: float in [0.4, 2.2, 3.6, 5.0]:
		ci.draw_colored_polygon(_klecks(m + Vector2(cos(w), sin(w)) * halb * 0.92, Vector2.ONE * _min_halb(r) * 0.12, w, 0.2), _a(STEIN, a))


func _pool(ci: CanvasItem, r: Rect2, f: Color, a: float) -> void:
	_schatten(ci, r, a, 0.1)
	_box(ci, r, _a(Color("#e8e4dc"), a), _a(Color("#b0aca0"), a), 0.1, _lw(r, 0.02))
	var wasser: Rect2 = r.grow(-minf(r.size.x, r.size.y) * 0.08)
	_box(ci, wasser, f, f.darkened(0.25), 0.08, _lw(r, 0.015))
	for i: int in range(3):
		var y: float = wasser.position.y + wasser.size.y * (0.25 + 0.25 * float(i))
		ci.draw_line(Vector2(wasser.position.x + wasser.size.x * 0.15, y), Vector2(wasser.position.x + wasser.size.x * 0.4, y - 3.0), Color(1.0, 1.0, 1.0, 0.3 * a), _lw(r, 0.015))
	var leiter: float = wasser.end.x - wasser.size.x * 0.1
	ci.draw_line(Vector2(leiter, wasser.position.y), Vector2(leiter, wasser.position.y + wasser.size.y * 0.2), _a(Color("#d0d0d0"), a), _lw(r, 0.02))


func _vogeltraenke(ci: CanvasItem, r: Rect2, f: Color, a: float) -> void:
	var m: Vector2 = r.get_center()
	var halb: Vector2 = r.size * 0.5
	_ellipse(ci, m + halb * 0.1, halb, Color(0.0, 0.0, 0.0, 0.25 * a))
	_ellipse(ci, m, halb, f)
	_ellipse(ci, m, halb * 0.74, _a(WASSER, a))
	_ellipse(ci, m + halb * Vector2(0.2, -0.1), halb * 0.18, f.lightened(0.1))


func _regentonne(ci: CanvasItem, r: Rect2, f: Color, a: float) -> void:
	var m: Vector2 = r.get_center()
	var halb: Vector2 = r.size * 0.5
	_ellipse(ci, m + halb * 0.1, halb, Color(0.0, 0.0, 0.0, 0.3 * a))
	_ellipse(ci, m, halb, f.darkened(0.2))
	_ellipse(ci, m, halb * 0.86, f)
	_ellipse(ci, m - halb * 0.15, halb * 0.3, f.lightened(0.15))
	ci.draw_circle(m, _min_halb(r) * 0.08, f.darkened(0.4))


func _brunnen(ci: CanvasItem, r: Rect2, f: Color, a: float) -> void:
	var m: Vector2 = r.get_center()
	var halb: Vector2 = r.size * 0.5
	_ellipse(ci, m + halb * 0.06, halb, Color(0.0, 0.0, 0.0, 0.25 * a), 36)
	_ellipse(ci, m, halb, f, 36)
	_ellipse(ci, m, halb * 0.82, _a(WASSER, a), 36)
	for k: float in [0.35, 0.55]:
		_ellipse_rand(ci, m, halb * k, Color(1.0, 1.0, 1.0, 0.35 * a), _lw(r, 0.015))
	_ellipse(ci, m, halb * 0.18, f.lightened(0.1))
	ci.draw_circle(m, _min_halb(r) * 0.06, Color(1.0, 1.0, 1.0, 0.8 * a))


# =====================================================================
#  Schatten
# =====================================================================

func _sonnenschirm(ci: CanvasItem, r: Rect2, f: Color, a: float) -> void:
	var m: Vector2 = r.get_center()
	var halb: Vector2 = r.size * 0.5
	var ecken: PackedVector2Array = PackedVector2Array()
	for i: int in range(8):
		var w: float = TAU * (float(i) + 0.5) / 8.0
		ecken.append(m + Vector2(cos(w) * halb.x, sin(w) * halb.y))
	var schatten: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in ecken:
		schatten.append(p + halb * 0.06)
	ci.draw_colored_polygon(schatten, Color(0.0, 0.0, 0.0, 0.2 * a))
	for i: int in range(8):
		var c: Color = f if i % 2 == 0 else f.darkened(0.08)
		ci.draw_colored_polygon(PackedVector2Array([m, ecken[i], ecken[(i + 1) % 8]]), c)
		ci.draw_line(m, ecken[i], f.darkened(0.3), _lw(r, 0.006))
	ci.draw_circle(m, _min_halb(r) * 0.04, f.darkened(0.5))


func _pavillon(ci: CanvasItem, r: Rect2, f: Color, a: float) -> void:
	_schatten(ci, r, a, 0.02)
	var m: Vector2 = r.get_center()
	var ecken: Array[Vector2] = [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	for i: int in range(4):
		var c: Color = f if i % 2 == 0 else f.darkened(0.1)
		ci.draw_colored_polygon(PackedVector2Array([m, ecken[i], ecken[(i + 1) % 4]]), c)
		ci.draw_line(m, ecken[i], f.darkened(0.3), _lw(r, 0.01))
	ci.draw_rect(r, f.darkened(0.35), false, _lw(r, 0.015))
	ci.draw_circle(m, _min_halb(r) * 0.05, f.darkened(0.5))


func _pergola(ci: CanvasItem, r: Rect2, f: Color, a: float) -> void:
	var pfosten: float = minf(r.size.x, r.size.y) * 0.05
	for ecke: Vector2 in [r.position, Vector2(r.end.x - pfosten, r.position.y), r.end - Vector2.ONE * pfosten, Vector2(r.position.x, r.end.y - pfosten)]:
		_box(ci, Rect2(ecke, Vector2.ONE * pfosten), f.darkened(0.2), Color.TRANSPARENT, 0.0, 0.0)
	for y: float in [r.position.y + pfosten * 0.5, r.end.y - pfosten * 0.5]:
		ci.draw_line(Vector2(r.position.x - pfosten, y), Vector2(r.end.x + pfosten, y), f, pfosten * 0.8)
	var anzahl: int = maxi(4, int(r.size.x / 40.0))
	for i: int in range(anzahl + 1):
		var x: float = r.position.x + r.size.x * float(i) / float(anzahl)
		ci.draw_line(Vector2(x, r.position.y - pfosten * 0.6), Vector2(x, r.end.y + pfosten * 0.6), f.lightened(0.1), pfosten * 0.5)
	for i: int in range(12):
		var p: Vector2 = r.position + r.size * Vector2(fposmod(float(i) * 0.37, 1.0), fposmod(float(i) * 0.61, 1.0))
		ci.draw_circle(p, _min_halb(r) * 0.08, _a(GRUEN, a * 0.55))


# =====================================================================
#  Tierhilfen
# =====================================================================

func _insektenhotel(ci: CanvasItem, r: Rect2, f: Color, a: float) -> void:
	_kasten(ci, r, f, 0.05)
	var innen: Rect2 = r.grow(-_lw(r, 0.08))
	_box(ci, innen, f.darkened(0.35), Color.TRANSPARENT, 0.02, 0.0)
	var spalten: int = maxi(3, int(innen.size.x / maxf(innen.size.y * 0.5, 1.0)))
	for s: int in range(spalten):
		for z: int in range(2):
			var zelle: Rect2 = Rect2(innen.position + innen.size * Vector2(float(s) / float(spalten), float(z) * 0.5), innen.size * Vector2(1.0 / float(spalten), 0.5)).grow(-_lw(r, 0.02))
			_box(ci, zelle, f.lightened(0.1 + 0.08 * float((s + z) % 3)), Color.TRANSPARENT, 0.1, 0.0)
			for k: int in range(3):
				ci.draw_circle(zelle.position + zelle.size * Vector2(0.25 + 0.25 * float(k), 0.5), minf(zelle.size.x, zelle.size.y) * 0.1, _a(DUNKEL, a))


func _nistkasten(ci: CanvasItem, r: Rect2, f: Color, a: float) -> void:
	_schatten(ci, r, a, 0.05)
	_box(ci, _teil(r, 0.0, 0.0, 1.0, 0.5), f.lightened(0.1), Color.TRANSPARENT, 0.05, 0.0)
	_box(ci, _teil(r, 0.0, 0.5, 1.0, 0.5), f.darkened(0.15), Color.TRANSPARENT, 0.05, 0.0)
	ci.draw_line(Vector2(r.position.x, r.get_center().y), Vector2(r.end.x, r.get_center().y), f.lightened(0.3), _lw(r, 0.05))
	ci.draw_rect(r, f.darkened(0.4), false, _lw(r, 0.04))


func _igelhaus(ci: CanvasItem, r: Rect2, f: Color, a: float) -> void:
	_kasten(ci, r, f, 0.3)
	_streifen(ci, r, 5, f.darkened(0.25), _lw(r, 0.02), true)
	var eingang: Rect2 = _teil(r, 0.38, 0.75, 0.24, 0.25)
	_box(ci, eingang, _a(DUNKEL, a), Color.TRANSPARENT, 0.5, 0.0)
	for i: int in range(6):
		var p: Vector2 = r.position + r.size * Vector2(0.15 + fposmod(float(i) * 0.37, 0.7), 0.1 + fposmod(float(i) * 0.53, 0.5))
		ci.draw_colored_polygon(_klecks(p, Vector2.ONE * _min_halb(r) * 0.12, float(i), 0.3), _a(Color("#c0803a"), a * 0.85))


func _totholz(ci: CanvasItem, r: Rect2, f: Color, a: float) -> void:
	ci.draw_colored_polygon(_klecks(r.get_center() + Vector2.ONE * 3.0, r.size * 0.5, 0.4, 0.08), Color(0.0, 0.0, 0.0, 0.2 * a))
	ci.draw_colored_polygon(_klecks(r.get_center(), r.size * 0.48, 0.4, 0.08), f.darkened(0.25))
	for i: int in range(28):
		var t: float = float(i) / 28.0
		var mitte: Vector2 = r.position + r.size * Vector2(0.08 + 0.84 * fposmod(t * 3.7, 1.0), 0.2 + 0.6 * fposmod(t * 5.3, 1.0))
		var w: float = float(i) * 1.7
		var halb: Vector2 = Vector2(cos(w), sin(w) * 0.5) * minf(r.size.x * 0.12, r.size.y * 0.6)
		ci.draw_line(mitte - halb, mitte + halb, f.lightened(0.05 * float(i % 4)), _lw(r, 0.06))
	for x: float in [0.03, 0.97]:
		ci.draw_circle(r.position + r.size * Vector2(x, 0.5), _min_halb(r) * 0.18, f.darkened(0.45))


func _laubhaufen(ci: CanvasItem, r: Rect2, f: Color, a: float) -> void:
	var m: Vector2 = r.get_center()
	ci.draw_colored_polygon(_klecks(m + Vector2.ONE * 3.0, r.size * 0.5, 2.1, 0.15), Color(0.0, 0.0, 0.0, 0.2 * a))
	ci.draw_colored_polygon(_klecks(m, r.size * 0.5, 2.1, 0.15), f.darkened(0.2))
	var farben: Array[Color] = [f, f.lightened(0.2), _a(Color("#c8a030"), a), _a(Color("#a04a20"), a), _a(Color("#6a8a30"), a)]
	for i: int in range(45):
		var p: Vector2 = m + Vector2(cos(float(i) * 2.4), sin(float(i) * 2.4)) * r.size * 0.42 * sqrt(float(i) / 45.0)
		var blatt: Vector2 = Vector2(cos(float(i)), sin(float(i))) * _min_halb(r) * 0.1
		_ellipse(ci, p, Vector2(absf(blatt.x) + _min_halb(r) * 0.04, absf(blatt.y) + _min_halb(r) * 0.04), farben[i % farben.size()], 8)


func _steinhaufen(ci: CanvasItem, r: Rect2, f: Color, a: float) -> void:
	var m: Vector2 = r.get_center()
	ci.draw_colored_polygon(_klecks(m + Vector2.ONE * 3.0, r.size * 0.5, 0.2, 0.12), Color(0.0, 0.0, 0.0, 0.25 * a))
	for i: int in range(14):
		var p: Vector2 = m + Vector2(cos(float(i) * 2.4), sin(float(i) * 2.4)) * r.size * 0.36 * sqrt(float(i) / 14.0)
		var gr: Vector2 = Vector2(r.size.x * 0.16, r.size.y * 0.18) * (0.8 + 0.3 * sin(float(i)))
		var c: Color = f.lightened(0.15) if i % 3 == 0 else (f.darkened(0.12) if i % 3 == 1 else f)
		ci.draw_colored_polygon(_klecks(p, gr, float(i), 0.18), c)
		ci.draw_colored_polygon(_klecks(p - gr * 0.25, gr * 0.35, float(i), 0.1), c.lightened(0.15))


# =====================================================================
#  Nutzen & Arbeit
# =====================================================================

func _kompost(ci: CanvasItem, r: Rect2, f: Color, a: float) -> void:
	_kasten(ci, r, f, 0.04)
	var innen: Rect2 = r.grow(-_lw(r, 0.07))
	_box(ci, innen, _a(Color("#4a3424"), a), Color.TRANSPARENT, 0.02, 0.0)
	for i: int in range(20):
		var p: Vector2 = innen.position + innen.size * Vector2(fposmod(float(i) * 0.618, 1.0), fposmod(float(i) * 0.29 + 0.05, 1.0))
		ci.draw_circle(p, _lw(r, 0.03), _a(Color("#6a8a30") if i % 3 == 0 else Color("#7a5434"), a))
	_streifen(ci, r, 6, f.lightened(0.2), _lw(r, 0.015), true)


func _gewaechshaus(ci: CanvasItem, r: Rect2, f: Color, a: float) -> void:
	_schatten(ci, r, a, 0.02)
	_box(ci, r, Color(f.r, f.g, f.b, 0.55 * a), _a(Color("#7a8a90"), a), 0.02, _lw(r, 0.015))
	var laengs: bool = r.size.y >= r.size.x
	var m: Vector2 = r.get_center()
	if laengs:
		ci.draw_line(Vector2(m.x, r.position.y), Vector2(m.x, r.end.y), _a(Color("#e8f4f8"), a), _lw(r, 0.025))
	else:
		ci.draw_line(Vector2(r.position.x, m.y), Vector2(r.end.x, m.y), _a(Color("#e8f4f8"), a), _lw(r, 0.025))
	_streifen(ci, r, maxi(3, int((r.size.y if laengs else r.size.x) / 60.0)), _a(Color("#7a8a90"), a), _lw(r, 0.01), laengs)
	_box(ci, _teil(r, 0.05, 0.05, 0.4, 0.2) if laengs else _teil(r, 0.05, 0.05, 0.2, 0.4), Color(1.0, 1.0, 1.0, 0.25 * a), Color.TRANSPARENT, 0.0, 0.0)


func _fruehbeet(ci: CanvasItem, r: Rect2, f: Color, a: float) -> void:
	_kasten(ci, r, _a(HOLZ, a), 0.04)
	var innen: Rect2 = r.grow(-_lw(r, 0.08))
	_box(ci, innen, Color(f.r, f.g, f.b, 0.6 * a), Color.TRANSPARENT, 0.0, 0.0)
	_streifen(ci, innen, 3, _a(HOLZ, a), _lw(r, 0.04), false)
	_box(ci, _teil(innen, 0.05, 0.1, 0.2, 0.3), Color(1.0, 1.0, 1.0, 0.3 * a), Color.TRANSPARENT, 0.0, 0.0)


func _waescheleine(ci: CanvasItem, r: Rect2, f: Color, a: float) -> void:
	var m: Vector2 = r.get_center()
	var halb: Vector2 = r.size * 0.5
	for k: float in [0.4, 0.6, 0.8, 1.0]:
		var poly: PackedVector2Array = PackedVector2Array()
		for i: int in range(5):
			var w: float = TAU * float(i) / 4.0 + PI * 0.25
			poly.append(m + Vector2(cos(w) * halb.x, sin(w) * halb.y) * k)
		ci.draw_polyline(poly, f, _lw(r, 0.006))
	for i: int in range(4):
		var w: float = TAU * float(i) / 4.0 + PI * 0.25
		ci.draw_line(m, m + Vector2(cos(w) * halb.x, sin(w) * halb.y), f.darkened(0.3), _lw(r, 0.015))
	ci.draw_circle(m, _min_halb(r) * 0.04, f.darkened(0.5))


func _muelltonnen(ci: CanvasItem, r: Rect2, f: Color, a: float) -> void:
	_kasten(ci, r, f, 0.04)
	var anzahl: int = maxi(1, int(roundf(r.size.x / maxf(r.size.y, 1.0))))
	for i: int in range(anzahl):
		var platz: Rect2 = Rect2(r.position + Vector2(r.size.x * float(i) / float(anzahl), 0.0), Vector2(r.size.x / float(anzahl), r.size.y)).grow(-_lw(r, 0.08))
		_box(ci, platz, f.lightened(0.15), f.darkened(0.3), 0.08, _lw(r, 0.02))
		ci.draw_line(Vector2(platz.position.x + platz.size.x * 0.3, platz.end.y - platz.size.y * 0.15), Vector2(platz.end.x - platz.size.x * 0.3, platz.end.y - platz.size.y * 0.15), f.darkened(0.4), _lw(r, 0.03))


func _fahrradstaender(ci: CanvasItem, r: Rect2, f: Color, a: float) -> void:
	_box(ci, _teil(r, 0.0, 0.42, 1.0, 0.16), f, f.darkened(0.35), 0.3, 1.0)
	var anzahl: int = maxi(1, int(r.size.x / 50.0))
	for i: int in range(anzahl):
		var x: float = r.position.x + r.size.x * (float(i) + 0.5) / float(anzahl)
		_box(ci, Rect2(Vector2(x - r.size.x * 0.03, r.position.y), Vector2(r.size.x * 0.06, r.size.y)), _a(Color("#4a5060"), a * 0.8), Color.TRANSPARENT, 0.5, 0.0)


# =====================================================================
#  Deko & Licht
# =====================================================================

func _kuebel(ci: CanvasItem, r: Rect2, f: Color, a: float) -> void:
	var m: Vector2 = r.get_center()
	var halb: Vector2 = r.size * 0.5
	_ellipse(ci, m + halb * 0.1, halb, Color(0.0, 0.0, 0.0, 0.25 * a))
	_ellipse(ci, m, halb, f)
	_ellipse(ci, m, halb * 0.82, _a(Color("#4a3424"), a))
	for i: int in range(7):
		var w: float = float(i) * 2.4
		_ellipse(ci, m + Vector2(cos(w), sin(w)) * halb * 0.35, halb * 0.32, _a(GRUEN.lightened(0.06 * float(i % 3)), a), 14)


func _laterne(ci: CanvasItem, r: Rect2, f: Color, a: float) -> void:
	var m: Vector2 = r.get_center()
	for k: int in range(4):
		ci.draw_circle(m, _min_halb(r) * (2.4 - 0.4 * float(k)), Color(1.0, 0.85, 0.45, 0.06 * a))
	_box(ci, r.grow(-r.size.x * 0.1), f, f.darkened(0.3), 0.15, 1.0)
	ci.draw_circle(m, _min_halb(r) * 0.4, _a(Color("#ffe08a"), a))


func _figur(ci: CanvasItem, r: Rect2, f: Color, a: float) -> void:
	var m: Vector2 = r.get_center()
	var halb: Vector2 = r.size * 0.5
	_ellipse(ci, m + halb * 0.12, halb, Color(0.0, 0.0, 0.0, 0.25 * a))
	_ellipse(ci, m, halb, _a(STEIN, a))
	_ellipse(ci, m, halb * 0.62, f)
	_ellipse(ci, m - halb * 0.15, halb * 0.25, f.lightened(0.25))


func _rankbogen(ci: CanvasItem, r: Rect2, f: Color, a: float) -> void:
	var lw: float = _lw(r, 0.1)
	var y: float = r.get_center().y
	for x: float in [r.position.x + lw, r.end.x - lw]:
		ci.draw_circle(Vector2(x, y), lw * 1.2, f.darkened(0.2))
	ci.draw_line(Vector2(r.position.x + lw, y - r.size.y * 0.25), Vector2(r.end.x - lw, y - r.size.y * 0.25), f, lw * 0.6)
	ci.draw_line(Vector2(r.position.x + lw, y + r.size.y * 0.25), Vector2(r.end.x - lw, y + r.size.y * 0.25), f, lw * 0.6)
	_streifen(ci, r, 6, f, lw * 0.4, false)
	for i: int in range(10):
		var p: Vector2 = r.position + r.size * Vector2(0.08 + 0.84 * fposmod(float(i) * 0.43, 1.0), 0.2 + 0.6 * fposmod(float(i) * 0.71, 1.0))
		ci.draw_circle(p, _min_halb(r) * 0.22, _a(GRUEN if i % 3 else Color("#e86a8a"), a * 0.85))
