class_name DekoVorschau
extends Control
## Kleines Bild eines Deko-Objekts für Listen (zeichnet mit DekoZeichner, Seitenverhältnis bleibt).

var _stil: String = ""
var _farbe: Color = Color.WHITE
var _verhaeltnis: Vector2 = Vector2.ONE


static func erstelle(eintrag: DekoEintrag, kante: float) -> DekoVorschau:
	var v: DekoVorschau = DekoVorschau.new()
	v.custom_minimum_size = Vector2(kante, kante)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.setze(eintrag.stil, eintrag.farbe, Vector2(eintrag.breite_cm, eintrag.tiefe_cm))
	return v


func setze(stil: String, farbe: Color, groesse_cm: Vector2) -> void:
	_stil = stil
	_farbe = farbe
	_verhaeltnis = groesse_cm.max(Vector2.ONE)
	queue_redraw()


func _draw() -> void:
	if _stil.is_empty():
		return
	# In ein Quadrat einpassen, als wäre das Objekt 100 cm groß (Linienbreiten bleiben ansehnlich)
	var basis: Vector2 = _verhaeltnis / maxf(_verhaeltnis.x, _verhaeltnis.y) * 100.0
	var skala: float = minf(size.x, size.y) * 0.86 / 100.0
	draw_set_transform(size * 0.5, 0.0, Vector2(skala, skala))
	DekoZeichner.zeichne(self, _stil, Rect2(-basis * 0.5, basis), _farbe, 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
