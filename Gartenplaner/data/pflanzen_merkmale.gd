class_name PflanzenMerkmale
extends RefCounted
## Arten, Merkmale und Themen-Vorschläge für Pflanzen (und Deko-Objekte wie das Igelhaus).
##
## Arten:    Gemüse, Kräuter, Blumen, Sträucher, Bäume (genau eine pro Pflanze)
## Merkmale: beliebig viele pro Pflanze, als kurze IDs gespeichert ("bienenweide", "heimisch", ...)
## Themen:   fertige Merkmal-Kombinationen für den Filter ("Naturgarten" = heimisch + insektenfreundlich)
##
## Filtern mit mehreren Merkmalen: Alle gewählten Merkmale müssen passen (UND).

enum Art { GEMUESE, KRAEUTER, BLUMEN, STRAEUCHER, BAEUME }

const ART_TEXT: Array[String] = ["Gemüse", "Kräuter", "Blumen", "Sträucher", "Bäume"]
const ART_FARBE: Array[Color] = [Color("#e0873a"), Color("#59be64"), Color("#e45fa0"), Color("#8f7cf5"), Color("#3f9a5a")]

# --- Merkmale ---

const INSEKTEN: String = "insekten"
const SCHMETTERLINGE: String = "schmetterlinge"
const VOEGEL: String = "voegel"
const IGEL: String = "igel"
const FLEDERMAEUSE: String = "fledermaeuse"
const NUETZLINGE: String = "nuetzlinge"
const HEIMISCH: String = "heimisch"
const UNGEFUELLT: String = "ungefuellt"
const BIENENWEIDE: String = "bienenweide"
const TROCKEN: String = "trocken"
const PFLEGELEICHT: String = "pflegeleicht"

## Reihenfolge = Reihenfolge im Filter und im Steckbrief.
## gruppe: "Tiere", "Herkunft" oder "Pflege"
const MERKMALE: Array[Dictionary] = [
	{"id": INSEKTEN, "text": "Insektenfreundlich", "kurz": "Insekten", "gruppe": "Tiere", "farbe": Color("#d9a531"),
		"info": "Nahrung und Lebensraum für Bienen, Schwebfliegen, Käfer und andere Insekten."},
	{"id": BIENENWEIDE, "text": "Bienenweide", "kurz": "Bienen", "gruppe": "Tiere", "farbe": Color("#f0b526"),
		"info": "Besonders viel Nektar und Pollen für Honig- und Wildbienen (Trachtpflanze)."},
	{"id": SCHMETTERLINGE, "text": "Schmetterlingsfreundlich", "kurz": "Falter", "gruppe": "Tiere", "farbe": Color("#c070e0"),
		"info": "Nektar für Falter oder Futter für ihre Raupen."},
	{"id": VOEGEL, "text": "Vogelfreundlich", "kurz": "Vögel", "gruppe": "Tiere", "farbe": Color("#4f9fd8"),
		"info": "Nistplätze, Beeren im Herbst oder Samen im Winter."},
	{"id": IGEL, "text": "Igelfreundlich", "kurz": "Igel", "gruppe": "Tiere", "farbe": Color("#a7825a"),
		"info": "Dichter Unterschlupf am Boden und viele Bodeninsekten als Futter."},
	{"id": FLEDERMAEUSE, "text": "Fledermausfreundlich", "kurz": "Fledermäuse", "gruppe": "Tiere", "farbe": Color("#7d7fd6"),
		"info": "Blüht oder duftet abends und lockt Nachtfalter an, die Beute der Fledermäuse."},
	{"id": NUETZLINGE, "text": "Nützlingsfördernd", "kurz": "Nützlinge", "gruppe": "Tiere", "farbe": Color("#e0604a"),
		"info": "Lockt Marienkäfer, Florfliegen, Schlupfwespen und Schwebfliegen an, die Schädlinge fressen."},
	{"id": HEIMISCH, "text": "Heimisch", "kurz": "Heimisch", "gruppe": "Herkunft", "farbe": Color("#4caf6a"),
		"info": "Wildpflanze aus Mitteleuropa, an die heimische Tierwelt angepasst."},
	{"id": UNGEFUELLT, "text": "Ungefüllte Blüten", "kurz": "Ungefüllt", "gruppe": "Herkunft", "farbe": Color("#e48ab8"),
		"info": "Staubblätter sind nicht zu Blütenblättern umgezüchtet: Pollen und Nektar bleiben erreichbar."},
	{"id": TROCKEN, "text": "Trockenheitsverträglich", "kurz": "Trocken", "gruppe": "Pflege", "farbe": Color("#d1945a"),
		"info": "Kommt ohne Gießen mit Hitze und Trockenheit zurecht, gut für Kiesbeete."},
	{"id": PFLEGELEICHT, "text": "Pflegeleicht", "kurz": "Pflegeleicht", "gruppe": "Pflege", "farbe": Color("#58b9a8"),
		"info": "Muss selten geschnitten, gedüngt oder gegossen werden."},
]

## Wer eines dieser Merkmale hat, zählt auch als insektenfreundlich.
const INSEKTEN_UNTERMERKMALE: Array[String] = [INSEKTEN, BIENENWEIDE, SCHMETTERLINGE, NUETZLINGE]

## Themen-Vorschläge: setzen im Filter eine passende Merkmal-Kombination.
const THEMEN: Array[Dictionary] = [
	{"text": "Naturgarten", "merkmale": [HEIMISCH, INSEKTEN],
		"info": "Heimische Wildpflanzen, die Insekten Nahrung bieten."},
	{"text": "Wildbienengarten", "merkmale": [BIENENWEIDE, UNGEFUELLT],
		"info": "Viel Nektar und Pollen in offenen Blüten."},
	{"text": "Schmetterlingsgarten", "merkmale": [SCHMETTERLINGE],
		"info": "Nektarpflanzen für Falter und Futter für Raupen."},
	{"text": "Vogelgarten", "merkmale": [VOEGEL],
		"info": "Beeren, Samen und Nistplätze."},
	{"text": "Igelgarten", "merkmale": [IGEL],
		"info": "Unterschlupf und Futter am Boden."},
	{"text": "Nachtgarten (Fledermäuse)", "merkmale": [FLEDERMAEUSE],
		"info": "Abends blühend und duftend."},
	{"text": "Nützlingsgarten", "merkmale": [NUETZLINGE],
		"info": "Natürliche Schädlingsbekämpfung."},
	{"text": "Pflegeleicht & trocken", "merkmale": [PFLEGELEICHT, TROCKEN],
		"info": "Wenig Arbeit, kaum gießen."},
]


static func art_text(art: int) -> String:
	return ART_TEXT[clampi(art, 0, ART_TEXT.size() - 1)]


static func art_farbe(art: int) -> Color:
	return ART_FARBE[clampi(art, 0, ART_FARBE.size() - 1)]


## Gehölze werden größer gezeichnet und brauchen keine Keimraten-Reserve.
static func ist_gehoelz(art: int) -> bool:
	return art == Art.STRAEUCHER or art == Art.BAEUME


static func merkmal(merkmal_id: String) -> Dictionary:
	for m: Dictionary in MERKMALE:
		if String(m["id"]) == merkmal_id:
			return m
	return {}


static func merkmal_text(merkmal_id: String, kurz: bool = false) -> String:
	var m: Dictionary = merkmal(merkmal_id)
	if m.is_empty():
		return merkmal_id
	return String(m["kurz"] if kurz else m["text"])


static func merkmal_farbe(merkmal_id: String) -> Color:
	var m: Dictionary = merkmal(merkmal_id)
	return m.get("farbe", Color("#888888")) as Color


static func alle_ids() -> Array[String]:
	var ids: Array[String] = []
	for m: Dictionary in MERKMALE:
		ids.append(String(m["id"]))
	return ids


## Hat die Liste das Merkmal? "Insektenfreundlich" gilt auch über Bienenweide, Falter und Nützlinge.
static func hat(merkmale: Array[String], merkmal_id: String) -> bool:
	if merkmal_id == INSEKTEN:
		for unter: String in INSEKTEN_UNTERMERKMALE:
			if merkmale.has(unter):
				return true
		return false
	return merkmale.has(merkmal_id)


## Alle Merkmale einer Liste, sortiert wie MERKMALE; "Insekten" wird ergänzt, wenn es abgeleitet gilt.
static func sortiert_mit_abgeleiteten(merkmale: Array[String]) -> Array[String]:
	var ergebnis: Array[String] = []
	for m: Dictionary in MERKMALE:
		var m_id: String = String(m["id"])
		if hat(merkmale, m_id):
			ergebnis.append(m_id)
	return ergebnis


## "bienenweide heimisch" -> ["bienenweide", "heimisch"] (unbekannte IDs werden gemeldet und übersprungen).
static func aus_text(text: String) -> Array[String]:
	var ergebnis: Array[String] = []
	var bekannt: Array[String] = alle_ids()
	for teil: String in text.split(" ", false):
		if bekannt.has(teil):
			ergebnis.append(teil)
		else:
			Loggie.warn("Unbekanntes Pflanzen-Merkmal: ", teil)
	return ergebnis
