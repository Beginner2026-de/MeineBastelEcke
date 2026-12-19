class_name PflanzeEintrag
extends Resource
## Eine Pflanze der Datenbank mit allen Eigenschaften.
##
## Beziehungen zu anderen Pflanzen (gut / neutral / schlecht) stehen NICHT hier,
## sondern einmalig in PflanzenDatenbank.beziehungen.

enum Licht { VOLLSONNE, SONNIG, HALBSCHATTEN, SCHATTEN }
enum Wasser { GERING, MITTEL, HOCH }
enum Naehrstoff { SCHWACH, MITTEL, STARK }

const LICHT_TEXT: Array[String] = ["Vollsonnig", "Sonnig", "Halbschatten", "Schatten"]
const WASSER_TEXT: Array[String] = ["Gering", "Mittel", "Hoch"]
const NAEHRSTOFF_TEXT: Array[String] = ["Schwachzehrer", "Mittelzehrer", "Starkzehrer"]
const MONAT_KURZ: Array[String] = ["Jan", "Feb", "Mär", "Apr", "Mai", "Jun", "Jul", "Aug", "Sep", "Okt", "Nov", "Dez"]

## Felder aus der alten Datenbank (Version 1, freie Texte). Sie werden beim Laden nur
## aufgefangen, damit PflanzenMigration sie einmalig umwandeln kann.
const ALTE_FELDER: Array[String] = [
	"sonne", "wasser", "temperatur",
	"vorzucht_zeitpunkt", "aussaat_zeitpunkt", "ernte_zeitpunkt",
	"gute_nachbarn", "schlechte_nachbarn",
]

@export var id: String = ""
@export var pflanzen_name: String = ""
@export var familie: String = ""
@export_multiline var beschreibung: String = ""
@export var bild_pfad: String = ""
@export var farbe: Color = Color("#58b970")
@export var abstand_cm: float = 30.0

@export_group("Standort")
@export var licht: Licht = Licht.SONNIG
@export var wasserbedarf: Wasser = Wasser.MITTEL
@export var naehrstoffbedarf: Naehrstoff = Naehrstoff.MITTEL
@export var temperatur_min: int = 15
@export var temperatur_max: int = 25
@export var frostempfindlich: bool = false

@export_group("Zeiten")
## Monate 1–12
@export var vorzucht_monate: Array[int] = []
@export var aussaat_monate: Array[int] = []
@export var ernte_monate: Array[int] = []

## Nur für die Migration, wird nicht gespeichert.
var alte_felder: Dictionary = {}


func _set(eigenschaft: StringName, wert: Variant) -> bool:
	if String(eigenschaft) in ALTE_FELDER:
		alte_felder[String(eigenschaft)] = wert
		return true
	return false


# --- Texte für die Anzeige ---

func licht_text() -> String:
	return LICHT_TEXT[licht]


func wasser_text() -> String:
	return WASSER_TEXT[wasserbedarf]


func naehrstoff_text() -> String:
	return NAEHRSTOFF_TEXT[naehrstoffbedarf]


func temperatur_text() -> String:
	var text: String = "%d–%d °C" % [temperatur_min, temperatur_max]
	return text + (", frostempfindlich" if frostempfindlich else ", verträgt leichten Frost")


## [3, 4, 5, 9] -> "Mär – Mai, Sep"
static func monate_text(monate: Array[int]) -> String:
	if monate.is_empty():
		return "–"
	if monate.size() == 12:
		return "Ganzjährig"
	var sortiert: Array[int] = monate.duplicate()
	sortiert.sort()
	var teile: PackedStringArray = PackedStringArray()
	var start: int = sortiert[0]
	var vorher: int = start
	for i: int in range(1, sortiert.size() + 1):
		var m: int = sortiert[i] if i < sortiert.size() else -1
		if m == vorher + 1:
			vorher = m
			continue
		teile.append(_monat(start) if start == vorher else "%s – %s" % [_monat(start), _monat(vorher)])
		start = m
		vorher = m
	return ", ".join(teile)


static func _monat(nummer: int) -> String:
	return MONAT_KURZ[clampi(nummer, 1, 12) - 1]


## Kopie mit neuer ID. Beziehungen kopiert die Datenbank (siehe PflanzenDatenbank.kopiere_beziehungen).
func duplizieren_mit_id(neue_id: String) -> PflanzeEintrag:
	var kopie: PflanzeEintrag = duplicate(true) as PflanzeEintrag
	kopie.id = neue_id
	return kopie
