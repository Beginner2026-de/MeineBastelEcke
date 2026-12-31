class_name DekoFilter
extends RefCounted
## Welche Deko-Objekte in einer Liste erscheinen: Suchtext, Kategorie und Merkmale (z. B. Vögel, Igel).
## Mehrere Merkmale: Alle müssen passen (UND) – wie beim PflanzenFilter.

const ALLE_KATEGORIEN: int = -1

var suchtext: String = ""
var kategorie: int = ALLE_KATEGORIEN
var merkmale: Array[String] = []


func passt(d: DekoEintrag) -> bool:
	if d == null:
		return false
	if kategorie != ALLE_KATEGORIEN and int(d.kategorie) != kategorie:
		return false
	for m: String in merkmale:
		if not d.merkmale.has(m):
			return false
	return not hat_suche() or treffer_punkte(d) > 0


func hat_suche() -> bool:
	return not suchtext.strip_edges().is_empty()


## Wie gut der Suchtext passt: Name vor Aussehen vor Kategorie (siehe SuchTreffer).
func treffer_punkte(d: DekoEintrag) -> int:
	var felder: Array[String] = [d.deko_name, DekoEintrag.stil_text(d.stil), DekoEintrag.kategorie_text(d.kategorie)]
	return SuchTreffer.punkte(felder, suchtext)


## Passende Einträge; mit Suchtext die besten Treffer zuerst, sonst in der Reihenfolge der Liste.
func filtere(liste: Array[DekoEintrag]) -> Array[DekoEintrag]:
	var ergebnis: Array[DekoEintrag] = []
	var punkte: Array[int] = []
	for d: DekoEintrag in liste:
		if passt(d):
			ergebnis.append(d)
			punkte.append(treffer_punkte(d))
	if not hat_suche():
		return ergebnis
	var sortiert: Array[DekoEintrag] = []
	sortiert.assign(SuchTreffer.sortiere(ergebnis, punkte))
	return sortiert


func ist_eingeschraenkt() -> bool:
	return kategorie != ALLE_KATEGORIEN or not merkmale.is_empty()


func schalte_merkmal(merkmal_id: String) -> void:
	if merkmale.has(merkmal_id):
		merkmale.erase(merkmal_id)
	else:
		merkmale.append(merkmal_id)


## Merkmale, die mindestens ein Deko-Objekt hat (nur diese werden als Filter angeboten), in fester Reihenfolge.
static func vorhandene_merkmale(liste: Array[DekoEintrag]) -> Array[String]:
	var ids: Array[String] = []
	for m_id: String in PflanzenMerkmale.alle_ids():
		for d: DekoEintrag in liste:
			if d.merkmale.has(m_id):
				ids.append(m_id)
				break
	return ids
