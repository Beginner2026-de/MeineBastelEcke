class_name GartenVerlauf
extends RefCounted
## Rückgängig / Wiederholen für den Gartenplan.
## Merkt sich ganze Stände des Plans (Name, Maße, alle Objekte samt Pflanzen) als tiefe Kopien.
## Der Controller ruft merke() nach jeder abgeschlossenen Änderung auf; nur wenn sich wirklich
## etwas geändert hat, entsteht ein neuer Schritt. So braucht keine Aktion eigenen Rückgängig-Code.

## So viele Schritte kann man zurückgehen (ältere werden verworfen).
const MAX_SCHRITTE: int = 60

var _aktuell: Dictionary = {}
var _zurueck: Array[Dictionary] = []
var _vor: Array[Dictionary] = []


## Neuer oder geladener Plan: Verlauf leeren, aktueller Stand ist der Ausgangspunkt.
func zuruecksetzen(plan: GartenPlan) -> void:
	_aktuell = _stand(plan)
	_zurueck.clear()
	_vor.clear()


## Nach einer Änderung aufrufen. Gibt true zurück, wenn ein neuer Schritt entstanden ist.
func merke(plan: GartenPlan) -> bool:
	var neu: Dictionary = _stand(plan)
	if neu == _aktuell:
		return false
	_zurueck.append(_aktuell)
	if _zurueck.size() > MAX_SCHRITTE:
		_zurueck.pop_front()
	_vor.clear()
	_aktuell = neu
	return true


func kann_rueckgaengig() -> bool:
	return not _zurueck.is_empty()


func kann_wiederholen() -> bool:
	return not _vor.is_empty()


## Setzt den Plan auf den vorigen Stand. Vorher merke() aufrufen, damit nichts verloren geht.
func rueckgaengig(plan: GartenPlan) -> bool:
	if _zurueck.is_empty():
		return false
	_vor.append(_aktuell)
	_aktuell = _zurueck.pop_back()
	_wende_an(plan, _aktuell)
	return true


func wiederholen(plan: GartenPlan) -> bool:
	if _vor.is_empty():
		return false
	_zurueck.append(_aktuell)
	_aktuell = _vor.pop_back()
	_wende_an(plan, _aktuell)
	return true


static func _stand(plan: GartenPlan) -> Dictionary:
	return {
		"name": plan.plan_name,
		"breite": plan.breite_cm,
		"laenge": plan.laenge_cm,
		"objekte": plan.objekte.duplicate(true),
	}


## Kopie zurückschreiben – der Plan behält dieselbe Ressource, nur der Inhalt wechselt.
static func _wende_an(plan: GartenPlan, stand: Dictionary) -> void:
	plan.plan_name = String(stand["name"])
	plan.breite_cm = float(stand["breite"])
	plan.laenge_cm = float(stand["laenge"])
	plan.objekte.assign((stand["objekte"] as Array).duplicate(true))
