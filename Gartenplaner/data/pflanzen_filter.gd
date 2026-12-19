class_name PflanzenFilter
extends RefCounted
## Welche Pflanzen in einer Liste erscheinen: Suchtext, Art und Merkmale.
## Mehrere Merkmale: Alle müssen passen (UND).

const ALLE_ARTEN: int = -1

var suchtext: String = ""
var art: int = ALLE_ARTEN
var merkmale: Array[String] = []


func _init(start_art: int = ALLE_ARTEN) -> void:
	art = start_art


func passt(e: PflanzeEintrag) -> bool:
	if e == null:
		return false
	if art != ALLE_ARTEN and e.art != art:
		return false
	for m: String in merkmale:
		if not e.hat_merkmal(m):
			return false
	var text: String = suchtext.strip_edges().to_lower()
	if text.is_empty():
		return true
	return e.pflanzen_name.to_lower().contains(text) or e.familie.to_lower().contains(text)


func filtere(liste: Array[PflanzeEintrag]) -> Array[PflanzeEintrag]:
	var ergebnis: Array[PflanzeEintrag] = []
	for e: PflanzeEintrag in liste:
		if passt(e):
			ergebnis.append(e)
	return ergebnis


## Art oder Merkmale gesetzt (der Suchtext zählt nicht, den sieht man im Eingabefeld).
func ist_eingeschraenkt() -> bool:
	return art != ALLE_ARTEN or not merkmale.is_empty()


func schalte_merkmal(merkmal_id: String) -> void:
	if merkmale.has(merkmal_id):
		merkmale.erase(merkmal_id)
	else:
		merkmale.append(merkmal_id)


func zuruecksetzen() -> void:
	art = ALLE_ARTEN
	merkmale.clear()
	suchtext = ""
