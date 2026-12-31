class_name GartenGeometrie
extends RefCounted
## Umrechnungen zwischen Welt (Garten, cm) und den lokalen Koordinaten eines Plan-Objekts.
##
## Ein Objekt hat "pos" (linke obere Ecke im ungedrehten Zustand), "groesse" und "rotation_deg"
## (Drehung um die Mitte). Lokale Koordinaten beginnen an der linken oberen Ecke des ungedrehten
## Objekts – so sind auch die Pflanzenpositionen im Beet gespeichert. Dadurch drehen Pflanzen
## automatisch mit, wenn man ein Beet oder einen Rasen dreht.
##
## Freie Form (Beet, Rasen, Hütte, Terrasse): "form" = Ecken lokal (mind. 3). "groesse" ist dann immer das Rechteck
## um alle Ecken, und die kleinste Ecke liegt bei (0, 0). Ohne "form" ist das Objekt ein Rechteck.

const MIN_ECKEN: int = 3
const MAX_ECKEN: int = 48


static func groesse(obj: Dictionary) -> Vector2:
	return obj.get("groesse", Vector2(50.0, 50.0)) as Vector2


static func rect(obj: Dictionary) -> Rect2:
	return Rect2(obj.get("pos", Vector2.ZERO) as Vector2, groesse(obj))


static func mitte(obj: Dictionary) -> Vector2:
	return rect(obj).get_center()


static func rotation_rad(obj: Dictionary) -> float:
	return deg_to_rad(float(obj.get("rotation_deg", 0.0)))


## Welt -> lokal (0,0 = linke obere Ecke des ungedrehten Objekts).
static func zu_lokal(obj: Dictionary, welt: Vector2) -> Vector2:
	return (welt - mitte(obj)).rotated(-rotation_rad(obj)) + groesse(obj) * 0.5


## Lokal -> Welt.
static func zu_welt(obj: Dictionary, lokal: Vector2) -> Vector2:
	return mitte(obj) + (lokal - groesse(obj) * 0.5).rotated(rotation_rad(obj))


## Richtung (z. B. Mausweg) aus der Welt in die Ausrichtung des Objekts drehen.
static func richtung_zu_lokal(obj: Dictionary, welt_richtung: Vector2) -> Vector2:
	return welt_richtung.rotated(-rotation_rad(obj))


static func hat_form(obj: Dictionary) -> bool:
	var form: Variant = obj.get("form", null)
	return form is Array and (form as Array).size() >= MIN_ECKEN


## Umriss lokal: die freie Form oder die vier Ecken des Rechtecks (im Uhrzeigersinn ab links oben).
static func umriss_lokal(obj: Dictionary) -> PackedVector2Array:
	if hat_form(obj):
		var punkte: PackedVector2Array = PackedVector2Array()
		for p: Variant in obj["form"] as Array:
			if p is Vector2:
				punkte.append(p as Vector2)
		if punkte.size() >= MIN_ECKEN:
			return punkte
	var gr: Vector2 = groesse(obj)
	return PackedVector2Array([Vector2.ZERO, Vector2(gr.x, 0.0), gr, Vector2(0.0, gr.y)])


## Umriss um die Objektmitte (für ObjektZeichner, der auf die Mitte transformiert zeichnet).
static func umriss_um_mitte(obj: Dictionary) -> PackedVector2Array:
	var ergebnis: PackedVector2Array = PackedVector2Array()
	var halb: Vector2 = groesse(obj) * 0.5
	for p: Vector2 in umriss_lokal(obj):
		ergebnis.append(p - halb)
	return ergebnis


## Umriss um "einzug" cm nach innen versetzt (z. B. Erde ohne Holzrahmen). Leer, wenn nichts übrig bleibt.
static func nach_innen(umriss: PackedVector2Array, einzug: float) -> PackedVector2Array:
	if einzug <= 0.0:
		return umriss
	var beste: PackedVector2Array = PackedVector2Array()
	var beste_flaeche: float = 0.0
	for teil: PackedVector2Array in Geometry2D.offset_polygon(umriss, -einzug, Geometry2D.JOIN_MITER):
		var f: float = absf(flaeche(teil))
		if f > beste_flaeche:
			beste_flaeche = f
			beste = teil
	return beste


## Erdfläche lokal: Umriss ohne Rahmen bzw. Randabstand.
static func boden_lokal(obj: Dictionary, einzug: float) -> PackedVector2Array:
	return nach_innen(umriss_lokal(obj), einzug)


## Liegt p im Vieleck und mindestens "abstand" von jeder Kante entfernt?
static func liegt_innen(umriss: PackedVector2Array, p: Vector2, abstand: float = 0.0) -> bool:
	if umriss.size() < MIN_ECKEN or not Geometry2D.is_point_in_polygon(p, umriss):
		return false
	return abstand <= 0.0 or abstand_zum_rand(umriss, p) >= abstand - 0.05


static func abstand_zum_rand(umriss: PackedVector2Array, p: Vector2) -> float:
	var kleinster: float = INF
	for i: int in umriss.size():
		var a: Vector2 = umriss[i]
		var b: Vector2 = umriss[(i + 1) % umriss.size()]
		kleinster = minf(kleinster, p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)))
	return kleinster


## p, wenn es im Vieleck liegt, sonst der nächste Punkt auf dessen Rand.
static func klemme_in(umriss: PackedVector2Array, p: Vector2) -> Vector2:
	if umriss.size() < MIN_ECKEN or Geometry2D.is_point_in_polygon(p, umriss):
		return p
	var beste: Vector2 = p
	var kleinster: float = INF
	for i: int in umriss.size():
		var q: Vector2 = Geometry2D.get_closest_point_to_segment(p, umriss[i], umriss[(i + 1) % umriss.size()])
		if p.distance_squared_to(q) < kleinster:
			kleinster = p.distance_squared_to(q)
			beste = q
	return beste


## Fläche mit Vorzeichen (Gaußsche Trapezformel).
static func flaeche(umriss: PackedVector2Array) -> float:
	var summe: float = 0.0
	for i: int in umriss.size():
		var a: Vector2 = umriss[i]
		var b: Vector2 = umriss[(i + 1) % umriss.size()]
		summe += a.x * b.y - b.x * a.y
	return summe * 0.5


## Gültige Form: genug Ecken, Fläche > 0 und keine Kanten, die sich kreuzen.
static func ist_gueltige_form(punkte: PackedVector2Array) -> bool:
	if punkte.size() < MIN_ECKEN or punkte.size() > MAX_ECKEN or absf(flaeche(punkte)) < 1.0:
		return false
	var n: int = punkte.size()
	for i: int in n:
		for j: int in range(i + 1, n):
			# Nachbarkanten teilen eine Ecke – die zählen nicht
			if j == i + 1 or (i == 0 and j == n - 1):
				continue
			if Geometry2D.segment_intersects_segment(punkte[i], punkte[(i + 1) % n], punkte[j], punkte[(j + 1) % n]) != null:
				return false
	return true


## Stand eines Objekts vor dem Bearbeiten der Form (siehe setze_form).
static func merke_stand(obj: Dictionary) -> Dictionary:
	var pflanzen_pos: Array[Vector2] = []
	for p: Variant in obj.get("pflanzen", []):
		pflanzen_pos.append((p as Dictionary).get("pos", Vector2.ZERO) as Vector2)
	return {"pos": obj.get("pos", Vector2.ZERO), "groesse": groesse(obj), "rotation_deg": float(obj.get("rotation_deg", 0.0)),
		"form": umriss_lokal(obj), "pflanzen_pos": pflanzen_pos}


## Neue Ecken setzen. punkte sind lokal im Rahmen von "stand" (merke_stand). Danach liegt die kleinste Ecke
## wieder bei (0, 0), "groesse" umschließt die Form, und Ecken wie Pflanzen bleiben in der Welt, wo sie sind.
static func setze_form(obj: Dictionary, punkte: PackedVector2Array, stand: Dictionary) -> void:
	var r: Rect2 = Rect2(punkte[0], Vector2.ZERO)
	for p: Vector2 in punkte:
		r = r.expand(p)
	var form: Array = []
	for p: Vector2 in punkte:
		form.append(p - r.position)
	obj["form"] = form
	obj["groesse"] = r.size.max(Vector2.ONE)
	# Neue Mitte aus dem alten Rahmen in die Welt umrechnen
	var alt_gr: Vector2 = stand["groesse"] as Vector2
	var alt_mitte: Vector2 = (stand["pos"] as Vector2) + alt_gr * 0.5
	var winkel: float = deg_to_rad(float(stand["rotation_deg"]))
	var neue_mitte: Vector2 = alt_mitte + (r.get_center() - alt_gr * 0.5).rotated(winkel)
	obj["pos"] = neue_mitte - (obj["groesse"] as Vector2) * 0.5
	var pflanzen: Array = obj.get("pflanzen", [])
	var alt_pos: Array[Vector2] = stand["pflanzen_pos"]
	for i: int in mini(pflanzen.size(), alt_pos.size()):
		(pflanzen[i] as Dictionary)["pos"] = alt_pos[i] - r.position


## Form beim Ändern der Größe mitstrecken: start_form gehört zu alt_gr (z. B. Stand beim Beginn des Ziehens).
static func strecke_form(obj: Dictionary, start_form: Array, alt_gr: Vector2, neu_gr: Vector2) -> void:
	if start_form.size() < MIN_ECKEN or alt_gr.x <= 0.0 or alt_gr.y <= 0.0:
		return
	var faktor: Vector2 = neu_gr / alt_gr
	var form: Array = []
	for p: Variant in start_form:
		form.append((p as Vector2) * faktor)
	obj["form"] = form


static func umriss_welt(obj: Dictionary) -> PackedVector2Array:
	var ergebnis: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in umriss_lokal(obj):
		ergebnis.append(zu_welt(obj, p))
	return ergebnis


static func enthaelt(obj: Dictionary, welt: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(zu_lokal(obj, welt), umriss_lokal(obj))


## Achsenparalleles Rechteck um das (evtl. gedrehte) Objekt, in Weltkoordinaten.
static func umschliessendes_rect(obj: Dictionary) -> Rect2:
	return _rect_um(umriss_welt(obj))


## Achsenparalleles Rechteck um "anderes", in den lokalen Koordinaten von "obj".
static func umschliessendes_rect_in(obj: Dictionary, anderes: Dictionary) -> Rect2:
	var punkte: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in umriss_welt(anderes):
		punkte.append(zu_lokal(obj, p))
	return _rect_um(punkte)


## Winkel in Grad auf -180 … 180 bringen.
static func normiere_grad(grad: float) -> float:
	return wrapf(grad, -180.0, 180.0)


static func _rect_um(punkte: PackedVector2Array) -> Rect2:
	if punkte.is_empty():
		return Rect2()
	var r: Rect2 = Rect2(punkte[0], Vector2.ZERO)
	for p: Vector2 in punkte:
		r = r.expand(p)
	return r
