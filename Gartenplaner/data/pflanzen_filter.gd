class_name PflanzenFilter
extends RefCounted
## Welche Pflanzen in einer Liste erscheinen: Suchtext, Art, Merkmale und Invasivität.
## Mehrere Merkmale: Alle müssen passen (UND). Die Invasivität ist eine eigene Kategorie.

const ALLE_ARTEN: int = -1
## Invasivität egal (sonst ein Wert aus PflanzeEintrag.Invasiv)
const ALLE_STUFEN: int = -1

var suchtext: String = ""
var art: int = ALLE_ARTEN
var merkmale: Array[String] = []
var invasiv: int = ALLE_STUFEN


func _init(start_art: int = ALLE_ARTEN) -> void:
	art = start_art


func passt(e: PflanzeEintrag) -> bool:
	if e == null:
		return false
	if art != ALLE_ARTEN and e.art != art:
		return false
	if invasiv != ALLE_STUFEN and int(e.invasiv) != invasiv:
		return false
	for m: String in merkmale:
		if not e.hat_merkmal(m):
			return false
	return not hat_suche() or treffer_punkte(e) > 0


func hat_suche() -> bool:
	return not suchtext.strip_edges().is_empty()


## Wie gut der Suchtext passt: Name vor Familie (siehe SuchTreffer).
func treffer_punkte(e: PflanzeEintrag) -> int:
	var felder: Array[String] = [e.pflanzen_name, e.familie]
	return SuchTreffer.punkte(felder, suchtext)


## Passende Einträge; mit Suchtext die besten Treffer zuerst, sonst in der Reihenfolge der Liste.
func filtere(liste: Array[PflanzeEintrag]) -> Array[PflanzeEintrag]:
	var ergebnis: Array[PflanzeEintrag] = []
	var punkte: Array[int] = []
	for e: PflanzeEintrag in liste:
		if passt(e):
			ergebnis.append(e)
			punkte.append(treffer_punkte(e))
	if not hat_suche():
		return ergebnis
	var sortiert: Array[PflanzeEintrag] = []
	sortiert.assign(SuchTreffer.sortiere(ergebnis, punkte))
	return sortiert


## Art, Merkmale oder Invasivität gesetzt (der Suchtext zählt nicht, den sieht man im Eingabefeld).
func ist_eingeschraenkt() -> bool:
	return art != ALLE_ARTEN or not merkmale.is_empty() or invasiv != ALLE_STUFEN


func schalte_merkmal(merkmal_id: String) -> void:
	if merkmale.has(merkmal_id):
		merkmale.erase(merkmal_id)
	else:
		merkmale.append(merkmal_id)


func zuruecksetzen() -> void:
	art = ALLE_ARTEN
	merkmale.clear()
	invasiv = ALLE_STUFEN
	suchtext = ""
