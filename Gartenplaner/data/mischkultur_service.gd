class_name MischkulturService
extends RefCounted
## Mischkultur-Bewertung im Beet. Liest ausschließlich die Beziehungen der PflanzenDatenbank.

const STATUS_GUT: String = "gut"
const STATUS_SCHLECHT: String = "schlecht"
const STATUS_NEUTRAL: String = "neutral"

# Maximale Nachbarschafts-Entfernung im Beet (Mitte zu Mitte in cm)
const STANDARD_NACHBAR_RADIUS_CM: float = 115.0
## So viele cm darf eine Pflanze unter dem Mindestabstand stehen, bevor sie als "zu eng" gilt.
const ZU_ENG_TOLERANZ_CM: float = 1.0


## Bewertung zweier Pflanzen nach der Beziehung in der Datenbank.
## Ohne eingetragene Beziehung gilt das Paar als neutral.
static func bewerte_paar(a: PflanzeEintrag, b: PflanzeEintrag, datenbank: PflanzenDatenbank) -> Dictionary:
	if a == null or b == null:
		return {"status": STATUS_NEUTRAL, "grund": "Pflanze nicht in der Datenbank."}
	if a.id == b.id:
		return {"status": STATUS_NEUTRAL, "grund": "Gleiche Sorte – auf ausreichenden Pflanzabstand (%d cm) achten." % int(roundf(a.pflanzabstand_cm()))}
	var bez: PflanzenBeziehung = datenbank.beziehung(a.id, b.id)
	if bez == null:
		return {"status": STATUS_NEUTRAL, "grund": "Keine Beziehung in der Datenbank eingetragen."}
	return {"status": status_von(bez.art), "grund": bez.grund}


static func status_von(art: PflanzenBeziehung.Art) -> String:
	match art:
		PflanzenBeziehung.Art.GUT:
			return STATUS_GUT
		PflanzenBeziehung.Art.SCHLECHT:
			return STATUS_SCHLECHT
	return STATUS_NEUTRAL


static func analysiere_beet_nachbarn(
	beet: Dictionary,
	ziel_instanz_id: String,
	datenbank: PflanzenDatenbank
) -> Dictionary:
	var ergebnis: Dictionary = {
		"nachbarn": [],
		"gute": 0,
		"schlechte": 0,
		"neutrale": 0,
		"zu_eng": 0,
		"score": 50,
		"label": "Neutral",
		"status": STATUS_NEUTRAL,
	}
	if beet.is_empty() or ziel_instanz_id.is_empty() or datenbank == null:
		return ergebnis

	var liste: Array = beet.get("pflanzen", [])
	var ziel_dict: Dictionary = {}
	for item: Variant in liste:
		if item is Dictionary and String((item as Dictionary).get("instanz_id", "")) == ziel_instanz_id:
			ziel_dict = item as Dictionary
			break
	if ziel_dict.is_empty():
		return ergebnis

	var ziel_pos: Vector2 = ziel_dict.get("pos", Vector2.ZERO) as Vector2
	var ziel_eintrag: PflanzeEintrag = datenbank.finde_nach_id(String(ziel_dict.get("pflanze_id", "")))
	if ziel_eintrag == null:
		return ergebnis

	var nachbarn: Array[Dictionary] = []
	var gute: int = 0
	var schlechte: int = 0
	var neutrale: int = 0
	var zu_eng: int = 0
	var score_delta: float = 0.0

	for item: Variant in liste:
		if not (item is Dictionary):
			continue
		var other: Dictionary = item as Dictionary
		var other_inst: String = String(other.get("instanz_id", ""))
		if other_inst == ziel_instanz_id:
			continue
		var other_pos: Vector2 = other.get("pos", Vector2.ZERO) as Vector2
		var dist_cm: float = ziel_pos.distance_to(other_pos)
		var other_eintrag: PflanzeEintrag = datenbank.finde_nach_id(String(other.get("pflanze_id", "")))
		var min_abstand: float = PflanzeEintrag.mindestabstand_cm(ziel_eintrag, other_eintrag) if other_eintrag != null else ziel_eintrag.pflanzabstand_cm()
		var reichweite: float = maxf(STANDARD_NACHBAR_RADIUS_CM, min_abstand * 2.4)
		if dist_cm > reichweite:
			continue

		var bew: Dictionary = bewerte_paar(ziel_eintrag, other_eintrag, datenbank)
		var st: String = String(bew.get("status", STATUS_NEUTRAL))
		var grund: String = String(bew.get("grund", ""))
		# Kleine Toleranz für Rundung und Fangraster
		var eng: bool = dist_cm < min_abstand - ZU_ENG_TOLERANZ_CM
		if eng:
			zu_eng += 1
			score_delta -= 12.0

		if st == STATUS_GUT:
			gute += 1
			score_delta += 20.0
		elif st == STATUS_SCHLECHT:
			schlechte += 1
			score_delta -= 32.0
		else:
			neutrale += 1

		nachbarn.append({
			"instanz_id": other_inst,
			"pflanze_id": String(other.get("pflanze_id", "")),
			"name": other_eintrag.pflanzen_name if other_eintrag != null else "Unbekannt",
			"pos": other_pos,
			"dist_cm": dist_cm,
			"status": st,
			"grund": grund,
			"zu_eng": eng,
		})

	nachbarn.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		var rx: int = _rang(String(x.get("status", "")))
		var ry: int = _rang(String(y.get("status", "")))
		if rx != ry:
			return rx < ry
		return float(x.get("dist_cm", 0.0)) < float(y.get("dist_cm", 0.0))
	)

	var basis_score: float = 60.0 if not nachbarn.is_empty() else 65.0
	var final_score: int = clampi(int(roundf(basis_score + score_delta)), 0, 100)
	var label_txt: String = "Neutral"
	var gesamt_status: String = STATUS_NEUTRAL
	if nachbarn.is_empty():
		label_txt = "Keine Nachbarn"
		gesamt_status = STATUS_NEUTRAL
	elif final_score >= 82:
		label_txt = "Sehr zufrieden"
		gesamt_status = STATUS_GUT
	elif final_score >= 62:
		label_txt = "Zufrieden"
		gesamt_status = STATUS_GUT
	elif final_score >= 42:
		label_txt = "Neutral"
		gesamt_status = STATUS_NEUTRAL
	else:
		label_txt = "Unzufrieden"
		gesamt_status = STATUS_SCHLECHT

	ergebnis["nachbarn"] = nachbarn
	ergebnis["gute"] = gute
	ergebnis["schlechte"] = schlechte
	ergebnis["neutrale"] = neutrale
	ergebnis["zu_eng"] = zu_eng
	ergebnis["score"] = final_score
	ergebnis["label"] = label_txt
	ergebnis["status"] = gesamt_status
	return ergebnis


## Alle eingetragenen Beziehungen einer Pflanze, nach Art sortiert:
## {"gut": [...], "neutral": [...], "schlecht": [...]}, jeweils {"eintrag": PflanzeEintrag, "grund": String}
static func sammle_empfehlungen(eintrag: PflanzeEintrag, datenbank: PflanzenDatenbank) -> Dictionary:
	var ergebnis: Dictionary = {STATUS_GUT: [], STATUS_NEUTRAL: [], STATUS_SCHLECHT: []}
	if eintrag == null or datenbank == null:
		return ergebnis
	for bez: PflanzenBeziehung in datenbank.beziehungen_von(eintrag.id):
		var partner: PflanzeEintrag = datenbank.finde_nach_id(bez.partner_von(eintrag.id))
		if partner == null:
			continue
		(ergebnis[status_von(bez.art)] as Array).append({"eintrag": partner, "grund": bez.grund})
	for liste: Variant in ergebnis.values():
		(liste as Array).sort_custom(_nach_partner_name)
	return ergebnis


static func _nach_partner_name(x: Dictionary, y: Dictionary) -> bool:
	var px: PflanzeEintrag = x["eintrag"] as PflanzeEintrag
	var py: PflanzeEintrag = y["eintrag"] as PflanzeEintrag
	return px.pflanzen_name.naturalnocasecmp_to(py.pflanzen_name) < 0


static func mache_tooltip_fuer_pflanze(e: PflanzeEintrag, grund: String = "") -> String:
	var zeilen: PackedStringArray = PackedStringArray()
	if not grund.is_empty():
		zeilen.append(grund)
		zeilen.append("")
	if e == null:
		return "\n".join(zeilen)
	if not e.beschreibung.is_empty():
		zeilen.append(e.beschreibung)
	zeilen.append("Art: " + e.art_text() + (", mehrjährig" if e.mehrjaehrig else ""))
	zeilen.append("Licht: " + e.licht_text())
	zeilen.append("Wasser: " + e.wasser_text())
	zeilen.append("Temperatur: " + e.temperatur_text())
	if not e.bluete_monate.is_empty():
		zeilen.append("Blüte: " + PflanzeEintrag.monate_text(e.bluete_monate))
	var merkmale: PackedStringArray = PackedStringArray()
	for m: String in PflanzenMerkmale.sortiert_mit_abgeleiteten(e.merkmale):
		merkmale.append(PflanzenMerkmale.merkmal_text(m))
	if not merkmale.is_empty():
		zeilen.append("Merkmale: " + ", ".join(merkmale))
	return "\n".join(zeilen)


static func _rang(st: String) -> int:
	if st == STATUS_SCHLECHT:
		return 0
	if st == STATUS_GUT:
		return 1
	return 2
