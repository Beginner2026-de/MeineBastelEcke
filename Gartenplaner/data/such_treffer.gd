class_name SuchTreffer
extends RefCounted
## Bewertet, wie gut ein Suchtext passt, damit die besten Treffer oben stehen.
## Felder werden in Reihenfolge ihrer Wichtigkeit übergeben (z. B. Name, dann Familie/Kategorie):
## ein Treffer im ersten Feld schlägt immer jeden Treffer in einem späteren Feld.
## Innerhalb eines Feldes: genau gleich > Anfang > Wortanfang > irgendwo enthalten.

const GENAU: int = 4
const ANFANG: int = 3
const WORTANFANG: int = 2
const ENTHALTEN: int = 1
## Abstand zwischen zwei Feldern, größer als die beste Stufe eines Feldes
const FELD_SCHRITT: int = 10


## 0 = passt nicht, sonst je höher, desto besser.
static func punkte(felder: Array[String], suche: String) -> int:
	var s: String = suche.strip_edges().to_lower()
	if s.is_empty():
		return 0
	var beste: int = 0
	for i: int in felder.size():
		var stufe: int = _stufe(felder[i].to_lower(), s)
		if stufe > 0:
			beste = maxi(beste, stufe + (felder.size() - 1 - i) * FELD_SCHRITT)
	return beste


static func _stufe(text: String, s: String) -> int:
	if text == s:
		return GENAU
	if text.begins_with(s):
		return ANFANG
	var pos: int = text.find(s)
	if pos < 0:
		return 0
	while pos > 0:
		if not _ist_buchstabe(text[pos - 1]):
			return WORTANFANG
		pos = text.find(s, pos + 1)
	return ENTHALTEN


static func _ist_buchstabe(z: String) -> bool:
	return z.to_upper() != z.to_lower() or z.is_valid_int()


## Sortiert nach Punkten absteigend; bei gleichen Punkten bleibt die alte Reihenfolge (z. B. alphabetisch).
## punkte_liste[i] gehört zu liste[i]. Gibt eine neue Liste zurück.
static func sortiere(liste: Array, punkte_liste: Array[int]) -> Array:
	var reihen: Array[int] = []
	for i: int in liste.size():
		reihen.append(i)
	reihen.sort_custom(func(a: int, b: int) -> bool:
		if punkte_liste[a] != punkte_liste[b]:
			return punkte_liste[a] > punkte_liste[b]
		return a < b)
	var ergebnis: Array = []
	for i: int in reihen:
		ergebnis.append(liste[i])
	return ergebnis
