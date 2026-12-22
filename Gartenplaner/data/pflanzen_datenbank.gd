class_name PflanzenDatenbank
extends Resource
## Die einzige Quelle für Pflanzen, ihre Beziehungen und den Deko-Katalog (Single Source of Truth).
##
## eintraege:      alle Pflanzen
## beziehungen:    jede Beziehung zwischen zwei Pflanzen genau einmal (gilt in beide Richtungen)
## deko_eintraege: Katalog der Deko-Objekte (Stühle, Grill, Sandkasten, Insektenhotel, ...)

## Version 1: alte Datei mit Freitext-Feldern und Nachbarlisten pro Pflanze.
## Version 2: strukturierte Felder und zentrale Beziehungen.
## Version 3: Feld "mehrjaehrig", 60 Standard-Pflanzen und Korrekturen.
## Version 4: Wuchshöhe, Wuchsbreite, Wurzelbereich und Keimrate statt eines festen Pflanzabstands.
## Version 5: Art (Gemüse, Kräuter, Blumen, Sträucher, Bäume), Merkmale, Blütezeit,
##            viele neue Pflanzen und der Deko-Katalog.
## Version 6: weitere Beziehungen.
## Version 7: Winterhärte (winterhaerte_c) für den Standort-Filter.
## Version 8: gut 100 Pflanzen aus aller Welt (PflanzenKatalog.NEU_IN_V8) und ihre Beziehungen.
## Version 9: fehlende Beziehungen (Lauch ↔ Hülsenfrüchte, Meerrettich) nach Prüfung aller Paare.
## Version 10: Invasivität (eigene Kategorie, PflanzenInvasiv) für alle Standardpflanzen.
const AKTUELLE_VERSION: int = 10

@export var version: int = 1
@export var eintraege: Array[PflanzeEintrag] = []
@export var beziehungen: Array[PflanzenBeziehung] = []
@export var deko_eintraege: Array[DekoEintrag] = []


# --- Pflanzen ---

func finde_nach_id(pflanze_id: String) -> PflanzeEintrag:
	for eintrag: PflanzeEintrag in eintraege:
		if eintrag != null and eintrag.id == pflanze_id:
			return eintrag
	return null


func aktualisiere_oder_hinzufuegen(eintrag: PflanzeEintrag) -> void:
	for i: int in range(eintraege.size()):
		if eintraege[i] != null and eintraege[i].id == eintrag.id:
			eintraege[i] = eintrag
			return
	eintraege.append(eintrag)


## Entfernt die Pflanze und alle ihre Beziehungen.
func entferne_nach_id(pflanze_id: String) -> bool:
	for i: int in range(eintraege.size()):
		if eintraege[i] != null and eintraege[i].id == pflanze_id:
			eintraege.remove_at(i)
			for b: PflanzenBeziehung in beziehungen_von(pflanze_id):
				beziehungen.erase(b)
			return true
	return false


## Pflanzen alphabetisch nach Namen (für Listen in der Oberfläche).
func sortierte_eintraege() -> Array[PflanzeEintrag]:
	var liste: Array[PflanzeEintrag] = eintraege.duplicate()
	liste.sort_custom(_nach_name)
	return liste


static func _nach_name(x: PflanzeEintrag, y: PflanzeEintrag) -> bool:
	return x.pflanzen_name.naturalnocasecmp_to(y.pflanzen_name) < 0


# --- Beziehungen ---

## Die Beziehung zwischen zwei Pflanzen oder null, wenn keine eingetragen ist.
func beziehung(id_1: String, id_2: String) -> PflanzenBeziehung:
	for b: PflanzenBeziehung in beziehungen:
		if b != null and b.verbindet(id_1, id_2):
			return b
	return null


func beziehungen_von(pflanze_id: String) -> Array[PflanzenBeziehung]:
	var liste: Array[PflanzenBeziehung] = []
	for b: PflanzenBeziehung in beziehungen:
		if b != null and b.betrifft(pflanze_id):
			liste.append(b)
	return liste


## Legt eine Beziehung an oder ändert sie. Beide Pflanzen müssen in der Datenbank stehen.
func setze_beziehung(id_1: String, id_2: String, art: PflanzenBeziehung.Art, grund: String) -> bool:
	if id_1 == id_2 or finde_nach_id(id_1) == null or finde_nach_id(id_2) == null:
		Loggie.warn("Beziehung abgelehnt, Pflanze fehlt in der Datenbank: ", id_1, " – ", id_2)
		return false
	var vorhanden: PflanzenBeziehung = beziehung(id_1, id_2)
	if vorhanden != null:
		vorhanden.art = art
		vorhanden.grund = grund
	else:
		beziehungen.append(PflanzenBeziehung.erstelle(id_1, id_2, art, grund))
	return true


func entferne_beziehung(id_1: String, id_2: String) -> bool:
	var b: PflanzenBeziehung = beziehung(id_1, id_2)
	if b == null:
		return false
	beziehungen.erase(b)
	return true


## Gibt der Pflanze "nach_id" dieselben Beziehungen wie "von_id" (z. B. beim Duplizieren).
func kopiere_beziehungen(von_id: String, nach_id: String) -> void:
	for b: PflanzenBeziehung in beziehungen_von(von_id):
		var partner: String = b.partner_von(von_id)
		if partner != nach_id:
			setze_beziehung(nach_id, partner, b.art, b.grund)


# --- Deko-Katalog ---

func finde_deko(deko_id: String) -> DekoEintrag:
	for d: DekoEintrag in deko_eintraege:
		if d != null and d.id == deko_id:
			return d
	return null


func aktualisiere_oder_hinzufuegen_deko(eintrag: DekoEintrag) -> void:
	for i: int in range(deko_eintraege.size()):
		if deko_eintraege[i] != null and deko_eintraege[i].id == eintrag.id:
			deko_eintraege[i] = eintrag
			return
	deko_eintraege.append(eintrag)


func entferne_deko(deko_id: String) -> bool:
	for i: int in range(deko_eintraege.size()):
		if deko_eintraege[i] != null and deko_eintraege[i].id == deko_id:
			deko_eintraege.remove_at(i)
			return true
	return false


## Nach Kategorie, innerhalb alphabetisch.
func sortierte_deko() -> Array[DekoEintrag]:
	var liste: Array[DekoEintrag] = []
	for d: DekoEintrag in deko_eintraege:
		if d != null:
			liste.append(d)
	liste.sort_custom(_deko_reihenfolge)
	return liste


static func _deko_reihenfolge(x: DekoEintrag, y: DekoEintrag) -> bool:
	if x.kategorie != y.kategorie:
		return x.kategorie < y.kategorie
	return x.deko_name.naturalnocasecmp_to(y.deko_name) < 0
