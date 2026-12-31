class_name GartenObjektFactory
extends RefCounted

const TYP_HUETTE: String = "huette"
const TYP_TERRASSE: String = "terrasse"
const TYP_MAUER: String = "mauer"
const TYP_STEINPLATTE: String = "steinplatte"
const TYP_STEIN: String = "stein"
const TYP_GRUENFLAECHE: String = "gruenflaeche"
const TYP_PFLANZBEET: String = "pflanzbeet"
## Möbel, Spielgeräte, Tierhilfen ... aus dem Deko-Katalog der Datenbank (obj["deko_id"]).
const TYP_DEKO: String = "deko"

const WERKZEUG_AUSWAHL: String = "auswahl"
const WERKZEUG_PFLANZEN: String = "pflanzen"

const ALLE_OBJEKT_TYPEN: Array[String] = [
	TYP_GRUENFLAECHE,
	TYP_PFLANZBEET,
	TYP_TERRASSE,
	TYP_HUETTE,
	TYP_MAUER,
	TYP_STEINPLATTE,
	TYP_STEIN,
]


## Gesperrte Objekte lassen sich nicht mit der Maus/dem Finger verschieben oder in der Größe ändern –
## Ziehen auf ihnen verschiebt die Ansicht. Rasen ist ohne eigene Angabe gesperrt, weil er meist
## als Untergrund unter allem liegt und sonst aus Versehen mitwandert.
## Gespeichert als "gesperrt" im Objekt; fehlt der Schlüssel (alte Pläne), gilt die Vorgabe je Typ.
static func ist_gesperrt(obj: Dictionary) -> bool:
	return bool(obj.get("gesperrt", String(obj.get("typ", "")) == TYP_GRUENFLAECHE))


## Objekte, deren Form man frei ändern kann (Ecken ziehen, siehe GartenGeometrie "form").
static func kann_form(typ: String) -> bool:
	return typ == TYP_PFLANZBEET or typ == TYP_GRUENFLAECHE or typ == TYP_HUETTE or typ == TYP_TERRASSE


## Flächen, die man öffnen und bepflanzen kann (Beete und Rasen).
static func ist_bepflanzbar(typ: String) -> bool:
	return typ == TYP_PFLANZBEET or typ == TYP_GRUENFLAECHE


static func typ_label(typ: String) -> String:
	match typ:
		TYP_DEKO:
			return "Deko-Objekt"
		TYP_HUETTE:
			return "Hütte / Gebäude"
		TYP_TERRASSE:
			return "Terrasse"
		TYP_MAUER:
			return "Mauer"
		TYP_STEINPLATTE:
			return "Steinplatte"
		TYP_STEIN:
			return "Stein"
		TYP_GRUENFLAECHE:
			return "Grünfläche"
		TYP_PFLANZBEET:
			return "Pflanzbeet"
		_:
			return "Objekt"


static func typ_kurzname(typ: String) -> String:
	match typ:
		TYP_DEKO:
			return "Deko"
		TYP_HUETTE:
			return "Hütte"
		TYP_TERRASSE:
			return "Terrasse"
		TYP_MAUER:
			return "Mauer"
		TYP_STEINPLATTE:
			return "Platte"
		TYP_STEIN:
			return "Stein"
		TYP_GRUENFLAECHE:
			return "Grünfläche"
		TYP_PFLANZBEET:
			return "Beet"
		_:
			return "Objekt"


static func typ_kategorie(typ: String) -> String:
	match typ:
		TYP_GRUENFLAECHE:
			return "Natur"
		TYP_PFLANZBEET:
			return "Pflanzen"
		TYP_DEKO:
			return "Deko"
		_:
			return "Bau & Stein"


static func standard_farbe(typ: String) -> Color:
	match typ:
		TYP_HUETTE:
			return Color("#8c5e3c")
		TYP_TERRASSE:
			return Color("#b38452")
		TYP_MAUER:
			return Color("#8c9298")
		TYP_STEINPLATTE:
			return Color("#a7adb3")
		TYP_STEIN:
			return Color("#7f878f")
		TYP_GRUENFLAECHE:
			return Color("#4e8a45")
		TYP_PFLANZBEET:
			return Color("#5c402c")
		_:
			return Color("#7a8590")


static func standard_groesse(typ: String) -> Vector2:
	match typ:
		TYP_HUETTE:
			return Vector2(240.0, 180.0)
		TYP_TERRASSE:
			return Vector2(320.0, 200.0)
		TYP_MAUER:
			return Vector2(260.0, 25.0)
		TYP_STEINPLATTE:
			return Vector2(50.0, 50.0)
		TYP_STEIN:
			return Vector2(35.0, 28.0)
		TYP_GRUENFLAECHE:
			return Vector2(300.0, 220.0)
		TYP_PFLANZBEET:
			return Vector2(200.0, 100.0)
		_:
			return Vector2(100.0, 100.0)


static func standard_stil(typ: String) -> String:
	match typ:
		TYP_PFLANZBEET:
			return "hochbeet"
		TYP_GRUENFLAECHE:
			return "rasen"
		TYP_TERRASSE:
			return "holz"
		_:
			return "standard"


## Dicke des Beet-Rahmens in cm (Holzrahmen beim Hochbeet, schmaler Erdrand beim Bodenbeet).
## Rasenflächen haben keinen Rand.
static func beet_rahmen_cm(beet: Dictionary) -> float:
	if String(beet.get("typ", "")) == TYP_GRUENFLAECHE:
		return 0.0
	var gr: Vector2 = beet.get("groesse", Vector2(200.0, 100.0)) as Vector2
	var max_rahmen: float = minf(gr.x, gr.y) * 0.14
	if String(beet.get("stil", "hochbeet")) == "hochbeet":
		return minf(7.0, max_rahmen)
	return minf(3.0, max_rahmen)


static func erstelle_objekt(
	typ: String,
	pos: Vector2,
	groesse: Vector2 = Vector2.ZERO,
	objekt_name: String = ""
) -> Dictionary:
	var ziel_groesse: Vector2 = groesse
	if ziel_groesse.x < 5.0 or ziel_groesse.y < 5.0:
		ziel_groesse = standard_groesse(typ)
	var final_name: String = objekt_name
	if final_name.is_empty():
		final_name = typ_kurzname(typ)
	var obj: Dictionary = {
		"id": GartenDatenbankService.generiere_id(typ),
		"typ": typ,
		"name": final_name,
		"pos": pos,
		"groesse": ziel_groesse,
		"rotation_deg": 0.0,
		"farbe": standard_farbe(typ),
		"stil": standard_stil(typ),
		"pflanzen": [],
	}
	return obj


## Deko-Objekt aus dem Katalog. Größe, Farbe und Stil werden ins Objekt kopiert,
## damit der Garten auch ohne den Katalogeintrag richtig gezeichnet wird.
static func erstelle_deko(eintrag: DekoEintrag, pos: Vector2, groesse: Vector2 = Vector2.ZERO) -> Dictionary:
	var ziel_groesse: Vector2 = groesse
	if ziel_groesse.x < 5.0 or ziel_groesse.y < 5.0:
		ziel_groesse = Vector2(eintrag.breite_cm, eintrag.tiefe_cm)
	var obj: Dictionary = erstelle_objekt(TYP_DEKO, pos, ziel_groesse, eintrag.deko_name)
	obj["deko_id"] = eintrag.id
	obj["farbe"] = eintrag.farbe
	obj["stil"] = eintrag.stil
	return obj


static func kopiere_objekt(quelle: Dictionary, versatz: Vector2 = Vector2(20.0, 20.0)) -> Dictionary:
	var neu: Dictionary = quelle.duplicate(true)
	neu["id"] = GartenDatenbankService.generiere_id(String(quelle.get("typ", "obj")))
	neu["pos"] = (quelle.get("pos", Vector2.ZERO) as Vector2) + versatz
	neu["name"] = String(quelle.get("name", "Objekt")) + " (Kopie)"
	var alte_pflanzen: Array = quelle.get("pflanzen", [])
	var neue_pflanzen: Array = []
	for p: Variant in alte_pflanzen:
		if p is Dictionary:
			var p_kopie: Dictionary = (p as Dictionary).duplicate(true)
			p_kopie["instanz_id"] = GartenDatenbankService.generiere_id("inst")
			neue_pflanzen.append(p_kopie)
	neu["pflanzen"] = neue_pflanzen
	return neu


static func erstelle_beispiel_plan() -> GartenPlan:
	var plan: GartenPlan = GartenPlan.new()
	plan.plan_name = "Mein erster Garten"
	plan.breite_cm = 800.0
	plan.laenge_cm = 600.0

	var rasen_links: Dictionary = erstelle_objekt(TYP_GRUENFLAECHE, Vector2(20.0, 20.0), Vector2(760.0, 560.0), "Rasenfläche")
	plan.objekte.append(rasen_links)

	var terrasse: Dictionary = erstelle_objekt(TYP_TERRASSE, Vector2(30.0, 30.0), Vector2(340.0, 210.0), "Holzterrasse")
	plan.objekte.append(terrasse)

	var huette: Dictionary = erstelle_objekt(TYP_HUETTE, Vector2(530.0, 30.0), Vector2(230.0, 175.0), "Gartenhütte")
	plan.objekte.append(huette)

	var mauer_nord: Dictionary = erstelle_objekt(TYP_MAUER, Vector2(30.0, 545.0), Vector2(440.0, 26.0), "Natursteinmauer")
	plan.objekte.append(mauer_nord)

	var mauer_ost: Dictionary = erstelle_objekt(TYP_MAUER, Vector2(745.0, 240.0), Vector2(26.0, 260.0), "Seitenmauer")
	plan.objekte.append(mauer_ost)

	# Steinplatten-Weg von Terrasse zu Hütte & Beeten
	var weg_punkte: Array[Vector2] = [
		Vector2(385.0, 100.0),
		Vector2(450.0, 100.0),
		Vector2(385.0, 165.0),
		Vector2(385.0, 230.0),
		Vector2(385.0, 295.0),
		Vector2(385.0, 360.0),
	]
	for i: int in range(weg_punkte.size()):
		plan.objekte.append(erstelle_objekt(TYP_STEINPLATTE, weg_punkte[i], Vector2(50.0, 50.0), "Wegplatte %d" % (i + 1)))

	# Dekorative Natursteine
	plan.objekte.append(erstelle_objekt(TYP_STEIN, Vector2(475.0, 460.0), Vector2(48.0, 36.0), "Findling"))
	plan.objekte.append(erstelle_objekt(TYP_STEIN, Vector2(528.0, 488.0), Vector2(34.0, 26.0), "Zierstein"))
	plan.objekte.append(erstelle_objekt(TYP_STEIN, Vector2(482.0, 506.0), Vector2(28.0, 24.0), "Kieselstein"))

	# Hochbeet 1 (Tomaten & Basilikum)
	var beet1: Dictionary = erstelle_objekt(TYP_PFLANZBEET, Vector2(60.0, 310.0), Vector2(260.0, 120.0), "Tomaten-Hochbeet")
	beet1["stil"] = "hochbeet"
	var p1: Array = [
		{"instanz_id": "demo_1", "pflanze_id": "tomate", "pos": Vector2(45.0, 45.0), "notiz": "Sonnige Ecke"},
		{"instanz_id": "demo_2", "pflanze_id": "tomate", "pos": Vector2(130.0, 45.0), "notiz": ""},
		{"instanz_id": "demo_3", "pflanze_id": "tomate", "pos": Vector2(215.0, 45.0), "notiz": ""},
		{"instanz_id": "demo_4", "pflanze_id": "basilikum", "pos": Vector2(85.0, 88.0), "notiz": "Guter Nachbar"},
		{"instanz_id": "demo_5", "pflanze_id": "basilikum", "pos": Vector2(175.0, 88.0), "notiz": ""},
	]
	beet1["pflanzen"] = p1
	plan.objekte.append(beet1)

	# Bodenbeet 2 (Gemüse-Mischkultur)
	var beet2: Dictionary = erstelle_objekt(TYP_PFLANZBEET, Vector2(465.0, 285.0), Vector2(230.0, 130.0), "Gemüsebeet")
	beet2["stil"] = "bodenbeet"
	var p2: Array = [
		{"instanz_id": "demo_6", "pflanze_id": "salat", "pos": Vector2(42.0, 38.0), "notiz": ""},
		{"instanz_id": "demo_7", "pflanze_id": "salat", "pos": Vector2(105.0, 38.0), "notiz": ""},
		{"instanz_id": "demo_8", "pflanze_id": "radieschen", "pos": Vector2(172.0, 38.0), "notiz": "Schnellkeimer"},
		{"instanz_id": "demo_9", "pflanze_id": "karotte", "pos": Vector2(52.0, 92.0), "notiz": ""},
		{"instanz_id": "demo_10", "pflanze_id": "karotte", "pos": Vector2(115.0, 92.0), "notiz": ""},
		{"instanz_id": "demo_11", "pflanze_id": "erdbeere", "pos": Vector2(182.0, 92.0), "notiz": "Süßer Rand"},
	]
	beet2["pflanzen"] = p2
	plan.objekte.append(beet2)

	return plan
