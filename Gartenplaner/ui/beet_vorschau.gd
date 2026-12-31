class_name BeetVorschau
extends Control
## Kleine Vorschau eines Beets im Dialog "Bepflanzung planen": Erde, Hindernisse, bleibende und neue Pflanzen.
## Kreise = Pflanzabstand (halber Durchmesser je Seite), wie die Abstandskreise im Garten.

var beet: Dictionary = {}
var datenbank: PflanzenDatenbank = null
var hindernisse: Array[Rect2] = []
## [{"pflanze_id", "pos"}] – stehen bleibende Pflanzen (blass)
var bleibende: Array[Dictionary] = []
## [{"pflanze_id", "pos"}] – neue Pflanzen
var neue: Array[Dictionary] = []


func _ready() -> void:
	resized.connect(queue_redraw)


func _draw() -> void:
	if beet.is_empty():
		return
	var gr: Vector2 = beet.get("groesse", Vector2(200.0, 100.0)) as Vector2
	var rand: float = 8.0
	var platz: Vector2 = size - Vector2(rand, rand) * 2.0
	if platz.x <= 1.0 or platz.y <= 1.0 or gr.x <= 0.0 or gr.y <= 0.0:
		return
	var massstab: float = minf(platz.x / gr.x, platz.y / gr.y)
	var ursprung: Vector2 = (size - gr * massstab) * 0.5
	var rahmen: float = GartenObjektFactory.beet_rahmen_cm(beet) * massstab
	# Umriss (Rechteck oder freie Form) im Maßstab der Vorschau
	var umriss: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in GartenGeometrie.umriss_lokal(beet):
		umriss.append(ursprung + p * massstab)
	var linie: PackedVector2Array = umriss.duplicate()
	linie.append(umriss[0])
	if rahmen > 0.0:
		draw_colored_polygon(umriss, Color("#8a6a48"))
		var erde: PackedVector2Array = GartenGeometrie.nach_innen(umriss, rahmen)
		if erde.size() >= 3:
			draw_colored_polygon(erde, Color(beet.get("farbe", Color("#6b4f35")) as Color))
	else:
		draw_colored_polygon(umriss, Color(beet.get("farbe", Color("#6b4f35")) as Color))
	draw_polyline(linie, GartenTheme.rand_farbe(), 1.0, true)
	for r: Rect2 in hindernisse:
		draw_rect(Rect2(ursprung + r.position * massstab, r.size * massstab), Color(0.45, 0.45, 0.45, 0.75), true)
	_zeichne(bleibende, ursprung, massstab, 0.35)
	_zeichne(neue, ursprung, massstab, 0.9)


func _zeichne(liste: Array[Dictionary], ursprung: Vector2, massstab: float, deckkraft: float) -> void:
	if datenbank == null:
		return
	for p: Dictionary in liste:
		var e: PflanzeEintrag = datenbank.finde_nach_id(String(p.get("pflanze_id", "")))
		if e == null:
			continue
		var mitte: Vector2 = ursprung + (p.get("pos", Vector2.ZERO) as Vector2) * massstab
		var radius: float = maxf(e.pflanzabstand_cm() * 0.5 * massstab, 2.0)
		draw_circle(mitte, radius, Color(e.farbe, deckkraft * 0.45))
		draw_arc(mitte, radius, 0.0, TAU, 24, Color(e.farbe.lightened(0.2), deckkraft), 1.0, true)
		draw_circle(mitte, maxf(radius * 0.25, 1.5), Color(e.farbe, deckkraft))
