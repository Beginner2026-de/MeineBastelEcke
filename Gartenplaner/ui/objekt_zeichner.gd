class_name ObjektZeichner
extends RefCounted
## Zeichnet die einzelnen Garten-Objekte (Rasen, Terrasse, Hütte, ...).
##
## Wird vom GartenCanvas aufgerufen, NACHDEM er die Transformation auf die Objektmitte gesetzt hat.
## Deshalb ist r immer ein Rechteck um (0, 0) in cm.


static func zeichne(ci: CanvasItem, obj: Dictionary, r: Rect2, farbe: Color, alpha: float) -> void:
	if GartenGeometrie.hat_form(obj):
		var form: PackedVector2Array = GartenGeometrie.umriss_um_mitte(obj)
		if Geometry2D.triangulate_polygon(form).size() >= 3:
			_zeichne_form(ci, obj, form, r, farbe, alpha)
			return
	match String(obj.get("typ", "")):
		GartenObjektFactory.TYP_GRUENFLAECHE:
			_zeichne_gruenflaeche(ci, r, farbe, alpha)
		GartenObjektFactory.TYP_TERRASSE:
			_zeichne_terrasse(ci, r, farbe, alpha)
		GartenObjektFactory.TYP_HUETTE:
			_zeichne_huette(ci, r, farbe, alpha)
		GartenObjektFactory.TYP_MAUER:
			_zeichne_mauer(ci, r, farbe, alpha)
		GartenObjektFactory.TYP_STEINPLATTE:
			_zeichne_steinplatte(ci, r, farbe, alpha)
		GartenObjektFactory.TYP_STEIN:
			_zeichne_stein(ci, r, farbe, alpha)
		GartenObjektFactory.TYP_PFLANZBEET:
			_zeichne_pflanzbeet(ci, obj, r, farbe, alpha)
		GartenObjektFactory.TYP_DEKO:
			DekoZeichner.zeichne(ci, String(obj.get("stil", "")), r, farbe, alpha)
		_:
			ci.draw_rect(r, farbe, true)


# =====================================================================
#  Freie Formen (Vieleck statt Rechteck): Beet, Rasen, Hütte, Terrasse
#  Muster (Streifen, Furchen, Dachlatten) werden auf das Vieleck zugeschnitten.
# =====================================================================

static func _zeichne_form(ci: CanvasItem, obj: Dictionary, form: PackedVector2Array, r: Rect2, farbe: Color, alpha: float) -> void:
	match String(obj.get("typ", "")):
		GartenObjektFactory.TYP_GRUENFLAECHE:
			_zeichne_gruenflaeche_form(ci, form, r, farbe, alpha)
		GartenObjektFactory.TYP_HUETTE:
			_zeichne_huette_form(ci, form, r, farbe, alpha)
		GartenObjektFactory.TYP_TERRASSE:
			_zeichne_terrasse_form(ci, form, r, farbe, alpha)
		GartenObjektFactory.TYP_PFLANZBEET:
			_zeichne_pflanzbeet_form(ci, obj, form, r, farbe, alpha)
		_:
			ci.draw_colored_polygon(form, farbe)


static func _verschoben(form: PackedVector2Array, um: Vector2) -> PackedVector2Array:
	var ergebnis: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in form:
		ergebnis.append(p + um)
	return ergebnis


static func _umrandung(ci: CanvasItem, form: PackedVector2Array, farbe: Color, breite: float) -> void:
	var linie: PackedVector2Array = form.duplicate()
	linie.append(form[0])
	ci.draw_polyline(linie, farbe, breite, true)


## Vieleck füllen (auch nicht-konvexe Formen).
static func _fuelle(ci: CanvasItem, form: PackedVector2Array, farbe: Color) -> void:
	if form.size() >= 3:
		ci.draw_colored_polygon(form, farbe)


## Gerade Linie, auf das Vieleck zugeschnitten.
static func _linie_in(ci: CanvasItem, form: PackedVector2Array, a: Vector2, b: Vector2, farbe: Color, breite: float) -> void:
	for stueck: PackedVector2Array in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([a, b]), form):
		if stueck.size() >= 2:
			ci.draw_line(stueck[0], stueck[stueck.size() - 1], farbe, breite)


## Rechteck, auf das Vieleck zugeschnitten.
static func _rechteck_in(ci: CanvasItem, form: PackedVector2Array, rect: Rect2, farbe: Color) -> void:
	var ecken: PackedVector2Array = PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)])
	for teil: PackedVector2Array in Geometry2D.intersect_polygons(ecken, form):
		_fuelle(ci, teil, farbe)


static func _zeichne_gruenflaeche_form(ci: CanvasItem, form: PackedVector2Array, r: Rect2, farbe: Color, alpha: float) -> void:
	_fuelle(ci, form, farbe)
	var hell: Color = farbe.lightened(0.08)
	hell.a = 0.35 * alpha
	var x: float = r.position.x
	var idx: int = 0
	while x < r.end.x:
		if idx % 2 == 0:
			_rechteck_in(ci, form, Rect2(x, r.position.y, 28.0, r.size.y), hell)
		x += 28.0
		idx += 1
	var halm_col: Color = farbe.lightened(0.25)
	halm_col.a = 0.28 * alpha
	var gx: float = r.position.x + 24.0
	while gx < r.end.x - 16.0:
		var gy: float = r.position.y + 24.0
		while gy < r.end.y - 16.0:
			var p: Vector2 = Vector2(gx + fmod(gx * 0.7 + gy * 0.3, 18.0) - 9.0, gy + fmod(gx * 0.4 + gy * 0.9, 18.0) - 9.0)
			if Geometry2D.is_point_in_polygon(p, form):
				ci.draw_line(p, p + Vector2(-2.5, -6.0), halm_col, 1.2)
				ci.draw_line(p, p + Vector2(2.5, -5.0), halm_col, 1.2)
			gy += 55.0
		gx += 55.0
	_umrandung(ci, form, farbe.darkened(0.22), 2.0)


## Holzdielen wie bei der rechteckigen Terrasse, auf die Form zugeschnitten.
static func _zeichne_terrasse_form(ci: CanvasItem, form: PackedVector2Array, r: Rect2, farbe: Color, alpha: float) -> void:
	_fuelle(ci, _verschoben(form, Vector2(4.0, 4.0)), Color(0.0, 0.0, 0.0, 0.22 * alpha))
	_fuelle(ci, form, farbe)
	var fuge_col: Color = farbe.darkened(0.32)
	fuge_col.a = 0.72 * alpha
	var glanz_col: Color = farbe.lightened(0.12)
	glanz_col.a = 0.28 * alpha
	var y: float = r.position.y
	var row: int = 0
	while y < r.end.y:
		var h: float = minf(14.0, r.end.y - y)
		if row % 2 == 1:
			_rechteck_in(ci, form, Rect2(r.position.x, y, r.size.x, h), glanz_col)
		_linie_in(ci, form, Vector2(r.position.x, y), Vector2(r.end.x, y), fuge_col, 1.2)
		# Stoßfugen versetzt
		var sx: float = r.position.x + (95.0 if row % 2 == 0 else 45.0)
		while sx < r.end.x - 10.0:
			_linie_in(ci, form, Vector2(sx, y), Vector2(sx, y + h), fuge_col, 1.0)
			sx += 135.0
		y += 14.0
		row += 1
	_umrandung(ci, form, farbe.darkened(0.38), 2.2)


static func _zeichne_huette_form(ci: CanvasItem, form: PackedVector2Array, r: Rect2, farbe: Color, alpha: float) -> void:
	_fuelle(ci, _verschoben(form, Vector2(7.0, 8.0)), Color(0.0, 0.0, 0.0, 0.30 * alpha))
	# Satteldach: hintere Hälfte heller, First in der Mitte des umschließenden Rechtecks
	var halb_y: float = r.size.y * 0.5
	_fuelle(ci, form, farbe.darkened(0.18))
	_rechteck_in(ci, form, Rect2(r.position, Vector2(r.size.x, halb_y)), farbe.lightened(0.10))
	var lin_col: Color = farbe.darkened(0.34)
	lin_col.a = 0.42 * alpha
	var y: float = r.position.y + 14.0
	while y < r.end.y - 4.0:
		if absf(y - (r.position.y + halb_y)) > 4.0:
			_linie_in(ci, form, Vector2(r.position.x, y), Vector2(r.end.x, y), lin_col, 1.0)
		y += 14.0
	var first_y: float = r.position.y + halb_y
	_linie_in(ci, form, Vector2(r.position.x, first_y), Vector2(r.end.x, first_y), farbe.lightened(0.28), 3.6)
	_umrandung(ci, form, farbe.darkened(0.42), 2.8)


static func _zeichne_pflanzbeet_form(ci: CanvasItem, obj: Dictionary, form: PackedVector2Array, r: Rect2, erde_farbe: Color, alpha: float) -> void:
	var stil: String = String(obj.get("stil", "hochbeet"))
	var rahmen: float = GartenObjektFactory.beet_rahmen_cm(obj)
	_fuelle(ci, _verschoben(form, Vector2(5.0, 6.0)), Color(0.0, 0.0, 0.0, 0.32 * alpha))
	if stil == "hochbeet":
		var holz: Color = Color("#9b6f47")
		holz.a = alpha
		_fuelle(ci, form, holz)
		_umrandung(ci, form, holz.darkened(0.42), 2.0)
		# Eckpfosten an jeder Ecke
		var ecke_col: Color = holz.darkened(0.25)
		for p: Vector2 in GartenGeometrie.nach_innen(form, rahmen * 0.55):
			ci.draw_circle(p, rahmen * 0.6, ecke_col)
	else:
		_fuelle(ci, form, erde_farbe.darkened(0.28))
	var boden: PackedVector2Array = GartenGeometrie.nach_innen(form, rahmen)
	if boden.size() < 3:
		return
	_fuelle(ci, boden, erde_farbe)
	var furche_col: Color = erde_farbe.darkened(0.24)
	furche_col.a = 0.45 * alpha
	var furchen: PackedVector2Array = GartenGeometrie.nach_innen(boden, 6.0)
	if furchen.size() < 3:
		return
	var fy: float = r.position.y + rahmen + 18.0
	while fy < r.end.y - rahmen - 10.0:
		_linie_in(ci, furchen, Vector2(r.position.x, fy), Vector2(r.end.x, fy), furche_col, 2.2)
		fy += 24.0


static func _zeichne_gruenflaeche(ci: CanvasItem, r: Rect2, farbe: Color, alpha: float) -> void:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = farbe
	sb.border_color = farbe.darkened(0.22)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	ci.draw_style_box(sb, r)

	# Subtile Rasenmäh-Streifen
	var streifen_w: float = 28.0
	var hell: Color = farbe.lightened(0.08)
	hell.a = 0.35 * alpha
	var x: float = r.position.x + 2.0
	var idx: int = 0
	while x < r.end.x - 2.0:
		if idx % 2 == 0:
			var w: float = minf(streifen_w, r.end.x - 2.0 - x)
			ci.draw_rect(Rect2(x, r.position.y + 2.0, w, r.size.y - 4.0), hell, true)
		x += streifen_w
		idx += 1

	# Feine Grashalm-Akzente
	var halm_col: Color = farbe.lightened(0.25)
	halm_col.a = 0.28 * alpha
	var step_x: float = 55.0
	var step_y: float = 55.0
	var gx: float = r.position.x + 24.0
	while gx < r.end.x - 16.0:
		var gy: float = r.position.y + 24.0
		while gy < r.end.y - 16.0:
			var ox: float = fmod(gx * 0.7 + gy * 0.3, 18.0) - 9.0
			var oy: float = fmod(gx * 0.4 + gy * 0.9, 18.0) - 9.0
			var p: Vector2 = Vector2(gx + ox, gy + oy)
			ci.draw_line(p, p + Vector2(-2.5, -6.0), halm_col, 1.2)
			ci.draw_line(p, p + Vector2(2.5, -5.0), halm_col, 1.2)
			gy += step_y
		gx += step_x


static func _zeichne_terrasse(ci: CanvasItem, r: Rect2, farbe: Color, alpha: float) -> void:
	ci.draw_rect(Rect2(r.position + Vector2(4.0, 4.0), r.size), Color(0.0, 0.0, 0.0, 0.22 * alpha), true)
	ci.draw_rect(r, farbe, true)

	# Holzdielen
	var dielen_h: float = 14.0
	var fuge_col: Color = farbe.darkened(0.32)
	fuge_col.a = 0.72 * alpha
	var glanz_col: Color = farbe.lightened(0.12)
	glanz_col.a = 0.28 * alpha
	var y: float = r.position.y
	var row: int = 0
	while y < r.end.y:
		var h: float = minf(dielen_h, r.end.y - y)
		if row % 2 == 1:
			ci.draw_rect(Rect2(r.position.x, y, r.size.x, h), glanz_col, true)
		ci.draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), fuge_col, 1.2)
		# Stoßfugen versetzt
		var offset: float = 95.0 if row % 2 == 0 else 45.0
		var sx: float = r.position.x + offset
		while sx < r.end.x - 10.0:
			ci.draw_line(Vector2(sx, y), Vector2(sx, y + h), fuge_col, 1.0)
			sx += 135.0
		y += dielen_h
		row += 1

	ci.draw_rect(r, farbe.darkened(0.38), false, 2.2)


static func _zeichne_huette(ci: CanvasItem, r: Rect2, farbe: Color, alpha: float) -> void:
	# Schlagschatten
	ci.draw_rect(Rect2(r.position + Vector2(7.0, 8.0), r.size), Color(0.0, 0.0, 0.0, 0.30 * alpha), true)

	# Satteldach (zwei Dachflächen)
	var dach_hell: Color = farbe.lightened(0.10)
	var dach_dunkel: Color = farbe.darkened(0.18)
	var halb_y: float = r.size.y * 0.5
	ci.draw_rect(Rect2(r.position, Vector2(r.size.x, halb_y)), dach_hell, true)
	ci.draw_rect(Rect2(Vector2(r.position.x, r.position.y + halb_y), Vector2(r.size.x, halb_y)), dach_dunkel, true)

	# Dachschindeln / Lattenlinien
	var lin_col: Color = farbe.darkened(0.34)
	lin_col.a = 0.42 * alpha
	var step: float = 14.0
	var y: float = r.position.y + step
	while y < r.end.y - 4.0:
		if absf(y - (r.position.y + halb_y)) > 4.0:
			ci.draw_line(Vector2(r.position.x + 2.0, y), Vector2(r.end.x - 2.0, y), lin_col, 1.0)
		y += step

	# Dachfirst
	var first_y: float = r.position.y + halb_y
	ci.draw_line(Vector2(r.position.x, first_y), Vector2(r.end.x, first_y), farbe.lightened(0.28), 3.6)
	ci.draw_line(Vector2(r.position.x, first_y + 2.0), Vector2(r.end.x, first_y + 2.0), Color(0.0, 0.0, 0.0, 0.25 * alpha), 1.5)

	# Traufe / Rahmen
	ci.draw_rect(r, farbe.darkened(0.42), false, 2.8)


static func _zeichne_mauer(ci: CanvasItem, r: Rect2, farbe: Color, alpha: float) -> void:
	ci.draw_rect(Rect2(r.position + Vector2(3.0, 4.0), r.size), Color(0.0, 0.0, 0.0, 0.28 * alpha), true)
	ci.draw_rect(r, farbe, true)

	var fuge: Color = farbe.darkened(0.36)
	fuge.a = 0.72 * alpha
	var horizontal: bool = r.size.x >= r.size.y
	if horizontal:
		var stein_l: float = 28.0
		var x: float = r.position.x + stein_l
		while x < r.end.x - 4.0:
			ci.draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), fuge, 1.4)
			x += stein_l
		ci.draw_line(Vector2(r.position.x, r.position.y + r.size.y * 0.5), Vector2(r.end.x, r.position.y + r.size.y * 0.5), Color(1.0, 1.0, 1.0, 0.14 * alpha), 1.4)
	else:
		var stein_h: float = 28.0
		var y: float = r.position.y + stein_h
		while y < r.end.y - 4.0:
			ci.draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), fuge, 1.4)
			y += stein_h
		ci.draw_line(Vector2(r.position.x + r.size.x * 0.5, r.position.y), Vector2(r.position.x + r.size.x * 0.5, r.end.y), Color(1.0, 1.0, 1.0, 0.14 * alpha), 1.4)

	ci.draw_rect(r, farbe.darkened(0.45), false, 2.0)


static func _zeichne_steinplatte(ci: CanvasItem, r: Rect2, farbe: Color, alpha: float) -> void:
	var sb_sh: StyleBoxFlat = StyleBoxFlat.new()
	sb_sh.bg_color = Color(0.0, 0.0, 0.0, 0.24 * alpha)
	sb_sh.set_corner_radius_all(5)
	ci.draw_style_box(sb_sh, Rect2(r.position + Vector2(3.0, 3.0), r.size))

	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = farbe
	sb.border_color = farbe.darkened(0.32)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(5)
	ci.draw_style_box(sb, r)

	# Subtiler Lichtrand innen
	var inner: Rect2 = Rect2(r.position + Vector2(4.0, 4.0), (r.size - Vector2(8.0, 8.0)).max(Vector2.ONE))
	var hl: Color = farbe.lightened(0.22)
	hl.a = 0.30 * alpha
	ci.draw_rect(inner, hl, false, 1.2)


static func _zeichne_stein(ci: CanvasItem, r: Rect2, farbe: Color, alpha: float) -> void:
	var punkte: PackedVector2Array = PackedVector2Array()
	var schatten_punkte: PackedVector2Array = PackedVector2Array()
	var rx: float = r.size.x * 0.5
	var ry: float = r.size.y * 0.5
	var segmente: int = 16
	for i: int in range(segmente):
		var a: float = (TAU * float(i)) / float(segmente)
		var mod: float = 0.90 + 0.10 * sin(a * 3.0 + 0.7) + 0.05 * cos(a * 5.0)
		var p: Vector2 = Vector2(cos(a) * rx * mod, sin(a) * ry * mod)
		punkte.append(p)
		schatten_punkte.append(p + Vector2(2.5, 3.0))

	ci.draw_colored_polygon(schatten_punkte, Color(0.0, 0.0, 0.0, 0.28 * alpha))
	ci.draw_colored_polygon(punkte, farbe)

	# Highlight oben links
	var hl_punkte: PackedVector2Array = PackedVector2Array()
	for i: int in range(segmente):
		var a2: float = (TAU * float(i)) / float(segmente)
		var mod2: float = 0.50 + 0.06 * sin(a2 * 3.0 + 0.7)
		hl_punkte.append(Vector2(-rx * 0.18 + cos(a2) * rx * mod2 * 0.85, -ry * 0.18 + sin(a2) * ry * mod2 * 0.85))
	var hl_col: Color = farbe.lightened(0.28)
	hl_col.a = 0.38 * alpha
	ci.draw_colored_polygon(hl_punkte, hl_col)

	var rand_pts: PackedVector2Array = punkte.duplicate()
	rand_pts.append(punkte[0])
	ci.draw_polyline(rand_pts, farbe.darkened(0.38), 1.8)


static func _zeichne_pflanzbeet(ci: CanvasItem, obj: Dictionary, r: Rect2, erde_farbe: Color, alpha: float) -> void:
	var stil: String = String(obj.get("stil", "hochbeet"))
	var rahmen: float = GartenObjektFactory.beet_rahmen_cm(obj)

	# Schatten
	var sb_sh: StyleBoxFlat = StyleBoxFlat.new()
	sb_sh.bg_color = Color(0.0, 0.0, 0.0, 0.32 * alpha)
	sb_sh.set_corner_radius_all(6 if stil == "hochbeet" else 10)
	ci.draw_style_box(sb_sh, Rect2(r.position + Vector2(5.0, 6.0), r.size))

	if stil == "hochbeet":
		var holz: Color = Color("#9b6f47")
		holz.a = alpha
		var sb_rahmen: StyleBoxFlat = StyleBoxFlat.new()
		sb_rahmen.bg_color = holz
		sb_rahmen.border_color = holz.darkened(0.42)
		sb_rahmen.set_border_width_all(2)
		sb_rahmen.set_corner_radius_all(5)
		ci.draw_style_box(sb_rahmen, r)

		# Eckpfosten-Akzent
		var ecke_col: Color = holz.darkened(0.25)
		var ec: float = rahmen * 1.15
		ci.draw_rect(Rect2(r.position, Vector2(ec, ec)), ecke_col, true)
		ci.draw_rect(Rect2(Vector2(r.end.x - ec, r.position.y), Vector2(ec, ec)), ecke_col, true)
		ci.draw_rect(Rect2(Vector2(r.position.x, r.end.y - ec), Vector2(ec, ec)), ecke_col, true)
		ci.draw_rect(Rect2(r.end - Vector2(ec, ec), Vector2(ec, ec)), ecke_col, true)
	else:
		var sb_rand: StyleBoxFlat = StyleBoxFlat.new()
		sb_rand.bg_color = erde_farbe.darkened(0.28)
		sb_rand.set_corner_radius_all(10)
		ci.draw_style_box(sb_rand, r)

	# Erde im Inneren
	var boden: Rect2 = Rect2(r.position + Vector2(rahmen, rahmen), (r.size - Vector2(rahmen * 2.0, rahmen * 2.0)).max(Vector2(6.0, 6.0)))
	var sb_erde: StyleBoxFlat = StyleBoxFlat.new()
	sb_erde.bg_color = erde_farbe
	sb_erde.set_corner_radius_all(3 if stil == "hochbeet" else 8)
	ci.draw_style_box(sb_erde, boden)

	# Dezente Pflanzfurchen
	var furche_col: Color = erde_farbe.darkened(0.24)
	furche_col.a = 0.45 * alpha
	var fy: float = boden.position.y + 18.0
	while fy < boden.end.y - 10.0:
		ci.draw_line(Vector2(boden.position.x + 6.0, fy), Vector2(boden.end.x - 6.0, fy), furche_col, 2.2)
		fy += 24.0
