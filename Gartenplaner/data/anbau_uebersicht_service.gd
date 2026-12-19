class_name AnbauUebersichtService
extends RefCounted
## Rechnet für die Anbau-Übersicht: welche Pflanzen im Plan stehen, wie viele man vorziehen
## bzw. säen sollte und was in einem Monat zu tun ist.

## Zusätzliche Pflanzen als Reserve, falls Jungpflanzen eingehen oder Schnecken zuschlagen.
## Gekaufte Pflanzen (Keimrate 100 %, z. B. Bäume und Sträucher) bekommen keine Reserve.
const RESERVE: int = 1


## Eine Zeile pro Pflanzensorte im Plan, sortiert nach dem ersten Arbeitsschritt im Jahr:
##   "eintrag":        PflanzeEintrag
##   "anzahl":         wie oft die Pflanze in allen Beeten steht
##   "beete":          PackedStringArray mit den Namen der Beete
##   "vorziehen":      true, wenn sie vorgezogen wird (sonst direkt ins Beet)
##   "anzahl_anbau":   so viele vorziehen bzw. säen (Keimrate + Reserve eingerechnet)
## Pflanzen, die nicht (mehr) in der Datenbank stehen, landen in "unbekannt" (Anzahl je ID).
static func sammle(plan: GartenPlan, datenbank: PflanzenDatenbank) -> Dictionary:
	var zeilen_nach_id: Dictionary = {}
	var unbekannt: Dictionary = {}
	if plan != null and datenbank != null:
		for obj: Dictionary in plan.objekte:
			if not GartenObjektFactory.ist_bepflanzbar(String(obj.get("typ", ""))):
				continue
			var beet_name: String = String(obj.get("name", "Beet"))
			for item: Variant in obj.get("pflanzen", []):
				if not (item is Dictionary):
					continue
				var pflanze_id: String = String((item as Dictionary).get("pflanze_id", ""))
				var eintrag: PflanzeEintrag = datenbank.finde_nach_id(pflanze_id)
				if eintrag == null:
					unbekannt[pflanze_id] = int(unbekannt.get(pflanze_id, 0)) + 1
					continue
				if not zeilen_nach_id.has(pflanze_id):
					zeilen_nach_id[pflanze_id] = {"eintrag": eintrag, "anzahl": 0, "beete": PackedStringArray()}
				var zeile: Dictionary = zeilen_nach_id[pflanze_id]
				zeile["anzahl"] = int(zeile["anzahl"]) + 1
				var beete: PackedStringArray = zeile["beete"]
				if not beete.has(beet_name):
					beete.append(beet_name)
					zeile["beete"] = beete

	var zeilen: Array[Dictionary] = []
	for zeile: Variant in zeilen_nach_id.values():
		var z: Dictionary = zeile as Dictionary
		var eintrag: PflanzeEintrag = z["eintrag"]
		z["vorziehen"] = not eintrag.vorzucht_monate.is_empty()
		z["anzahl_anbau"] = anbau_anzahl(int(z["anzahl"]), eintrag.keimrate)
		zeilen.append(z)
	zeilen.sort_custom(_nach_start)
	return {"zeilen": zeilen, "unbekannt": unbekannt}


## Wie viele Samen bzw. Jungpflanzen man braucht, damit am Ende "geplant" Pflanzen im Beet stehen.
static func anbau_anzahl(geplant: int, keimrate: float) -> int:
	if geplant <= 0:
		return 0
	return ceili(float(geplant) / clampf(keimrate, 0.05, 1.0) - 0.0001) + reserve(keimrate)


static func reserve(keimrate: float) -> int:
	return 0 if keimrate >= 0.999 else RESERVE


## Was im Monat (1–12) los ist: {"vorziehen": [...], "aussaat": [...], "ernte": [...], "bluete": [...]} mit Zeilen aus sammle().
static func aufgaben_im_monat(zeilen: Array[Dictionary], monat: int) -> Dictionary:
	var aufgaben: Dictionary = {"vorziehen": [], "aussaat": [], "ernte": [], "bluete": []}
	for z: Dictionary in zeilen:
		var e: PflanzeEintrag = z["eintrag"]
		if monat in e.vorzucht_monate:
			(aufgaben["vorziehen"] as Array).append(z)
		if monat in e.aussaat_monate:
			(aufgaben["aussaat"] as Array).append(z)
		if monat in e.ernte_monate:
			(aufgaben["ernte"] as Array).append(z)
		if monat in e.bluete_monate:
			(aufgaben["bluete"] as Array).append(z)
	return aufgaben


## Erster Monat im Jahr, in dem etwas zu tun ist (Vorzucht vor Aussaat). Ohne Daten: 13.
static func erster_monat(e: PflanzeEintrag) -> int:
	var monate: Array[int] = e.vorzucht_monate if not e.vorzucht_monate.is_empty() else e.aussaat_monate
	if monate.is_empty():
		return 13
	return _start_eines_bereichs(monate)


## Bei Bereichen über den Jahreswechsel (z. B. Okt–Mär) zählt der Anfang des Bereichs, nicht Januar.
static func _start_eines_bereichs(monate: Array[int]) -> int:
	var sortiert: Array[int] = monate.duplicate()
	sortiert.sort()
	if sortiert.size() < 12 and sortiert[0] == 1 and sortiert[-1] == 12:
		for i: int in range(sortiert.size() - 1, 0, -1):
			if sortiert[i - 1] != sortiert[i] - 1:
				return sortiert[i]
	return sortiert[0]


static func _nach_start(x: Dictionary, y: Dictionary) -> bool:
	var ex: PflanzeEintrag = x["eintrag"]
	var ey: PflanzeEintrag = y["eintrag"]
	var mx: int = erster_monat(ex)
	var my: int = erster_monat(ey)
	if mx != my:
		return mx < my
	return ex.pflanzen_name.naturalnocasecmp_to(ey.pflanzen_name) < 0


## Heutiges Datum als Position im Jahr: 0.0 = 1. Januar, 12.0 = Jahresende (in Monaten).
static func heute_als_monat() -> float:
	var datum: Dictionary = Time.get_date_dict_from_system()
	var monat: int = int(datum["month"])
	var tag: int = int(datum["day"])
	return float(monat - 1) + float(tag - 1) / float(tage_im_monat(monat, int(datum["year"])))


static func tage_im_monat(monat: int, jahr: int) -> int:
	match monat:
		2:
			var schaltjahr: bool = (jahr % 4 == 0 and jahr % 100 != 0) or jahr % 400 == 0
			return 29 if schaltjahr else 28
		4, 6, 9, 11:
			return 30
	return 31
