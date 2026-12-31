class_name BeetSortierer
extends RefCounted
## Ordnet die Pflanzen eines Beets platzsparend neu an.
##
## Regeln (siehe PflanzeEintrag.mindestabstand_cm):
##   - Hauptwurzelbereiche berühren sich nicht, auch nicht den Beetrand
##   - Blattkreise überlappen höchstens 10 %
## Wünsche (gehen in die Bewertung ein):
##   - möglichst dicht gepackt, damit eine große freie Fläche übrig bleibt
##   - keine niedrige Pflanze nördlich (oben im Plan) direkt hinter einer hohen, sonst steht sie im Schatten
##   - gute Mischkultur-Nachbarn nah, schlechte weit auseinander
##
## Vorgehen: Die Pflanzen werden nacheinander gesetzt, jede an die beste Stelle, an der sie
## eine schon gesetzte Pflanze oder den Rand gerade berührt (dort wird am wenigsten Platz
## verschenkt). Das wird mit mehreren Reihenfolgen und zwei Füllrichtungen (zeilenweise von oben,
## spaltenweise von links) versucht, das beste Ergebnis gewinnt.
## Was nirgends passt, kommt an die Stelle mit der kleinsten Überlappung und wird gemeldet.
##
## Hindernisse: Objekte, die auf der Fläche liegen (Terrasse, Hütte, Beet auf dem Rasen, ...).
## Dort dürfen keine Wurzeln hin. Auf Rasenflächen darf die halbe Wurzel über den Rand hinausragen,
## denn dort endet der Boden nicht wie bei einem Beet.

## So viele Reihenfolgen werden höchstens ausprobiert.
const MAX_VERSUCHE: int = 16
## Grenze für den Rechenaufwand (Versuche × Pflanzen²), damit große Beete nicht hängen.
const AUFWAND_GRENZE: int = 20000
## Punkte auf dem Kreis um jede gesetzte Pflanze, die zusätzlich geprüft werden.
const WINKEL_SCHRITTE: int = 24
## Rechen-Toleranz in cm.
const EPSILON: float = 0.05
## Mindestabstand der Pflanzenmitte zum Beetrand, auch bei sehr kleinen Wurzeln.
const MIN_RAND_CM: float = 4.0
## Ab so viel cm Höhenunterschied wirft die höhere Pflanze nennenswert Schatten.
const SCHATTEN_HOEHE_CM: float = 25.0

## Gewichte der Bewertung einer Stelle (kleiner = besser).
## Hauptrichtung: so wird aufgefüllt (zeilenweise von oben oder spaltenweise von links),
## Nebenrichtung: innerhalb der Zeile bzw. Spalte.
const GEWICHT_HAUPT: float = 1.0
const GEWICHT_NEBEN: float = 0.3
const GEWICHT_SCHLECHT: float = 3.0
const GEWICHT_GUT: float = 0.25
const GEWICHT_SCHATTEN: float = 0.5

## Gewichte der Bewertung eines ganzen Versuchs (kleiner = besser). Reihenfolge der Wichtigkeit:
## alles passt > keine schlechten Nachbarn > wenig Platz verbraucht > kein Schatten > gute Nachbarn
const NOTE_NICHT_PLATZIERT: float = 1000.0
const NOTE_SCHLECHT: float = 20.0
const NOTE_FLAECHE: float = 60.0
const NOTE_SCHATTEN: float = 2.0
const NOTE_GUT: float = 0.5


## Ergebnis:
##   "positionen":      instanz_id -> Vector2 (lokal im Beet, wie in beet["pflanzen"])
##   "nicht_platziert": Array[String] der instanz_ids, die nicht ohne Überlappung passen
##   "gute_paare", "schlechte_paare": Mischkultur-Paare, die nah beieinander stehen
static func sortiere(beet: Dictionary, datenbank: PflanzenDatenbank, hindernisse: Array[Rect2] = []) -> Dictionary:
	var pflanzen: Array[Dictionary] = []
	var eintraege: Array[PflanzeEintrag] = []
	for item: Variant in beet.get("pflanzen", []):
		if not (item is Dictionary):
			continue
		var eintrag: PflanzeEintrag = datenbank.finde_nach_id(String((item as Dictionary).get("pflanze_id", "")))
		if eintrag == null:
			continue
		pflanzen.append(item as Dictionary)
		eintraege.append(eintrag)

	var leer: Dictionary = {"positionen": {}, "nicht_platziert": [] as Array[String], "gute_paare": 0, "schlechte_paare": 0}
	var anzahl: int = pflanzen.size()
	if anzahl == 0:
		return leer

	var ctx: Dictionary = _baue_kontext(beet, eintraege, datenbank, hindernisse)
	var reihenfolgen: Array[Array] = _reihenfolgen(eintraege, pflanzen)

	# Bei quadratischen oder hohen Beeten lohnt nur das zeilenweise Füllen von oben
	var richtungen: Array[Richtung] = [Richtung.ZEILEN]
	var boden: Rect2 = ctx["boden"]
	if boden.size.x > boden.size.y * 1.15:
		richtungen.append(Richtung.SPALTEN)

	var bestes: Dictionary = {}
	var beste_note: float = INF
	for reihenfolge: Array in reihenfolgen:
		for richtung: Richtung in richtungen:
			ctx["richtung"] = richtung
			var versuch: Dictionary = _setze_alle(reihenfolge, ctx)
			var note: float = _bewerte_ergebnis(versuch, ctx)
			if note < beste_note:
				beste_note = note
				bestes = versuch

	var positionen: Dictionary = {}
	var nicht_platziert: Array[String] = []
	var pos_liste: Array[Vector2] = bestes["pos"]
	var ok_liste: Array[bool] = bestes["ok"]
	for i: int in range(anzahl):
		var inst: String = String(pflanzen[i].get("instanz_id", ""))
		positionen[inst] = pos_liste[i].snapped(Vector2(0.1, 0.1))
		if not ok_liste[i]:
			nicht_platziert.append(inst)
	var paare: Vector2i = _zaehle_paare(pos_liste, ctx)
	return {"positionen": positionen, "nicht_platziert": nicht_platziert, "gute_paare": paare.x, "schlechte_paare": paare.y}


## Prüft eine fertige Anordnung: instanz_ids, die eine Abstandsregel verletzen
## (zu eng oder mit den Wurzeln unter einem Hindernis).
static func finde_konflikte(beet: Dictionary, datenbank: PflanzenDatenbank, hindernisse: Array[Rect2] = []) -> Dictionary:
	var konflikte: Dictionary = {}
	if datenbank == null:
		return konflikte
	var liste: Array = beet.get("pflanzen", [])
	var eintraege: Array[PflanzeEintrag] = []
	for item: Variant in liste:
		eintraege.append(datenbank.finde_nach_id(String((item as Dictionary).get("pflanze_id", ""))))
	for i: int in range(liste.size()):
		var a: PflanzeEintrag = eintraege[i]
		if a == null:
			continue
		var pa: Vector2 = (liste[i] as Dictionary).get("pos", Vector2.ZERO) as Vector2
		var wurzel: float = maxf(a.platz_radius_cm(), MIN_RAND_CM)
		for h: Rect2 in hindernisse:
			if _abstand_zu_rect(pa, h) < wurzel - MischkulturService.ZU_ENG_TOLERANZ_CM:
				konflikte[String((liste[i] as Dictionary).get("instanz_id", ""))] = true
		for j: int in range(i + 1, liste.size()):
			var b: PflanzeEintrag = eintraege[j]
			if b == null:
				continue
			var pb: Vector2 = (liste[j] as Dictionary).get("pos", Vector2.ZERO) as Vector2
			if pa.distance_to(pb) < PflanzeEintrag.mindestabstand_cm(a, b) - MischkulturService.ZU_ENG_TOLERANZ_CM:
				konflikte[String((liste[i] as Dictionary).get("instanz_id", ""))] = true
				konflikte[String((liste[j] as Dictionary).get("instanz_id", ""))] = true
	return konflikte


## Rechtecke (lokal in der Fläche) aller Objekte, die über der Fläche liegen und sie berühren.
## Gedrehte Objekte (oder eine gedrehte Fläche) zählen mit ihrem umschließenden Rechteck in der Ausrichtung
## der Fläche. Andere Rasenflächen sind kein Hindernis.
static func hindernisse_fuer(plan: GartenPlan, flaeche: Dictionary) -> Array[Rect2]:
	var ergebnis: Array[Rect2] = []
	if plan == null or flaeche.is_empty():
		return ergebnis
	var flaeche_rect: Rect2 = Rect2(Vector2.ZERO, GartenGeometrie.groesse(flaeche))
	var darueber: bool = false
	for obj: Dictionary in plan.objekte:
		if String(obj.get("id", "")) == String(flaeche.get("id", "")):
			darueber = true
			continue
		if not darueber or String(obj.get("typ", "")) == GartenObjektFactory.TYP_GRUENFLAECHE:
			continue
		var r: Rect2 = GartenGeometrie.umschliessendes_rect_in(flaeche, obj)
		if r.intersects(flaeche_rect):
			ergebnis.append(r)
	return ergebnis


static func _abstand_zu_rect(p: Vector2, r: Rect2) -> float:
	return p.distance_to(p.clamp(r.position, r.end))


# =====================================================================
#  Vorbereitung
# =====================================================================

static func _boden_rect(beet: Dictionary) -> Rect2:
	var gr: Vector2 = beet.get("groesse", Vector2(200.0, 100.0)) as Vector2
	return Rect2(Vector2.ZERO, gr).grow(-GartenObjektFactory.beet_rahmen_cm(beet))


## Alles, was beim Setzen immer wieder gebraucht wird, einmal vorrechnen.
static func _baue_kontext(beet: Dictionary, eintraege: Array[PflanzeEintrag], datenbank: PflanzenDatenbank, hindernisse: Array[Rect2]) -> Dictionary:
	var anzahl: int = eintraege.size()
	var boden: Rect2 = _boden_rect(beet)
	# Mindestabstände und Mischkultur-Beziehung (+1 gut, -1 schlecht, 0 neutral) für jedes Paar
	var abstand: Array[PackedFloat32Array] = []
	var beziehung: Array[PackedInt32Array] = []
	for i: int in range(anzahl):
		var zeile_abstand: PackedFloat32Array = PackedFloat32Array()
		var zeile_beziehung: PackedInt32Array = PackedInt32Array()
		zeile_abstand.resize(anzahl)
		zeile_beziehung.resize(anzahl)
		for j: int in range(anzahl):
			zeile_abstand[j] = PflanzeEintrag.mindestabstand_cm(eintraege[i], eintraege[j])
			zeile_beziehung[j] = _beziehungs_wert(eintraege[i], eintraege[j], datenbank)
		abstand.append(zeile_abstand)
		beziehung.append(zeile_beziehung)

	# Erlaubter Bereich für die Mitte jeder Pflanze: Wurzeln bleiben im Beet
	# (im Rasen darf die halbe Wurzel über den Rand ragen)
	var rand_anteil: float = 0.5 if String(beet.get("typ", "")) == GartenObjektFactory.TYP_GRUENFLAECHE else 1.0
	var bereiche: Array[Rect2] = []
	var hoehen: PackedFloat32Array = PackedFloat32Array()
	var wurzel_radien: PackedFloat32Array = PackedFloat32Array()
	var hat_form: bool = GartenGeometrie.hat_form(beet)
	var boden_form: PackedVector2Array = GartenGeometrie.boden_lokal(beet, GartenObjektFactory.beet_rahmen_cm(beet)) if hat_form else PackedVector2Array()
	var zonen: Array[PackedVector2Array] = []
	for e: PflanzeEintrag in eintraege:
		wurzel_radien.append(maxf(e.platz_radius_cm(), MIN_RAND_CM))
		# Bei Gehölzen ist das schon nur die Baumscheibe: die muss ganz auf der Fläche liegen
		var rand: float = maxf(e.platz_radius_cm() * (1.0 if e.ist_gehoelz() else rand_anteil), MIN_RAND_CM)
		var lo: Vector2 = boden.position + Vector2(rand, rand)
		var hi: Vector2 = boden.end - Vector2(rand, rand)
		# Beet schmaler als die Wurzeln: dann eben mittig
		if lo.x > hi.x:
			lo.x = boden.get_center().x
			hi.x = lo.x
		if lo.y > hi.y:
			lo.y = boden.get_center().y
			hi.y = lo.y
		bereiche.append(Rect2(lo, hi - lo))
		hoehen.append(e.wuchs_hoehe_cm)
		# Freie Form: erlaubte Fläche für die Pflanzenmitte = Erde um den Randabstand nach innen versetzt
		zonen.append(GartenGeometrie.nach_innen(boden_form, rand) if hat_form else PackedVector2Array())

	return {
		"anzahl": anzahl,
		"boden": boden,
		"abstand": abstand,
		"beziehung": beziehung,
		"bereiche": bereiche,
		"hoehen": hoehen,
		"reichweite": MischkulturService.STANDARD_NACHBAR_RADIUS_CM,
		"hindernisse": hindernisse,
		"wurzel_radien": wurzel_radien,
		"hat_form": hat_form,
		"zonen": zonen,
	}


static func _beziehungs_wert(a: PflanzeEintrag, b: PflanzeEintrag, datenbank: PflanzenDatenbank) -> int:
	if a.id == b.id:
		return 0
	var bez: PflanzenBeziehung = datenbank.beziehung(a.id, b.id)
	if bez == null:
		return 0
	match bez.art:
		PflanzenBeziehung.Art.GUT:
			return 1
		PflanzenBeziehung.Art.SCHLECHT:
			return -1
	return 0


## Füllrichtungen: zeilenweise von oben (Norden) oder spaltenweise von links.
## Bei langen Beeten bleibt spaltenweise oft ein größeres zusammenhängendes Stück frei.
enum Richtung { ZEILEN, SPALTEN }


## Verschiedene Reihenfolgen, in denen die Pflanzen gesetzt werden (Listen von Indizes).
static func _reihenfolgen(eintraege: Array[PflanzeEintrag], pflanzen: Array[Dictionary]) -> Array[Array]:
	var anzahl: int = eintraege.size()
	var basis: Array[int] = []
	for i: int in range(anzahl):
		basis.append(i)

	var ergebnis: Array[Array] = []
	# 1. hoch vor niedrig, bei gleicher Höhe groß vor klein
	var nach_hoehe: Array[int] = basis.duplicate()
	nach_hoehe.sort_custom(func(x: int, y: int) -> bool:
		if not is_equal_approx(eintraege[x].wuchs_hoehe_cm, eintraege[y].wuchs_hoehe_cm):
			return eintraege[x].wuchs_hoehe_cm > eintraege[y].wuchs_hoehe_cm
		return eintraege[x].pflanzabstand_cm() > eintraege[y].pflanzabstand_cm())
	ergebnis.append(nach_hoehe)
	# 2. groß vor klein (packt am dichtesten)
	var nach_groesse: Array[int] = basis.duplicate()
	nach_groesse.sort_custom(func(x: int, y: int) -> bool:
		return eintraege[x].pflanzabstand_cm() > eintraege[y].pflanzabstand_cm())
	ergebnis.append(nach_groesse)
	# 3. gleiche Sorten zusammen, Sorten nach Höhe
	var nach_sorte: Array[int] = nach_hoehe.duplicate()
	nach_sorte.sort_custom(func(x: int, y: int) -> bool:
		if eintraege[x].id != eintraege[y].id:
			if not is_equal_approx(eintraege[x].wuchs_hoehe_cm, eintraege[y].wuchs_hoehe_cm):
				return eintraege[x].wuchs_hoehe_cm > eintraege[y].wuchs_hoehe_cm
			return eintraege[x].id < eintraege[y].id
		return String(pflanzen[x].get("instanz_id", "")) < String(pflanzen[y].get("instanz_id", "")))
	ergebnis.append(nach_sorte)

	# Weitere Versuche: leicht gemischte Varianten. Fester Startwert, damit derselbe
	# Knopfdruck immer dasselbe Ergebnis liefert.
	# Jede Reihenfolge läuft bis zu zweimal (Zeilen und Spalten)
	var versuche: int = clampi(floori(float(AUFWAND_GRENZE) / float(maxi(anzahl * anzahl * 2, 1))), 3, MAX_VERSUCHE)
	var zufall: RandomNumberGenerator = RandomNumberGenerator.new()
	zufall.seed = 20260419
	while ergebnis.size() < versuche:
		var vorlage: Array = ergebnis[ergebnis.size() % 3]
		var variante: Array[int] = []
		variante.assign(vorlage)
		# Benachbarte Pflanzen zufällig tauschen: die grobe Ordnung bleibt erhalten
		for _tausch: int in range(maxi(1, floori(anzahl * 0.5))):
			var stelle: int = zufall.randi_range(0, maxi(anzahl - 2, 0))
			if stelle + 1 < anzahl:
				var tmp: int = variante[stelle]
				variante[stelle] = variante[stelle + 1]
				variante[stelle + 1] = tmp
		ergebnis.append(variante)
	return ergebnis


# =====================================================================
#  Setzen
# =====================================================================

static func _setze_alle(reihenfolge: Array, ctx: Dictionary) -> Dictionary:
	var anzahl: int = int(ctx["anzahl"])
	var pos: Array[Vector2] = []
	var ok: Array[bool] = []
	pos.resize(anzahl)
	ok.resize(anzahl)
	var gesetzt: Array[int] = []
	var rest: Array[int] = []

	for item: Variant in reihenfolge:
		var i: int = int(item)
		var kandidaten: PackedVector2Array = _kandidaten(i, gesetzt, pos, ctx)
		var beste: Vector2 = Vector2.INF
		var beste_kosten: float = INF
		for p: Vector2 in kandidaten:
			if not _ist_frei(i, p, gesetzt, pos, ctx):
				continue
			var kosten: float = _kosten(i, p, gesetzt, pos, ctx)
			if kosten < beste_kosten:
				beste_kosten = kosten
				beste = p
		if beste_kosten < INF:
			pos[i] = beste
			ok[i] = true
			gesetzt.append(i)
		else:
			rest.append(i)

	# Was keinen freien Platz gefunden hat: dorthin, wo es am wenigsten überlappt
	for i: int in rest:
		pos[i] = _geringste_ueberlappung(i, gesetzt, pos, ctx)
		ok[i] = false
		gesetzt.append(i)
	return {"pos": pos, "ok": ok}


## Stellen, an denen Pflanze i den Rand oder schon gesetzte Pflanzen gerade berührt.
static func _kandidaten(i: int, gesetzt: Array[int], pos: Array[Vector2], ctx: Dictionary) -> PackedVector2Array:
	var bereich: Rect2 = (ctx["bereiche"] as Array[Rect2])[i]
	var abstand: PackedFloat32Array = (ctx["abstand"] as Array[PackedFloat32Array])[i]
	var lo: Vector2 = bereich.position
	var hi: Vector2 = bereich.end
	var punkte: PackedVector2Array = PackedVector2Array([lo, Vector2(hi.x, lo.y), Vector2(lo.x, hi.y), hi])

	for j: int in gesetzt:
		var mitte: Vector2 = pos[j]
		var r: float = abstand[j]
		# Berührt Pflanze j und eine Beetkante
		for x: float in [lo.x, hi.x]:
			var dx: float = x - mitte.x
			if absf(dx) <= r:
				var dy: float = sqrt(r * r - dx * dx)
				punkte.append(Vector2(x, mitte.y - dy))
				punkte.append(Vector2(x, mitte.y + dy))
		for y: float in [lo.y, hi.y]:
			var dy2: float = y - mitte.y
			if absf(dy2) <= r:
				var dx2: float = sqrt(r * r - dy2 * dy2)
				punkte.append(Vector2(mitte.x - dx2, y))
				punkte.append(Vector2(mitte.x + dx2, y))
		# Einige Punkte rundherum, falls keine Berührstelle frei ist
		for w: int in range(WINKEL_SCHRITTE):
			var winkel: float = TAU * float(w) / float(WINKEL_SCHRITTE)
			punkte.append(mitte + Vector2(cos(winkel), sin(winkel)) * r)

	var wurzel_r: float = (ctx["wurzel_radien"] as PackedFloat32Array)[i]
	# Freie Form: Ecken und Kanten der Zone, und wo Pflanze j eine (schräge) Kante berührt
	if bool(ctx["hat_form"]):
		var zone: PackedVector2Array = (ctx["zonen"] as Array[PackedVector2Array])[i]
		var schritt_z: float = maxf(wurzel_r, 10.0)
		for k: int in zone.size():
			var a: Vector2 = zone[k]
			var b: Vector2 = zone[(k + 1) % zone.size()]
			punkte.append(a)
			var laenge: float = a.distance_to(b)
			var s: float = schritt_z
			while s < laenge:
				punkte.append(a.lerp(b, s / laenge))
				s += schritt_z
			for j: int in gesetzt:
				_kreis_strecke(pos[j], abstand[j], a, b, punkte)

	# Ecken und Kanten der Hindernisse (mit Wurzelabstand)
	for h: Rect2 in ctx["hindernisse"] as Array[Rect2]:
		var aussen: Rect2 = h.grow(wurzel_r)
		var schritt: float = maxf(wurzel_r, 15.0)
		var x: float = aussen.position.x
		while x <= aussen.end.x:
			punkte.append(Vector2(x, aussen.position.y))
			punkte.append(Vector2(x, aussen.end.y))
			x += schritt
		var y: float = aussen.position.y
		while y <= aussen.end.y:
			punkte.append(Vector2(aussen.position.x, y))
			punkte.append(Vector2(aussen.end.x, y))
			y += schritt

	# Berührt zwei gesetzte Pflanzen gleichzeitig (die dichteste Packung)
	for a: int in range(gesetzt.size()):
		var ja: int = gesetzt[a]
		for b: int in range(a + 1, gesetzt.size()):
			var jb: int = gesetzt[b]
			_kreis_schnitte(pos[ja], abstand[ja], pos[jb], abstand[jb], punkte)
	return punkte


## Schnittpunkte eines Kreises mit der Strecke a–b anhängen.
static func _kreis_strecke(m: Vector2, radius: float, a: Vector2, b: Vector2, punkte: PackedVector2Array) -> void:
	var d: Vector2 = b - a
	var laenge2: float = d.length_squared()
	if laenge2 < 0.0001:
		return
	var f: Vector2 = a - m
	var bb: float = 2.0 * f.dot(d)
	var cc: float = f.length_squared() - radius * radius
	var diskriminante: float = bb * bb - 4.0 * laenge2 * cc
	if diskriminante < 0.0:
		return
	var wurzel: float = sqrt(diskriminante)
	for t_wert: float in [(-bb - wurzel) / (2.0 * laenge2), (-bb + wurzel) / (2.0 * laenge2)]:
		if t_wert >= 0.0 and t_wert <= 1.0:
			punkte.append(a + d * t_wert)


## Liegt p in der erlaubten Fläche von Pflanze i? (Nur bei freier Form eingeschränkt.)
static func _in_zone(i: int, p: Vector2, ctx: Dictionary) -> bool:
	if not bool(ctx["hat_form"]):
		return true
	var zone: PackedVector2Array = (ctx["zonen"] as Array[PackedVector2Array])[i]
	if zone.size() < 3:
		return false
	return Geometry2D.is_point_in_polygon(p, zone) or GartenGeometrie.abstand_zum_rand(zone, p) <= EPSILON * 2.0


## Schnittpunkte zweier Kreise anhängen (keine, wenn sie sich nicht schneiden).
static func _kreis_schnitte(m1: Vector2, r1: float, m2: Vector2, r2: float, punkte: PackedVector2Array) -> void:
	var d: float = m1.distance_to(m2)
	if d < 0.001 or d > r1 + r2 or d < absf(r1 - r2):
		return
	var a: float = (r1 * r1 - r2 * r2 + d * d) / (2.0 * d)
	var h: float = sqrt(maxf(r1 * r1 - a * a, 0.0))
	var richtung: Vector2 = (m2 - m1) / d
	var basis: Vector2 = m1 + richtung * a
	var quer: Vector2 = Vector2(-richtung.y, richtung.x) * h
	punkte.append(basis + quer)
	punkte.append(basis - quer)


static func _ist_frei(i: int, p: Vector2, gesetzt: Array[int], pos: Array[Vector2], ctx: Dictionary) -> bool:
	var bereich: Rect2 = (ctx["bereiche"] as Array[Rect2])[i]
	if p.x < bereich.position.x - EPSILON or p.y < bereich.position.y - EPSILON:
		return false
	if p.x > bereich.end.x + EPSILON or p.y > bereich.end.y + EPSILON:
		return false
	if not _in_zone(i, p, ctx):
		return false
	var wurzel_r: float = (ctx["wurzel_radien"] as PackedFloat32Array)[i]
	for h: Rect2 in ctx["hindernisse"] as Array[Rect2]:
		if _abstand_zu_rect(p, h) < wurzel_r - EPSILON:
			return false
	var abstand: PackedFloat32Array = (ctx["abstand"] as Array[PackedFloat32Array])[i]
	for j: int in gesetzt:
		if p.distance_to(pos[j]) < abstand[j] - EPSILON:
			return false
	return true


## Bewertung einer freien Stelle: kleiner ist besser.
static func _kosten(i: int, p: Vector2, gesetzt: Array[int], pos: Array[Vector2], ctx: Dictionary) -> float:
	var boden: Rect2 = ctx["boden"]
	var y_anteil: float = (p.y - boden.position.y) / maxf(boden.size.y, 1.0)
	var x_anteil: float = (p.x - boden.position.x) / maxf(boden.size.x, 1.0)
	var kosten: float = 0.0
	if int(ctx.get("richtung", Richtung.ZEILEN)) == Richtung.SPALTEN:
		kosten = GEWICHT_HAUPT * x_anteil + GEWICHT_NEBEN * y_anteil
	else:
		kosten = GEWICHT_HAUPT * y_anteil + GEWICHT_NEBEN * x_anteil

	var beziehung: PackedInt32Array = (ctx["beziehung"] as Array[PackedInt32Array])[i]
	var abstand: PackedFloat32Array = (ctx["abstand"] as Array[PackedFloat32Array])[i]
	var hoehen: PackedFloat32Array = ctx["hoehen"]
	var reichweite: float = float(ctx["reichweite"])
	for j: int in gesetzt:
		var d: float = p.distance_to(pos[j])
		if d >= reichweite:
			continue
		var naehe: float = 1.0 - d / reichweite
		if beziehung[j] < 0:
			kosten += GEWICHT_SCHLECHT * naehe
		elif beziehung[j] > 0 and d <= abstand[j] * 1.6:
			kosten -= GEWICHT_GUT
		if _beschattet(hoehen[i], p, hoehen[j], pos[j], abstand[j]):
			kosten += GEWICHT_SCHATTEN
	return kosten


## true, wenn eine der beiden Pflanzen direkt südlich (unten) der anderen steht und deutlich niedriger ist.
static func _beschattet(hoehe_a: float, pos_a: Vector2, hoehe_b: float, pos_b: Vector2, mindestabstand: float) -> bool:
	if pos_a.distance_to(pos_b) > mindestabstand * 1.8:
		return false
	if absf(pos_a.x - pos_b.x) > mindestabstand:
		return false
	# Unten im Plan = Süden. Steht die niedrige Pflanze nördlich (oben) der hohen, liegt sie im Schatten.
	if hoehe_a + SCHATTEN_HOEHE_CM < hoehe_b and pos_a.y < pos_b.y - 1.0:
		return true
	if hoehe_b + SCHATTEN_HOEHE_CM < hoehe_a and pos_b.y < pos_a.y - 1.0:
		return true
	return false


## Für Pflanzen ohne freien Platz: Stelle mit der kleinsten Summe an fehlendem Abstand.
static func _geringste_ueberlappung(i: int, gesetzt: Array[int], pos: Array[Vector2], ctx: Dictionary) -> Vector2:
	var bereich: Rect2 = (ctx["bereiche"] as Array[Rect2])[i]
	var abstand: PackedFloat32Array = (ctx["abstand"] as Array[PackedFloat32Array])[i]
	var schritt: float = maxf(2.0, minf(bereich.size.x, bereich.size.y) / 20.0)
	var beste: Vector2 = bereich.get_center()
	# Freie Form: Startwert in der Zone (bzw. auf der Erde), nicht in einer leeren Ecke des Rechtecks
	if bool(ctx["hat_form"]):
		var zone: PackedVector2Array = (ctx["zonen"] as Array[PackedVector2Array])[i]
		if zone.size() >= 3:
			beste = GartenGeometrie.klemme_in(zone, beste)
	var beste_ueberlappung: float = INF
	var y: float = bereich.position.y
	while y <= bereich.end.y + EPSILON:
		var x: float = bereich.position.x
		while x <= bereich.end.x + EPSILON:
			var p: Vector2 = Vector2(x, y)
			if not _in_zone(i, p, ctx):
				x += schritt
				continue
			var summe: float = 0.0
			for h: Rect2 in ctx["hindernisse"] as Array[Rect2]:
				summe += maxf(0.0, (ctx["wurzel_radien"] as PackedFloat32Array)[i] - _abstand_zu_rect(p, h)) * 2.0
			for j: int in gesetzt:
				summe += maxf(0.0, abstand[j] - p.distance_to(pos[j]))
			if summe < beste_ueberlappung:
				beste_ueberlappung = summe
				beste = p
			x += schritt
		y += schritt
	return beste


# =====================================================================
#  Bewertung eines ganzen Versuchs
# =====================================================================

static func _bewerte_ergebnis(versuch: Dictionary, ctx: Dictionary) -> float:
	var pos: Array[Vector2] = versuch["pos"]
	var ok: Array[bool] = versuch["ok"]
	var anzahl: int = int(ctx["anzahl"])
	var boden: Rect2 = ctx["boden"]
	var hoehen: PackedFloat32Array = ctx["hoehen"]
	var abstaende: Array[PackedFloat32Array] = ctx["abstand"]

	var note: float = 0.0
	# Verbrauchte Fläche: Rechteck um alle Pflanzen (mit halbem Pflanzabstand drumherum).
	# Je kleiner, desto mehr zusammenhängender Platz bleibt frei.
	var belegt: Rect2 = Rect2(pos[0], Vector2.ZERO)
	for i: int in range(anzahl):
		if not ok[i]:
			note += NOTE_NICHT_PLATZIERT
		var r: float = abstaende[i][i] * 0.5
		belegt = belegt.merge(Rect2(pos[i] - Vector2(r, r), Vector2(r, r) * 2.0))
	belegt = belegt.intersection(boden)
	note += NOTE_FLAECHE * belegt.get_area() / maxf(boden.get_area(), 1.0)

	var paare: Vector2i = _zaehle_paare(pos, ctx)
	note -= NOTE_GUT * float(paare.x)
	note += NOTE_SCHLECHT * float(paare.y)
	for i: int in range(anzahl):
		for j: int in range(i + 1, anzahl):
			if _beschattet(hoehen[i], pos[i], hoehen[j], pos[j], abstaende[i][j]):
				note += NOTE_SCHATTEN
	return note


## x = gute Paare nah beieinander, y = schlechte Paare in Reichweite.
static func _zaehle_paare(pos: Array[Vector2], ctx: Dictionary) -> Vector2i:
	var anzahl: int = int(ctx["anzahl"])
	var beziehung: Array[PackedInt32Array] = ctx["beziehung"]
	var abstaende: Array[PackedFloat32Array] = ctx["abstand"]
	var reichweite: float = float(ctx["reichweite"])
	var gute: int = 0
	var schlechte: int = 0
	for i: int in range(anzahl):
		for j: int in range(i + 1, anzahl):
			var d: float = pos[i].distance_to(pos[j])
			if beziehung[i][j] > 0 and d <= abstaende[i][j] * 1.6:
				gute += 1
			elif beziehung[i][j] < 0 and d < reichweite:
				schlechte += 1
	return Vector2i(gute, schlechte)
