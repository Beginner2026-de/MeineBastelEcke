class_name PflanzenDatenbank
extends Resource

@export var eintraege: Array[PflanzeEintrag] = []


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


func entferne_nach_id(pflanze_id: String) -> bool:
	for i: int in range(eintraege.size()):
		if eintraege[i] != null and eintraege[i].id == pflanze_id:
			eintraege.remove_at(i)
			return true
	return false
