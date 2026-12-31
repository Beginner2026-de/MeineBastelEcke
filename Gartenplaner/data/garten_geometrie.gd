class_name GartenGeometrie
extends RefCounted
## Umrechnungen zwischen Welt (Garten, cm) und den lokalen Koordinaten eines Plan-Objekts.
##
## Ein Objekt hat "pos" (linke obere Ecke im ungedrehten Zustand), "groesse" und "rotation_deg"
## (Drehung um die Mitte). Lokale Koordinaten beginnen an der linken oberen Ecke des ungedrehten
## Objekts – so sind auch die Pflanzenpositionen im Beet gespeichert. Dadurch drehen Pflanzen
## automatisch mit, wenn man ein Beet oder einen Rasen dreht.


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


## Umriss lokal (Ecken im Uhrzeigersinn ab links oben).
static func umriss_lokal(obj: Dictionary) -> PackedVector2Array:
	var gr: Vector2 = groesse(obj)
	return PackedVector2Array([Vector2.ZERO, Vector2(gr.x, 0.0), gr, Vector2(0.0, gr.y)])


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
