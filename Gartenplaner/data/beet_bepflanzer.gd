class_name BeetBepflanzer
extends RefCounted
## Bepflanzt ein Beet (oder einen Rasen) automatisch mit mehreren Pflanzenarten.
## Nur Rechnen, keine Oberfläche: Der Dialog BeetBepflanzenDialog zeigt die Vorschau und übernimmt das Ergebnis.
##
## Abstand:
##   WURZEL  – jede Art mit ihrem Pflanzabstand (Wurzel- bzw. Blattbreite, PflanzeEintrag.pflanzabstand_cm);
##             es werden so viele gesetzt, wie passen.
##   ANZAHL  – je Art die gewünschte Anzahl, gleichmäßig über den Platz verteilt (nie enger als der Pflanzabstand;
##             passt nicht alles, werden weniger gesetzt und das Ergebnis meldet es).
## Anordnung (Reihen laufen waagerecht oder senkrecht):
##   REIHEN   – jede Reihe eine Art; bei WURZEL wechseln sich die Arten Reihe für Reihe ab, bis das Beet voll ist.
##   RASTER   – jede Art bekommt einen eigenen Block nebeneinander, darin ein Gitter.
##   GEMISCHT – ein gemeinsames Gitter, die Arten wechseln sich schräg versetzt ab (Mischkultur).

enum Anordnung { REIHEN, RASTER, GEMISCHT }
enum Abstand { WURZEL, ANZAHL }


## wahl: [{"eintrag": PflanzeEintrag, "anzahl": int}, …] (anzahl nur bei Abstand.ANZAHL)
## hindernisse: Rechtecke lokal zur Fläche (BeetSortierer.hindernisse_fuer), dort wird nicht gepflanzt.
## vorhandene: [{"eintrag": PflanzeEintrag, "pos": Vector2}] – Pflanzen, die stehen bleiben.
## Ergebnis: {"pflanzen": [{"pflanze_id", "pos"}], "gesetzt": {id: n}, "gewuenscht": {id: n}}
static func plane(beet: Dictionary, wahl: Array[Dictionary], anordnung: Anordnung, abstand: Abstand,
		senkrecht: bool, hindernisse: Array[Rect2] = [], vorhandene: Array[Dictionary] = []) -> Dictionary:
	var gesetzt: Dictionary = {}
	var gewuenscht: Dictionary = {}
	var eintraege: Array[PflanzeEintrag] = []
	var anzahlen: Array[int] = []
	for w: Dictionary in wahl:
		var e: PflanzeEintrag = w.get("eintrag") as PflanzeEintrag
		if e == null:
			continue
		eintraege.append(e)
		anzahlen.append(maxi(int(w.get("anzahl", 1)), 1) if abstand == Abstand.ANZAHL else -1)
		gesetzt[e.id] = 0
		gewuenscht[e.id] = anzahlen.back()
	var ergebnis: Dictionary = {"pflanzen": [] as Array[Dictionary], "gesetzt": gesetzt, "gewuenscht": gewuenscht}
	if eintraege.is_empty():
		return ergebnis

	var boden: Rect2 = _boden_rect(beet)
	# Freie Form: nur Stellen, an denen die Pflanze ganz auf der Erde steht
	var form: PackedVector2Array = GartenGeometrie.boden_lokal(beet, GartenObjektFactory.beet_rahmen_cm(beet)) if GartenGeometrie.hat_form(beet) else PackedVector2Array()
	var rasen: bool = String(beet.get("typ", "")) == GartenObjektFactory.TYP_GRUENFLAECHE
	var laenge_u: float = boden.size.y if senkrecht else boden.size.x
	var laenge_v: float = boden.size.x if senkrecht else boden.size.y
	var punkte: Array[Dictionary] = []   # {"i": Artindex, "u": float, "v": float}
	match anordnung:
		Anordnung.REIHEN:
			punkte = _reihen(eintraege, anzahlen, laenge_u, laenge_v)
		Anordnung.RASTER:
			punkte = _raster(eintraege, anzahlen, laenge_u, laenge_v)
		_:
			punkte = _gemischt(eintraege, anzahlen, laenge_u, laenge_v)

	var liste: Array[Dictionary] = ergebnis["pflanzen"]
	for p: Dictionary in punkte:
		var e: PflanzeEintrag = eintraege[int(p["i"])]
		var uv: Vector2 = Vector2(float(p["v"]), float(p["u"])) if senkrecht else Vector2(float(p["u"]), float(p["v"]))
		var pos: Vector2 = boden.position + uv
		if not _ist_frei(e, pos, hindernisse, vorhandene):
			continue
		if not form.is_empty() and not GartenGeometrie.liegt_innen(form, pos, e.platz_radius_cm() * (0.5 if rasen and not e.ist_gehoelz() else 1.0)):
			continue
		liste.append({"pflanze_id": e.id, "pos": pos})
		gesetzt[e.id] = int(gesetzt[e.id]) + 1
	return ergebnis


## Text wie "12 Tomaten (von 15 gewünscht), 8 Basilikum" für die Vorschau.
static func zusammenfassung(ergebnis: Dictionary, datenbank: PflanzenDatenbank) -> String:
	var teile: PackedStringArray = []
	var gesetzt: Dictionary = ergebnis.get("gesetzt", {})
	var gewuenscht: Dictionary = ergebnis.get("gewuenscht", {})
	for pid: String in gesetzt:
		var e: PflanzeEintrag = datenbank.finde_nach_id(pid)
		var name_text: String = e.pflanzen_name if e != null else pid
		var text: String = "%d × %s" % [int(gesetzt[pid]), name_text]
		if int(gesetzt[pid]) == 0:
			text = "%s passt nicht mehr hinein" % name_text
		elif int(gewuenscht.get(pid, -1)) > int(gesetzt[pid]):
			text += " (von %d – mehr passt nicht)" % int(gewuenscht[pid])
		teile.append(text)
	return ", ".join(teile)


# --- Anordnungen (u = entlang der Reihe, v = quer dazu, beides ab Erdkante) ---

static func _reihen(eintraege: Array[PflanzeEintrag], anzahlen: Array[int], laenge_u: float, laenge_v: float) -> Array[Dictionary]:
	# Reihen als [Artindex, Anzahl in der Reihe]; zuerst festlegen, dann quer verteilen
	var reihen: Array[Array] = []
	if anzahlen[0] < 0:
		# So viele wie passen: Arten abwechselnd Reihe für Reihe; was quer nicht mehr passt,
		# schneidet die Schleife unten ab
		var i: int = 0
		for _r: int in range(400):
			var je_reihe: int = floori(laenge_u / eintraege[i].pflanzabstand_cm())
			if je_reihe >= 1:
				reihen.append([i, je_reihe])
			i = (i + 1) % eintraege.size()
	else:
		for i: int in range(eintraege.size()):
			var a: float = eintraege[i].pflanzabstand_cm()
			var je_reihe: int = floori(laenge_u / a)
			if je_reihe < 1:
				continue
			var rest: int = anzahlen[i]
			while rest > 0:
				var n: int = mini(rest, je_reihe)
				reihen.append([i, n])
				rest -= n
	# Querabstände der Reihen: Mindestabstand zwischen benachbarten Reihen, Rest gleichmäßig verteilt
	var mitten: Array[float] = []
	var pos_v: float = 0.0
	for r: int in range(reihen.size()):
		var e: PflanzeEintrag = eintraege[int(reihen[r][0])]
		if r == 0:
			pos_v = e.pflanzabstand_cm() * 0.5
		else:
			pos_v += _abstand(eintraege[int(reihen[r - 1][0])], e)
		if pos_v + e.pflanzabstand_cm() * 0.5 > laenge_v + 0.01:
			reihen.resize(r)
			break
		mitten.append(pos_v)
	var punkte: Array[Dictionary] = []
	if mitten.is_empty():
		return punkte
	var letzte: PflanzeEintrag = eintraege[int(reihen[mitten.size() - 1][0])]
	var frei: float = laenge_v - (mitten.back() + letzte.pflanzabstand_cm() * 0.5)
	var zusatz: float = frei / float(mitten.size() + 1)
	for r: int in range(mitten.size()):
		var i: int = int(reihen[r][0])
		for u: float in _verteile(laenge_u, int(reihen[r][1])):
			punkte.append({"i": i, "u": u, "v": mitten[r] + zusatz * float(r + 1)})
	return punkte


static func _raster(eintraege: Array[PflanzeEintrag], anzahlen: Array[int], laenge_u: float, laenge_v: float) -> Array[Dictionary]:
	# Blockbreite: jede Art mindestens eine Spalte (ihr Pflanzabstand), den Rest gleich (so viele wie passen)
	# bzw. nach benötigter Fläche (Anzahl × Abstand²) verteilt. Reicht der Platz nicht einmal für eine
	# Spalte je Art, nach Pflanzabstand teilen.
	var gewichte: Array[float] = []
	var summe: float = 0.0
	var mindest: float = 0.0
	for i: int in range(eintraege.size()):
		var a: float = eintraege[i].pflanzabstand_cm()
		var g: float = 1.0 if anzahlen[i] < 0 else float(anzahlen[i]) * a * a
		gewichte.append(g)
		summe += g
		mindest += a
	var rest_u: float = laenge_u - mindest
	var breiten: Array[float] = []
	if rest_u >= 0.0:
		for i: int in range(eintraege.size()):
			breiten.append(eintraege[i].pflanzabstand_cm() + rest_u * gewichte[i] / summe)
	else:
		# Zu schmal für alle: der Reihe nach, solange noch eine Spalte passt; Rest auf diese verteilen
		var belegt: float = 0.0
		var anzahl_bloecke: int = 0
		for i: int in range(eintraege.size()):
			var a: float = eintraege[i].pflanzabstand_cm()
			var passt: bool = belegt + a <= laenge_u + 0.01
			breiten.append(a if passt else 0.0)
			if passt:
				belegt += a
				anzahl_bloecke += 1
		for i: int in range(breiten.size()):
			if breiten[i] > 0.0:
				breiten[i] += (laenge_u - belegt) / float(anzahl_bloecke)
	var punkte: Array[Dictionary] = []
	var start_u: float = 0.0
	for i: int in range(eintraege.size()):
		var breite: float = breiten[i]
		var a: float = eintraege[i].pflanzabstand_cm()
		var spalten_max: int = floori(breite / a)
		var zeilen_max: int = floori(laenge_v / a)
		if spalten_max >= 1 and zeilen_max >= 1:
			var spalten: int = spalten_max
			var zeilen: int = zeilen_max
			if anzahlen[i] >= 0:
				var n: int = mini(anzahlen[i], spalten_max * zeilen_max)
				spalten = mini(spalten_max, ceili(float(n) / float(zeilen_max)))
				zeilen = ceili(float(n) / float(spalten))
			var gesetzt: int = 0
			for v: float in _verteile(laenge_v, zeilen):
				for u: float in _verteile(breite, spalten):
					if anzahlen[i] >= 0 and gesetzt >= anzahlen[i]:
						break
					punkte.append({"i": i, "u": start_u + u, "v": v})
					gesetzt += 1
		start_u += breite
	return punkte


static func _gemischt(eintraege: Array[PflanzeEintrag], anzahlen: Array[int], laenge_u: float, laenge_v: float) -> Array[Dictionary]:
	# Ein Gitter für alle. Waagerecht/senkrecht stehen immer verschiedene Arten nebeneinander,
	# gleiche Arten nur schräg (Abstand Gitterweite × √2) – daher reicht für gleiche Paare a·√2.
	var a: float = 0.0
	for x: int in range(eintraege.size()):
		for y: int in range(eintraege.size()):
			var noetig: float = _abstand(eintraege[x], eintraege[y])
			if x == y and eintraege.size() > 1:
				noetig /= sqrt(2.0)
			a = maxf(a, noetig)
	var spalten: int = floori(laenge_u / a)
	var zeilen: int = floori(laenge_v / a)
	var punkte: Array[Dictionary] = []
	if spalten < 1 or zeilen < 1:
		return punkte
	var rest: Array[int] = anzahlen.duplicate()
	if anzahlen[0] >= 0:
		var gesamt: int = 0
		for n: int in anzahlen:
			gesamt += n
		gesamt = mini(gesamt, spalten * zeilen)
		var sp: int = mini(spalten, ceili(float(gesamt) / float(zeilen)))
		zeilen = ceili(float(gesamt) / float(sp))
		spalten = sp
	var k: int = eintraege.size()
	var vs: Array[float] = _verteile(laenge_v, zeilen)
	var us: Array[float] = _verteile(laenge_u, spalten)
	for z: int in range(vs.size()):
		for s: int in range(us.size()):
			# Schräg versetzt: Nachbarn in Reihe und Spalte sind verschiedene Arten
			var i: int = (s + z) % k
			if anzahlen[0] >= 0:
				var versuche: int = 0
				while rest[i] <= 0 and versuche < k:
					i = (i + 1) % k
					versuche += 1
				if rest[i] <= 0:
					return punkte
				rest[i] -= 1
			punkte.append({"i": i, "u": us[s], "v": vs[z]})
	return punkte


# --- Hilfen ---

## anzahl Mitten gleichmäßig auf laenge verteilt (Rand = halber Abstand).
static func _verteile(laenge: float, anzahl: int) -> Array[float]:
	var mitten: Array[float] = []
	for k: int in range(anzahl):
		mitten.append((float(k) + 0.5) * laenge / float(anzahl))
	return mitten


static func _abstand(a: PflanzeEintrag, b: PflanzeEintrag) -> float:
	return PflanzeEintrag.mindestabstand_cm(a, b)


static func _boden_rect(beet: Dictionary) -> Rect2:
	var gr: Vector2 = beet.get("groesse", Vector2(200.0, 100.0)) as Vector2
	return Rect2(Vector2.ZERO, gr).grow(-GartenObjektFactory.beet_rahmen_cm(beet))


static func _ist_frei(e: PflanzeEintrag, pos: Vector2, hindernisse: Array[Rect2], vorhandene: Array[Dictionary]) -> bool:
	for r: Rect2 in hindernisse:
		if pos.distance_to(pos.clamp(r.position, r.end)) < e.platz_radius_cm():
			return false
	for v: Dictionary in vorhandene:
		var andere: PflanzeEintrag = v.get("eintrag") as PflanzeEintrag
		if andere != null and pos.distance_to(v.get("pos", Vector2.ZERO) as Vector2) < PflanzeEintrag.mindestabstand_cm(e, andere):
			return false
	return true
