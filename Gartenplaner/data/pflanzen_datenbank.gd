class_name PflanzenDatenbank
extends Resource
## Die einzige Quelle für Pflanzen und ihre Beziehungen (Single Source of Truth).
##
## eintraege:   alle Pflanzen
## beziehungen: jede Beziehung zwischen zwei Pflanzen genau einmal (gilt in beide Richtungen)

## Version 1: alte Datei mit Freitext-Feldern und Nachbarlisten pro Pflanze.
## Version 2: strukturierte Felder und zentrale Beziehungen.
## Version 3: Feld "mehrjaehrig", 60 Standard-Pflanzen und Korrekturen.
## Version 4: Wuchshöhe, Wuchsbreite, Wurzelbereich und Keimrate statt eines festen Pflanzabstands.
const AKTUELLE_VERSION: int = 4

@export var version: int = 1
@export var eintraege: Array[PflanzeEintrag] = []
@export var beziehungen: Array[PflanzenBeziehung] = []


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
