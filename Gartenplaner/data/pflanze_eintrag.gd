class_name PflanzeEintrag
extends Resource

@export var id: String = ""
@export var pflanzen_name: String = ""
@export var bild_pfad: String = ""
@export var beschreibung: String = ""
@export var vorzucht_zeitpunkt: String = ""
@export var aussaat_zeitpunkt: String = ""
@export var ernte_zeitpunkt: String = ""
@export var farbe: Color = Color("#58b970")
@export var abstand_cm: float = 30.0


func duplizieren_mit_id(neue_id: String) -> PflanzeEintrag:
	var kopie: PflanzeEintrag = PflanzeEintrag.new()
	kopie.id = neue_id
	kopie.pflanzen_name = pflanzen_name
	kopie.bild_pfad = bild_pfad
	kopie.beschreibung = beschreibung
	kopie.vorzucht_zeitpunkt = vorzucht_zeitpunkt
	kopie.aussaat_zeitpunkt = aussaat_zeitpunkt
	kopie.ernte_zeitpunkt = ernte_zeitpunkt
	kopie.farbe = farbe
	kopie.abstand_cm = abstand_cm
	return kopie
