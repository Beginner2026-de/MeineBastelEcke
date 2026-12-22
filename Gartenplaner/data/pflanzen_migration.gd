class_name PflanzenMigration
extends RefCounted
## Bringt eine gespeicherte Pflanzen-Datenbank einmalig auf den aktuellen Stand.
## Jede Stufe läuft nur, wenn die Datei älter ist:  1 -> 2 -> 3 -> 4 -> 5
##
## Version 1 -> 2:
## Version 1 hatte freie Texte ("Vollsonnig (6–8 Std.)", "Februar – März") und pro Pflanze
## eigene Listen guter/schlechter Nachbarn, die auch auf Pflanzen zeigen konnten, die es
## gar nicht gab. Danach:
##   1. fehlende Standard-Pflanzen ergänzen (z. B. Petersilie, auf die verwiesen wurde)
##   2. freie Texte in strukturierte Felder umwandeln
##   3. Nachbarlisten zu einmaligen Beziehungen zusammenführen (bei Widerspruch gewinnt "schlecht")
##   4. Standard-Beziehungen der neu ergänzten Pflanzen übernehmen
## IDs bleiben erhalten, damit gespeicherte Gärten weiter funktionieren.
##
## Version 2 -> 3:
##   1. neue Standard-Pflanzen (z. B. Porree, Kohlrabi, Dill) samt Beziehungen ergänzen
##   2. Korrekturen übernehmen – aber nur, wo noch der alte Standardwert steht.
##      Was du selbst geändert hast, bleibt unangetastet.
##
## Version 3 -> 4:
##   Statt eines festen Pflanzabstands gibt es Wuchshöhe, Wuchsbreite, Wurzelbereich und Keimrate.
##   1. Standard-Pflanzen bekommen die Werte aus PflanzenWuchsDaten
##   2. eigene Pflanzen bekommen geschätzte Werte, mit denen ihr bisheriger Pflanzabstand gleich bleibt
##
## Version 4 -> 5:
##   1. Standard-Pflanzen bekommen Art, Blütezeit und Merkmale aus PflanzenKatalog.BESTAND
##      (eigene Pflanzen bleiben "Gemüse" ohne Merkmale, das lässt sich in der Datenbank ändern)
##   2. die neuen Pflanzen (Kräuter, Blumen, Sträucher, Bäume) samt Beziehungen ergänzen
##   3. den Deko-Katalog anlegen (fehlende Standard-Objekte ergänzen)

## Alte Namen in Nachbarlisten, die nicht genau einem Pflanzennamen entsprechen.
const NAMENS_ALIAS: Dictionary = {
	"kohlarten": "kohl",
	"erbsen": "erbse",
}

const MONAT_NAMEN: Dictionary = {
	"januar": 1, "jan": 1, "jänner": 1,
	"februar": 2, "feb": 2,
	"märz": 3, "maerz": 3, "mrz": 3, "mär": 3,
	"april": 4, "apr": 4,
	"mai": 5,
	"juni": 6, "jun": 6,
	"juli": 7, "jul": 7,
	"august": 8, "aug": 8,
	"september": 9, "sep": 9, "sept": 9,
	"oktober": 10, "okt": 10,
	"november": 11, "nov": 11,
	"dezember": 12, "dez": 12,
}


## Korrekturen der Standard-Daten in Version 3: {id, feld, alt, neu}
const KORREKTUREN_V3: Array[Dictionary] = [
	{"id": "gurke", "feld": "licht", "alt": PflanzeEintrag.Licht.HALBSCHATTEN, "neu": PflanzeEintrag.Licht.SONNIG},
	{"id": "zucchini", "feld": "licht", "alt": PflanzeEintrag.Licht.HALBSCHATTEN, "neu": PflanzeEintrag.Licht.SONNIG},
	{"id": "buschbohne", "feld": "licht", "alt": PflanzeEintrag.Licht.HALBSCHATTEN, "neu": PflanzeEintrag.Licht.SONNIG},
	{"id": "erdbeere", "feld": "aussaat_monate", "alt": [3, 4], "neu": [3, 4, 7, 8]},
	{"id": "erdbeere", "feld": "mehrjaehrig", "alt": false, "neu": true},
	{"id": "salbei", "feld": "mehrjaehrig", "alt": false, "neu": true},
	{"id": "melisse", "feld": "mehrjaehrig", "alt": false, "neu": true},
	{"id": "kohl", "feld": "beschreibung",
		"alt": "Steht für Weißkohl, Rotkohl, Wirsing und Brokkoli. Starkzehrer, mag kalkhaltigen Boden und gleichmäßige Feuchte.",
		"neu": "Steht für Weißkohl, Rotkohl und Wirsing. Starkzehrer, mag kalkhaltigen Boden und gleichmäßige Feuchte."},
]

## Korrigierte Beziehungen in Version 3: {a, b, alt, neu, grund}
const BEZIEHUNGS_KORREKTUREN_V3: Array[Dictionary] = [
	{"a": "gurke", "b": "paprika", "alt": PflanzenBeziehung.Art.SCHLECHT, "neu": PflanzenBeziehung.Art.NEUTRAL,
		"grund": "Quellen widersprechen sich: ähnlicher Wärmebedarf, aber die Gurke braucht deutlich mehr Feuchte."},
]


## Ändert db direkt und gibt einen kurzen Bericht zurück.
static func migriere(db: PflanzenDatenbank, standard: PflanzenDatenbank) -> String:
	var berichte: PackedStringArray = PackedStringArray()
	if db.version < 2:
		berichte.append("v1→2: " + _migriere_v1_auf_v2(db, standard))
	if db.version < 3:
		berichte.append("v2→3: " + _migriere_v2_auf_v3(db, standard))
	if db.version < 4:
		berichte.append("v3→4: " + _migriere_v3_auf_v4(db))
	if db.version < 5:
		berichte.append("v4→5: " + _migriere_v4_auf_v5(db, standard))
	if db.version < 6:
		berichte.append("v5→6: " + _migriere_v5_auf_v6(db))
	if db.version < 7:
		berichte.append("v6→7: %d Winterhärten ergänzt" % ergaenze_winterhaerte(db))
		db.version = 7
	if db.version < 8:
		berichte.append("v7→8: " + _migriere_v7_auf_v8(db, standard))
	if db.version < 9:
		var vorher: int = db.beziehungen.size()
		_migriere_v5_auf_v6(db)
		db.version = 9
		berichte.append("v8→9: %d Beziehungen ergänzt" % (db.beziehungen.size() - vorher))
	if db.version < 10:
		# Nur Standardpflanzen einstufen; eigene Pflanzen bleiben "nicht bewertet"
		var standard_ids: Dictionary = {}
		for e: PflanzeEintrag in standard.eintraege:
			standard_ids[e.id] = true
		db.version = 10
		berichte.append("v9→10: %d Pflanzen nach Invasivität eingestuft" % PflanzenInvasiv.ergaenze(db, standard_ids))
	if db.version < 11:
		var links: int = PflanzenWiki.ergaenze(db)
		var korrigiert: int = PflanzenKorrekturen.wende_an(db, standard)
		var winter: int = ergaenze_winterhaerte(db)
		db.version = 11
		berichte.append("v10→11: %d Wikipedia-Links, %d Werte korrigiert, %d Winterhärten ergänzt" % [links, korrigiert, winter])
	db.version = PflanzenDatenbank.AKTUELLE_VERSION
	return " | ".join(berichte)


static func _migriere_v2_auf_v3(db: PflanzenDatenbank, standard: PflanzenDatenbank) -> String:
	var neue_ids: Array[String] = _ergaenze_fehlende_pflanzen(db, standard)
	var neue_beziehungen: int = _uebernimm_standard_beziehungen(db, standard, neue_ids)
	var korrigiert: int = 0
	for k: Dictionary in KORREKTUREN_V3:
		var e: PflanzeEintrag = db.finde_nach_id(String(k["id"]))
		if e != null and e.get(String(k["feld"])) == k["alt"]:
			_setze_feld(e, String(k["feld"]), k["neu"])
			korrigiert += 1
	for k: Dictionary in BEZIEHUNGS_KORREKTUREN_V3:
		var b: PflanzenBeziehung = db.beziehung(String(k["a"]), String(k["b"]))
		if b != null and b.art == k["alt"]:
			b.art = k["neu"] as PflanzenBeziehung.Art
			b.grund = String(k["grund"])
			korrigiert += 1
	db.version = 3
	return "%d Pflanzen ergänzt, %d Beziehungen ergänzt, %d Werte korrigiert" % [neue_ids.size(), neue_beziehungen, korrigiert]


static func _migriere_v3_auf_v4(db: PflanzenDatenbank) -> String:
	var aus_daten: int = 0
	var geschaetzt: int = 0
	for e: PflanzeEintrag in db.eintraege:
		if e == null:
			continue
		if PflanzenWuchsDaten.wende_an(e):
			aus_daten += 1
		else:
			PflanzenWuchsDaten.schaetze_aus_abstand(e, e.alter_abstand_cm if e.alter_abstand_cm > 0.0 else 30.0)
			geschaetzt += 1
	db.version = 4
	return "%d Pflanzen mit Wuchsdaten, %d eigene Pflanzen geschätzt" % [aus_daten, geschaetzt]


static func _migriere_v4_auf_v5(db: PflanzenDatenbank, standard: PflanzenDatenbank) -> String:
	var mit_merkmalen: int = 0
	for e: PflanzeEintrag in db.eintraege:
		if e != null and PflanzenKatalog.wende_bestand_an(e):
			mit_merkmalen += 1

	# Nur die neuen Pflanzen ergänzen: Was du von den alten 60 gelöscht hast, bleibt gelöscht.
	var neue_ids: Array[String] = []
	for vorlage: PflanzeEintrag in standard.eintraege:
		if PflanzenKatalog.ist_neue_pflanze(vorlage.id) and db.finde_nach_id(vorlage.id) == null:
			db.eintraege.append(vorlage.duplicate(true) as PflanzeEintrag)
			neue_ids.append(vorlage.id)
	var neue_beziehungen: int = _uebernimm_standard_beziehungen(db, standard, neue_ids)

	var neue_deko: int = 0
	for vorlage: DekoEintrag in standard.deko_eintraege:
		if db.finde_deko(vorlage.id) == null:
			db.deko_eintraege.append(vorlage.duplicate(true) as DekoEintrag)
			neue_deko += 1
	db.version = 5
	return "%d Pflanzen mit Art und Merkmalen, %d Pflanzen und %d Beziehungen ergänzt, %d Deko-Objekte" % [
		mit_merkmalen, neue_ids.size(), neue_beziehungen, neue_deko]


## Trägt die Katalog-Beziehungen nach (Nachbarn für die neuen Kräuter, Blumen, Sträucher und Bäume).
## Nur Paare, bei denen beide Pflanzen noch da sind und du selbst noch nichts eingetragen hast.
static func _migriere_v5_auf_v6(db: PflanzenDatenbank) -> String:
	var anzahl: int = 0
	for zeile: Array in PflanzenKatalog.BEZIEHUNGEN:
		var a: String = String(zeile[0])
		var b: String = String(zeile[1])
		if db.finde_nach_id(a) == null or db.finde_nach_id(b) == null or db.beziehung(a, b) != null:
			continue
		var art: PflanzenBeziehung.Art = PflanzenBeziehung.Art.GUT if bool(zeile[2]) else PflanzenBeziehung.Art.SCHLECHT
		if db.setze_beziehung(a, b, art, String(zeile[3])):
			anzahl += 1
	db.version = 6
	return "%d Beziehungen ergänzt" % anzahl


## Pflanzen aus aller Welt: fehlende NEU_IN_V8-Pflanzen aus der Standard-Datenbank übernehmen,
## dann fehlende Katalog-Beziehungen und Winterhärten ergänzen. Vorhandenes bleibt unangetastet.
static func _migriere_v7_auf_v8(db: PflanzenDatenbank, standard: PflanzenDatenbank) -> String:
	var pflanzen: int = 0
	for pid: String in PflanzenKatalog.NEU_IN_V8:
		if db.finde_nach_id(pid) != null:
			continue
		var vorlage: PflanzeEintrag = standard.finde_nach_id(pid)
		if vorlage != null:
			db.eintraege.append(vorlage.duplicate(true) as PflanzeEintrag)
			pflanzen += 1
	var vorher: int = db.beziehungen.size()
	_migriere_v5_auf_v6(db)
	var winter: int = ergaenze_winterhaerte(db)
	db.version = 8
	return "%d Pflanzen, %d Beziehungen, %d Winterhärten ergänzt" % [pflanzen, db.beziehungen.size() - vorher, winter]


## Trägt die Winterhärte aus PflanzenKlima ein, wo das Feld noch leer ist (Nutzerwerte bleiben).
static func ergaenze_winterhaerte(db: PflanzenDatenbank) -> int:
	var anzahl: int = 0
	for e: PflanzeEintrag in db.eintraege:
		if e == null or e.winterhaerte_c != PflanzeEintrag.WINTERHAERTE_UNBEKANNT:
			continue
		var wert: int = PflanzenKlima.winterhaerte_fuer(e.id)
		if wert != PflanzeEintrag.WINTERHAERTE_UNBEKANNT:
			e.winterhaerte_c = wert
			anzahl += 1
	return anzahl


## Typisierte Arrays (Monate) brauchen assign(), alles andere geht direkt.
static func _setze_feld(e: PflanzeEintrag, feld: String, wert: Variant) -> void:
	if wert is Array:
		var monate: Array[int] = []
		monate.assign(wert as Array)
		e.set(feld, monate)
	else:
		e.set(feld, wert)


static func _migriere_v1_auf_v2(db: PflanzenDatenbank, standard: PflanzenDatenbank) -> String:
	var neue_ids: Array[String] = _ergaenze_fehlende_pflanzen(db, standard)

	for e: PflanzeEintrag in db.eintraege:
		if not e.alte_felder.is_empty():
			_wandle_felder(e, standard.finde_nach_id(e.id))

	var zaehler: Dictionary = {"uebernommen": 0, "widersprueche": 0}
	var nicht_gefunden: PackedStringArray = PackedStringArray()
	for e: PflanzeEintrag in db.eintraege:
		_uebernimm_nachbarn(db, e, "gute_nachbarn", PflanzenBeziehung.Art.GUT, zaehler, nicht_gefunden)
		_uebernimm_nachbarn(db, e, "schlechte_nachbarn", PflanzenBeziehung.Art.SCHLECHT, zaehler, nicht_gefunden)

	var aus_standard: int = _uebernimm_standard_beziehungen(db, standard, neue_ids)

	for e: PflanzeEintrag in db.eintraege:
		e.alte_felder.clear()
	db.version = 2

	var bericht: String = "%d Pflanzen ergänzt (%s), %d Beziehungen übernommen, %d aus Standard, %d Widersprüche" % [
		neue_ids.size(), ", ".join(neue_ids), int(zaehler["uebernommen"]), aus_standard, int(zaehler["widersprueche"])]
	if not nicht_gefunden.is_empty():
		bericht += ", nicht zugeordnet: " + ", ".join(nicht_gefunden)
	return bericht


# --- 1. Pflanzen ---

static func _ergaenze_fehlende_pflanzen(db: PflanzenDatenbank, standard: PflanzenDatenbank) -> Array[String]:
	var neue_ids: Array[String] = []
	for s: PflanzeEintrag in standard.eintraege:
		if db.finde_nach_id(s.id) == null and _finde_nach_name(db, s.pflanzen_name) == null:
			db.eintraege.append(s)
			neue_ids.append(s.id)
	return neue_ids


static func _finde_nach_name(db: PflanzenDatenbank, p_name: String) -> PflanzeEintrag:
	var gesucht: String = p_name.to_lower().strip_edges()
	for e: PflanzeEintrag in db.eintraege:
		if e.pflanzen_name.to_lower().strip_edges() == gesucht:
			return e
	return null


# --- 2. Felder ---

static func _wandle_felder(e: PflanzeEintrag, vorlage: PflanzeEintrag) -> void:
	var alt: Dictionary = e.alte_felder
	if vorlage != null:
		# Diese Felder gab es früher nicht – Startwert aus der Standard-Pflanze
		e.familie = vorlage.familie
		e.naehrstoffbedarf = vorlage.naehrstoffbedarf
		e.mehrjaehrig = vorlage.mehrjaehrig

	e.licht = lies_licht(String(alt.get("sonne", "")), vorlage.licht if vorlage != null else e.licht)
	e.wasserbedarf = lies_wasser(String(alt.get("wasser", "")), vorlage.wasserbedarf if vorlage != null else e.wasserbedarf)
	_lies_temperatur(e, String(alt.get("temperatur", "")))
	e.vorzucht_monate = lies_monate(String(alt.get("vorzucht_zeitpunkt", "")))
	e.aussaat_monate = lies_monate(String(alt.get("aussaat_zeitpunkt", "")))
	e.ernte_monate = lies_monate(String(alt.get("ernte_zeitpunkt", "")))


static func lies_licht(text: String, ersatz: PflanzeEintrag.Licht) -> PflanzeEintrag.Licht:
	var t: String = text.to_lower()
	if t.contains("vollsonn"):
		return PflanzeEintrag.Licht.VOLLSONNE
	if t.contains("halbschatt"):
		return PflanzeEintrag.Licht.HALBSCHATTEN
	if t.contains("schatt"):
		return PflanzeEintrag.Licht.SCHATTEN
	if t.contains("sonn"):
		return PflanzeEintrag.Licht.SONNIG
	return ersatz


## Das zuerst genannte Wort zählt: "Gering – mittel" -> gering, "Mittel – hoch" -> mittel.
static func lies_wasser(text: String, ersatz: PflanzeEintrag.Wasser) -> PflanzeEintrag.Wasser:
	var t: String = text.to_lower()
	var stellen: Dictionary = {
		PflanzeEintrag.Wasser.GERING: t.find("gering"),
		PflanzeEintrag.Wasser.MITTEL: t.find("mittel"),
		PflanzeEintrag.Wasser.HOCH: t.find("hoch"),
	}
	var bestes: PflanzeEintrag.Wasser = ersatz
	var beste_stelle: int = t.length() + 1
	for stufe: Variant in stellen:
		var stelle: int = int(stellen[stufe])
		if stelle >= 0 and stelle < beste_stelle:
			beste_stelle = stelle
			bestes = stufe as PflanzeEintrag.Wasser
	return bestes


static func _lies_temperatur(e: PflanzeEintrag, text: String) -> void:
	var regex: RegEx = RegEx.create_from_string("(-?\\d+)\\s*[–-]\\s*(-?\\d+)\\s*°")
	var treffer: RegExMatch = regex.search(text)
	if treffer != null:
		e.temperatur_min = int(treffer.get_string(1))
		e.temperatur_max = int(treffer.get_string(2))
	e.frostempfindlich = text.to_lower().contains("frostempfindlich")


## "Februar – März", "Okt – Nov oder März", "Keine Vorzucht" -> Monatsnummern 1–12
static func lies_monate(text: String) -> Array[int]:
	var monate: Array[int] = []
	var t: String = text.to_lower().strip_edges()
	if t.is_empty() or t.contains("keine") or t == "-":
		return monate
	if t.contains("ganzjährig") or t.contains("ganzjaehrig"):
		for m: int in range(1, 13):
			monate.append(m)
		return monate

	t = t.replace("–", " - ").replace("—", " - ").replace(" bis ", " - ")
	for zeichen: String in ["(", ")", ",", ";", ".", "/"]:
		t = t.replace(zeichen, " ")
	var vorher: int = -1
	var bereich: bool = false
	for wort: String in t.split(" ", false):
		if wort == "-":
			bereich = vorher > 0
			continue
		var m: int = _wort_zu_monat(wort)
		if m < 0:
			continue
		if bereich:
			_fuege_bereich_hinzu(monate, vorher, m)
		elif not monate.has(m):
			monate.append(m)
		vorher = m
		bereich = false
	monate.sort()
	return monate


static func _wort_zu_monat(wort: String) -> int:
	if MONAT_NAMEN.has(wort):
		return int(MONAT_NAMEN[wort])
	for schluessel: Variant in MONAT_NAMEN:
		var k: String = String(schluessel)
		if k.length() >= 4 and wort.begins_with(k):
			return int(MONAT_NAMEN[k])
	return -1


static func _fuege_bereich_hinzu(monate: Array[int], von: int, bis: int) -> void:
	var m: int = von
	while true:
		if not monate.has(m):
			monate.append(m)
		if m == bis:
			break
		m = m % 12 + 1


# --- 3. und 4. Beziehungen ---

static func _uebernimm_nachbarn(
	db: PflanzenDatenbank,
	e: PflanzeEintrag,
	feld: String,
	art: PflanzenBeziehung.Art,
	zaehler: Dictionary,
	nicht_gefunden: PackedStringArray
) -> void:
	var liste: Array = e.alte_felder.get(feld, [])
	for eintrag: Variant in liste:
		if not (eintrag is Dictionary):
			continue
		var regel: Dictionary = eintrag as Dictionary
		var partner: PflanzeEintrag = _finde_partner(db, regel)
		if partner == null or partner.id == e.id:
			var name_alt: String = String(regel.get("name", regel.get("id", "?")))
			if not nicht_gefunden.has(name_alt):
				nicht_gefunden.append(name_alt)
			continue
		var grund: String = String(regel.get("grund", ""))
		var vorhanden: PflanzenBeziehung = db.beziehung(e.id, partner.id)
		if vorhanden == null:
			db.setze_beziehung(e.id, partner.id, art, grund)
			zaehler["uebernommen"] = int(zaehler["uebernommen"]) + 1
		elif vorhanden.art != art:
			# Eine Seite sagt gut, die andere schlecht: vorsichtshalber schlecht
			zaehler["widersprueche"] = int(zaehler["widersprueche"]) + 1
			Loggie.warn("Widerspruch ", e.id, " – ", partner.id, ": als schlecht übernommen")
			if art == PflanzenBeziehung.Art.SCHLECHT:
				vorhanden.art = art
				vorhanden.grund = grund


static func _finde_partner(db: PflanzenDatenbank, regel: Dictionary) -> PflanzeEintrag:
	var p_id: String = String(regel.get("id", "")).strip_edges()
	if not p_id.is_empty() and db.finde_nach_id(p_id) != null:
		return db.finde_nach_id(p_id)
	var p_name: String = String(regel.get("name", "")).to_lower().strip_edges()
	if NAMENS_ALIAS.has(p_name):
		return db.finde_nach_id(String(NAMENS_ALIAS[p_name]))
	return _finde_nach_name(db, p_name)


static func _uebernimm_standard_beziehungen(db: PflanzenDatenbank, standard: PflanzenDatenbank, neue_ids: Array[String]) -> int:
	var anzahl: int = 0
	for b: PflanzenBeziehung in standard.beziehungen:
		if not (b.pflanze_a in neue_ids or b.pflanze_b in neue_ids):
			continue
		if db.beziehung(b.pflanze_a, b.pflanze_b) != null:
			continue
		if db.setze_beziehung(b.pflanze_a, b.pflanze_b, b.art, b.grund):
			anzahl += 1
	return anzahl
