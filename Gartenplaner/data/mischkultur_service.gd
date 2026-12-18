class_name MischkulturService
extends RefCounted

const STATUS_GUT: String = "gut"
const STATUS_SCHLECHT: String = "schlecht"
const STATUS_NEUTRAL: String = "neutral"

# Maximale Nachbarschafts-Entfernung im Beet (Mitte zu Mitte in cm)
const STANDARD_NACHBAR_RADIUS_CM: float = 115.0


static func bewerte_paar(a: PflanzeEintrag, b: PflanzeEintrag) -> Dictionary:
	if a == null or b == null:
		return {"status": STATUS_NEUTRAL, "grund": "Keine Mischkulturdaten verfügbar."}
	if a.id == b.id:
		return {"status": STATUS_NEUTRAL, "grund": "Gleiche Sorte – auf ausreichenden Pflanzabstand (%d cm) achten." % int(roundf(a.abstand_cm))}

	# 1. Direkt bei A gepflegt?
	var hit_a_gut: String = _finde_regel(a.gute_nachbarn, b)
	var hit_a_schl: String = _finde_regel(a.schlechte_nachbarn, b)
	if not hit_a_schl.is_empty():
		return {"status": STATUS_SCHLECHT, "grund": hit_a_schl}
	if not hit_a_gut.is_empty():
		return {"status": STATUS_GUT, "grund": hit_a_gut}

	# 2. Symmetrisch bei B gepflegt?
	var hit_b_schl: String = _finde_regel(b.schlechte_nachbarn, a)
	if not hit_b_schl.is_empty():
		return {"status": STATUS_SCHLECHT, "grund": hit_b_schl}
	var hit_b_gut: String = _finde_regel(b.gute_nachbarn, a)
	if not hit_b_gut.is_empty():
		return {"status": STATUS_GUT, "grund": hit_b_gut}

	return {"status": STATUS_NEUTRAL, "grund": "Neutral – verträgt sich in der Regel ohne besondere Wirkung."}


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
		var min_abstand: float = (ziel_eintrag.abstand_cm + (other_eintrag.abstand_cm if other_eintrag != null else 25.0)) * 0.5
		var reichweite: float = maxf(STANDARD_NACHBAR_RADIUS_CM, min_abstand * 2.4)
		if dist_cm > reichweite:
			continue

		var bew: Dictionary = bewerte_paar(ziel_eintrag, other_eintrag)
		var st: String = String(bew.get("status", STATUS_NEUTRAL))
		var grund: String = String(bew.get("grund", ""))
		var eng: bool = dist_cm < (min_abstand * 0.78)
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


static func sammle_empfehlungen(eintrag: PflanzeEintrag, datenbank: PflanzenDatenbank) -> Dictionary:
	var gute: Array[Dictionary] = []
	var schlechte: Array[Dictionary] = []
	if eintrag == null:
		return {"gute": gute, "schlechte": schlechte}

	var gesehene_gute: Dictionary = {}
	var gesehene_schl: Dictionary = {}

	# Zuerst explizit gespeicherte gute Nachbarn
	for r: Dictionary in eintrag.gute_nachbarn:
		var key: String = _regel_key(r)
		if key.is_empty() or gesehene_gute.has(key):
			continue
		gesehene_gute[key] = true
		var db_p: PflanzeEintrag = _finde_in_db(datenbank, r)
		gute.append({
			"id": db_p.id if db_p != null else String(r.get("id", "")),
			"name": db_p.pflanzen_name if db_p != null else String(r.get("name", "")),
			"grund": String(r.get("grund", "")),
			"in_db": db_p != null,
		})

	# Schlechte Nachbarn
	for r2: Dictionary in eintrag.schlechte_nachbarn:
		var key2: String = _regel_key(r2)
		if key2.is_empty() or gesehene_schl.has(key2):
			continue
		gesehene_schl[key2] = true
		var db_p2: PflanzeEintrag = _finde_in_db(datenbank, r2)
		schlechte.append({
			"id": db_p2.id if db_p2 != null else String(r2.get("id", "")),
			"name": db_p2.pflanzen_name if db_p2 != null else String(r2.get("name", "")),
			"grund": String(r2.get("grund", "")),
			"in_db": db_p2 != null,
		})

	# Symmetrische Einträge aus anderen Pflanzen der Datenbank ergänzen
	if datenbank != null:
		for other: PflanzeEintrag in datenbank.eintraege:
			if other == null or other.id == eintrag.id:
				continue
			var o_key: String = other.id.to_lower()
			var grund_g: String = _finde_regel(other.gute_nachbarn, eintrag)
			if not grund_g.is_empty() and not gesehene_gute.has(o_key) and not gesehene_gute.has(other.pflanzen_name.to_lower()):
				gesehene_gute[o_key] = true
				gute.append({"id": other.id, "name": other.pflanzen_name, "grund": grund_g, "in_db": true})
			var grund_s: String = _finde_regel(other.schlechte_nachbarn, eintrag)
			if not grund_s.is_empty() and not gesehene_schl.has(o_key) and not gesehene_schl.has(other.pflanzen_name.to_lower()):
				gesehene_schl[o_key] = true
				schlechte.append({"id": other.id, "name": other.pflanzen_name, "grund": grund_s, "in_db": true})

	return {"gute": gute, "schlechte": schlechte}


static func mache_tooltip_fuer_pflanze(e: PflanzeEintrag, grund: String = "") -> String:
	var zeilen: PackedStringArray = PackedStringArray()
	if not grund.is_empty():
		zeilen.append(grund)
	if e != null:
		if not zeilen.is_empty():
			zeilen.append("")
		if not e.beschreibung.is_empty():
			zeilen.append(e.beschreibung)
		var klima: PackedStringArray = PackedStringArray()
		if not e.sonne.is_empty():
			klima.append("Sonne: " + e.sonne)
		if not e.wasser.is_empty():
			klima.append("Wasser: " + e.wasser)
		if not e.temperatur.is_empty():
			klima.append("Temperatur: " + e.temperatur)
		if not klima.is_empty():
			zeilen.append("\n".join(klima))
	return "\n".join(zeilen)


static func _finde_regel(liste: Array[Dictionary], ziel: PflanzeEintrag) -> String:
	var z_id: String = ziel.id.to_lower().strip_edges()
	var z_name: String = ziel.pflanzen_name.to_lower().strip_edges()
	for r: Dictionary in liste:
		var r_id: String = String(r.get("id", "")).to_lower().strip_edges()
		var r_name: String = String(r.get("name", "")).to_lower().strip_edges()
		if (not r_id.is_empty() and r_id == z_id) or (not r_name.is_empty() and r_name == z_name):
			return String(r.get("grund", ""))
	return ""


static func _regel_key(r: Dictionary) -> String:
	var id_s: String = String(r.get("id", "")).to_lower().strip_edges()
	if not id_s.is_empty():
		return id_s
	return String(r.get("name", "")).to_lower().strip_edges()


static func _finde_in_db(db: PflanzenDatenbank, r: Dictionary) -> PflanzeEintrag:
	if db == null:
		return null
	var r_id: String = String(r.get("id", "")).strip_edges()
	if not r_id.is_empty():
		var e: PflanzeEintrag = db.finde_nach_id(r_id)
		if e != null:
			return e
	var r_name: String = String(r.get("name", "")).to_lower().strip_edges()
	if not r_name.is_empty():
		for e2: PflanzeEintrag in db.eintraege:
			if e2 != null and e2.pflanzen_name.to_lower().strip_edges() == r_name:
				return e2
	return null


static func _rang(st: String) -> int:
	if st == STATUS_SCHLECHT:
		return 0
	if st == STATUS_GUT:
		return 1
	return 2
