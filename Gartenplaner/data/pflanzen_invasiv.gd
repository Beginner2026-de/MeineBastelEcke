class_name PflanzenInvasiv
extends RefCounted
## Invasivität der Standardpflanzen in Mitteleuropa (Deutschland, Österreich, Schweiz) – eine eigene
## Kategorie neben Art und Merkmalen.
##
## Invasiv heißt: eine gebietsfremde Art breitet sich in der freien Natur aus und verdrängt dort
## heimische Arten. Das ist etwas anderes als "wuchert im Beet" (Minze, Topinambur im Garten …).
## Grundlage: Listen des Bundesamts für Naturschutz (BfN, Deutschland), Info Flora (Schwarze Liste und
## Watch-Liste, Schweiz) und die EU-Liste invasiver Arten (Verordnung 1143/2014). Regional kann die
## Einstufung abweichen; heimische Arten sind nie invasiv.
##
## Neue Standardpflanzen: hier eintragen, wenn sie invasiv oder potenziell invasiv sind – alle anderen
## Standardpflanzen gelten automatisch als "nicht invasiv". Eigene Pflanzen des Nutzers bleiben
## "nicht bewertet", bis er sie im Datenbank-Dialog einstuft.

const QUELLE: String = "Einstufung für Mitteleuropa nach BfN (Deutschland) und Info Flora (Schweiz)."

## pflanze_id: [Stufe, Begründung]
const TABELLE: Dictionary = {
	# --- invasiv ---
	"sommerflieder": [PflanzeEintrag.Invasiv.JA,
		"Breitet sich über Samen auf Brachen, Bahndämmen und Kiesbänken aus. In der Schweiz auf der Schwarzen Liste, Verkauf seit 2024 verboten. Verblühtes vor der Samenreife abschneiden oder heimische Sträucher wählen."],
	"topinambur": [PflanzeEintrag.Invasiv.JA,
		"Verwildert aus Gärten und bildet an Bach- und Flussufern dichte Bestände (BfN: invasiv, Schweiz: Schwarze Liste). Knollen nicht in die Natur werfen, Wurzelsperre setzen."],
	"lupine": [PflanzeEintrag.Invasiv.JA,
		"Die Vielblättrige Lupine (Ursprung der Gartenlupinen) verdrängt auf Bergwiesen und Magerrasen seltene Arten (BfN: invasiv, Schweiz: Schwarze Liste). Samenstände abschneiden; heimische Alternative z. B. Wiesen-Salbei."],
	# --- potenziell invasiv ---
	"brombeere": [PflanzeEintrag.Invasiv.POTENZIELL,
		"Viele Gartensorten (z. B. 'Theodor Reimers') stammen von der Armenischen Brombeere ab, die Waldränder und Brachen überwuchert (Schweiz: Schwarze Liste). Vögel verbreiten die Samen."],
	"felsenbirne": [PflanzeEintrag.Invasiv.POTENZIELL,
		"Die Kupfer-Felsenbirne (Amelanchier lamarckii) verwildert in Heiden und lichten Wäldern Norddeutschlands (BfN: potenziell invasiv). Heimisch ist die Gewöhnliche Felsenbirne (A. ovalis)."],
	"heidelbeere": [PflanzeEintrag.Invasiv.POTENZIELL,
		"Kulturheidelbeeren (Amerikanische Heidelbeere) verwildern in Mooren und Heiden, z. B. in Niedersachsen (BfN: potenziell invasiv)."],
	"aronia": [PflanzeEintrag.Invasiv.POTENZIELL,
		"Verwildert über Vogelkot in Mooren und Heiden Nordeuropas; in Deutschland als potenziell invasiv beobachtet."],
	"herbstaster": [PflanzeEintrag.Invasiv.POTENZIELL,
		"Nordamerikanische Herbstastern verwildern an Ufern und auf Brachen; nah verwandte Arten (Neubelgische Aster) sind invasiv. Verblühtes abschneiden."],
	"goji": [PflanzeEintrag.Invasiv.POTENZIELL,
		"Der Bocksdorn verwildert über Ausläufer und Vögel und bildet an trockenen Hängen Dickichte."],
	"hanfpalme": [PflanzeEintrag.Invasiv.POTENZIELL,
		"In milden Lagen südlich der Alpen (Tessin) invasiv in Wäldern (Schweiz: Schwarze Liste). Nördlich der Alpen bisher kaum verwildert."],
}


static func stufe_fuer(pflanze_id: String) -> PflanzeEintrag.Invasiv:
	if TABELLE.has(pflanze_id):
		return (TABELLE[pflanze_id] as Array)[0] as PflanzeEintrag.Invasiv
	return PflanzeEintrag.Invasiv.NEIN


static func grund_fuer(pflanze_id: String) -> String:
	if TABELLE.has(pflanze_id):
		return String((TABELLE[pflanze_id] as Array)[1])
	return ""


## Trägt die Einstufung bei Standardpflanzen ein, die noch "nicht bewertet" sind (Nutzerwerte bleiben).
## standard_ids: Ids der Standardpflanzen; leer = alle Einträge der Datenbank gelten als Standard.
static func ergaenze(db: PflanzenDatenbank, standard_ids: Dictionary = {}) -> int:
	var anzahl: int = 0
	for e: PflanzeEintrag in db.eintraege:
		if e == null or e.invasiv != PflanzeEintrag.Invasiv.UNBEKANNT:
			continue
		if not standard_ids.is_empty() and not standard_ids.has(e.id):
			continue
		e.invasiv = stufe_fuer(e.id)
		e.invasiv_grund = grund_fuer(e.id)
		anzahl += 1
	return anzahl


static func text(stufe: int) -> String:
	return PflanzeEintrag.INVASIV_TEXT[clampi(stufe, 0, PflanzeEintrag.INVASIV_TEXT.size() - 1)]


## Ampelfarben: grün = nicht invasiv, orange = potenziell, rot = invasiv, grau = nicht bewertet
static func farbe(stufe: int) -> Color:
	match stufe:
		PflanzeEintrag.Invasiv.NEIN:
			return Color("#5aa469")
		PflanzeEintrag.Invasiv.POTENZIELL:
			return Color("#e0a030")
		PflanzeEintrag.Invasiv.JA:
			return Color("#d9534f")
	return Color("#8a8f98")
