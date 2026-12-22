class_name PflanzeEintrag
extends Resource
## Eine Pflanze der Datenbank mit allen Eigenschaften.
##
## Beziehungen zu anderen Pflanzen (gut / neutral / schlecht) stehen NICHT hier,
## sondern einmalig in PflanzenDatenbank.beziehungen.

## winterhaerte_c nicht eingetragen
const WINTERHAERTE_UNBEKANNT: int = 99
enum Licht { VOLLSONNE, SONNIG, HALBSCHATTEN, SCHATTEN }
enum Wasser { GERING, MITTEL, HOCH }
enum Naehrstoff { SCHWACH, MITTEL, STARK }
## Invasivität in Mitteleuropa (eigene Kategorie, siehe PflanzenInvasiv). UNBEKANNT = nicht bewertet.
enum Invasiv { UNBEKANNT, NEIN, POTENZIELL, JA }

const LICHT_TEXT: Array[String] = ["Vollsonnig", "Sonnig", "Halbschatten", "Schatten"]
const WASSER_TEXT: Array[String] = ["Gering", "Mittel", "Hoch"]
const NAEHRSTOFF_TEXT: Array[String] = ["Schwachzehrer", "Mittelzehrer", "Starkzehrer"]
const INVASIV_TEXT: Array[String] = ["Nicht bewertet", "Nicht invasiv", "Potenziell invasiv", "Invasiv"]
const MONAT_KURZ: Array[String] = ["Jan", "Feb", "Mär", "Apr", "Mai", "Jun", "Jul", "Aug", "Sep", "Okt", "Nov", "Dez"]

## Wie weit sich die Blattkreise zweier ausgewachsener Pflanzen überlappen dürfen (10 %).
const BLATT_UEBERLAPPUNG: float = 0.10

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
## Link zu mehr Infos, z. B. der Wikipedia-Artikel (Standardpflanzen: PflanzenWiki).
@export var wiki_link: String = ""
## Gemüse, Kräuter, Blumen, Sträucher oder Bäume (Reiter im Filter).
@export var art: PflanzenMerkmale.Art = PflanzenMerkmale.Art.GEMUESE
## Merkmal-IDs aus PflanzenMerkmale, z. B. ["bienenweide", "heimisch"].
@export var merkmale: Array[String] = []

@export_group("Wuchs")
## Höhe der ausgewachsenen Pflanze.
@export var wuchs_hoehe_cm: float = 50.0
## Durchmesser des Blattwerks, wenn die Pflanze ausgewachsen ist (Blattkreis im Beet).
@export var wuchs_breite_cm: float = 33.0
## Durchmesser des Hauptwurzelbereichs, in dem die meisten Wurzeln liegen (Wurzelkreis im Beet).
@export var wurzel_breite_cm: float = 25.0
## Wie tief die Hauptwurzeln reichen (nur zur Information, z. B. für die Höhe eines Hochbeets).
@export var wurzel_tiefe_cm: float = 30.0
## Anteil der Samen, der keimt (bei Steckzwiebeln, Knollen und Ablegern: der anwächst), 0.05–1.0.
@export_range(0.05, 1.0, 0.05) var keimrate: float = 0.75

@export_group("Standort")
@export var licht: Licht = Licht.SONNIG
@export var wasserbedarf: Wasser = Wasser.MITTEL
@export var naehrstoffbedarf: Naehrstoff = Naehrstoff.MITTEL
@export var temperatur_min: int = 15
@export var temperatur_max: int = 25
@export var frostempfindlich: bool = false
## Bleibt mehrere Jahre am selben Platz (z. B. Erdbeere, Rhabarber, Schnittlauch)
@export var mehrjaehrig: bool = false
## Tiefste Wintertemperatur, die die Pflanze im Freien übersteht (°C). WINTERHAERTE_UNBEKANNT = aus den
## übrigen Angaben schätzen (siehe winterhaerte()). Gilt für alles, was im Beet überwintert.
@export_range(-50, 99) var winterhaerte_c: int = WINTERHAERTE_UNBEKANNT
## Breitet sich die Art in Mitteleuropa in der freien Natur aus? (Standardwerte: PflanzenInvasiv)
@export var invasiv: Invasiv = Invasiv.UNBEKANNT
## Kurze Begründung bzw. Hinweis zur Einstufung (leer bei "nicht invasiv")
@export_multiline var invasiv_grund: String = ""

@export_group("Zeiten")
## Monate 1–12. Aussaat = Direktsaat oder Auspflanzen ins Beet.
@export var vorzucht_monate: Array[int] = []
@export var aussaat_monate: Array[int] = []
@export var ernte_monate: Array[int] = []
## Monate, in denen die Pflanze blüht (wichtig für Bienen und Falter).
@export var bluete_monate: Array[int] = []

## Nur für die Migration, wird nicht gespeichert.
var alte_felder: Dictionary = {}
## Pflanzabstand aus Datenbank-Version 3 und älter (-1 = nicht vorhanden). Nur für die Migration.
var alter_abstand_cm: float = -1.0


func _set(eigenschaft: StringName, wert: Variant) -> bool:
	if String(eigenschaft) in ALTE_FELDER:
		alte_felder[String(eigenschaft)] = wert
		return true
	if String(eigenschaft) == "abstand_cm":
		alter_abstand_cm = float(wert)
		return true
	return false


# --- Abstände ---

## Mindestabstand Mitte zu Mitte zwischen zwei Pflanzen:
## Die Hauptwurzelbereiche dürfen sich nicht berühren, die Blattkreise höchstens um 10 % überlappen.
## Ausnahme Unterpflanzung: Stauden, Blumen und Kräuter dürfen unter die Krone eines Baums oder
## Strauchs, aber nicht auf die Baumscheibe und nicht in die innere Hälfte der Krone.
static func mindestabstand_cm(a: PflanzeEintrag, b: PflanzeEintrag) -> float:
	if a.ist_gehoelz() != b.ist_gehoelz():
		var gehoelz: PflanzeEintrag = a if a.ist_gehoelz() else b
		var klein: PflanzeEintrag = b if a.ist_gehoelz() else a
		return maxf(gehoelz.platz_radius_cm() + klein.wurzel_breite_cm * 0.5,
			gehoelz.wuchs_breite_cm * 0.25 + klein.wuchs_breite_cm * 0.5 * (1.0 - BLATT_UEBERLAPPUNG))
	var wurzeln: float = (a.wurzel_breite_cm + b.wurzel_breite_cm) * 0.5
	var blaetter: float = (a.wuchs_breite_cm + b.wuchs_breite_cm) * 0.5 * (1.0 - BLATT_UEBERLAPPUNG)
	return maxf(wurzeln, blaetter)


## Radius um die Mitte, der frei von Wegen, Möbeln usw. bleiben und auf der Fläche liegen muss:
## bei Bäumen und Sträuchern die Baumscheibe (Stamm und Wurzelansatz, die Krone darf überall
## hinüberragen), sonst der Hauptwurzelbereich.
func platz_radius_cm() -> float:
	if ist_gehoelz():
		return clampf(wuchs_breite_cm * 0.15, 30.0, 150.0)
	return wurzel_breite_cm * 0.5


## Pflanzabstand zur gleichen Sorte (wie auf der Samentüte, Mitte zu Mitte).
func pflanzabstand_cm() -> float:
	return mindestabstand_cm(self, self)


func wuchs_text() -> String:
	return "%s hoch, %s breit" % [laenge_text(wuchs_hoehe_cm), laenge_text(wuchs_breite_cm)]


func wurzel_text() -> String:
	return "%s breit, %s tief" % [laenge_text(wurzel_breite_cm), laenge_text(wurzel_tiefe_cm)]


## 45 -> "45 cm", 450 -> "4,5 m", 1200 -> "12 m"
static func laenge_text(cm: float) -> String:
	if cm < 200.0:
		return "%d cm" % int(roundf(cm))
	var meter: String = String.num(cm / 100.0, 1).replace(".", ",")
	return meter.trim_suffix(",0") + " m"


func keimrate_text() -> String:
	return "%d %%" % int(roundf(keimrate * 100.0))


# --- Art & Merkmale ---

func hat_merkmal(merkmal_id: String) -> bool:
	return PflanzenMerkmale.hat(merkmale, merkmal_id)


func art_text() -> String:
	return PflanzenMerkmale.art_text(art)


func ist_gehoelz() -> bool:
	return PflanzenMerkmale.ist_gehoelz(art)


## "Aussaat" passt nicht zu Bäumen und Stauden aus der Gärtnerei: dort heißt es "Pflanzen".
func aussaat_wort() -> String:
	return "Pflanzen" if ist_gehoelz() or keimrate >= 1.0 else "Aussaat"


# --- Texte für die Anzeige ---

func licht_text() -> String:
	return LICHT_TEXT[licht]


func wasser_text() -> String:
	return WASSER_TEXT[wasserbedarf]


func naehrstoff_text() -> String:
	return NAEHRSTOFF_TEXT[naehrstoffbedarf]


func temperatur_text() -> String:
	var text: String = "%d–%d °C" % [temperatur_min, temperatur_max]
	text += ", frostempfindlich" if frostempfindlich else ", verträgt leichten Frost"
	if ueberwintert():
		text += ", winterhart bis %d °C" % winterhaerte()
	return text


## Bleibt über den Winter im Beet (mehrjährig oder zweijährig mit eingetragener Winterhärte).
func ueberwintert() -> bool:
	return mehrjaehrig or winterhaerte_c != WINTERHAERTE_UNBEKANNT


## Tiefste verträgliche Wintertemperatur; ohne Eintrag geschätzt: frostempfindlich +5 °C,
## Gehölze mit negativer Mindesttemperatur diese, sonst −20 °C (mehrjährig) bzw. −5 °C (einjährig).
func winterhaerte() -> int:
	if winterhaerte_c != WINTERHAERTE_UNBEKANNT:
		return winterhaerte_c
	if frostempfindlich:
		return 5
	if mehrjaehrig and temperatur_min < 0:
		return temperatur_min
	return -20 if mehrjaehrig else -5


func lebensdauer_text() -> String:
	return "Mehrjährig" if mehrjaehrig else "Einjährig"


## [3, 4, 5, 9] -> "Mär – Mai, Sep"   ·   [1, 2, 3, 10, 11, 12] -> "Okt – Mär"
static func monate_text(monate: Array[int]) -> String:
	if monate.is_empty():
		return "–"
	if monate.size() >= 12:
		return "Ganzjährig"
	var sortiert: Array[int] = monate.duplicate()
	sortiert.sort()
	# Zusammenhängende Bereiche [von, bis] bilden
	var bereiche: Array[Vector2i] = []
	for m: int in sortiert:
		if not bereiche.is_empty() and bereiche[-1].y == m - 1:
			bereiche[-1].y = m
		else:
			bereiche.append(Vector2i(m, m))
	# Bereich über den Jahreswechsel: "Okt – Dez" + "Jan – Mär" -> "Okt – Mär"
	if bereiche.size() > 1 and bereiche[0].x == 1 and bereiche[-1].y == 12:
		bereiche[-1].y = bereiche[0].y
		bereiche.remove_at(0)
	var teile: PackedStringArray = PackedStringArray()
	for b: Vector2i in bereiche:
		teile.append(_monat(b.x) if b.x == b.y else "%s – %s" % [_monat(b.x), _monat(b.y)])
	return ", ".join(teile)


static func _monat(nummer: int) -> String:
	return MONAT_KURZ[clampi(nummer, 1, 12) - 1]


## Kopie mit neuer ID. Beziehungen kopiert die Datenbank (siehe PflanzenDatenbank.kopiere_beziehungen).
func duplizieren_mit_id(neue_id: String) -> PflanzeEintrag:
	var kopie: PflanzeEintrag = duplicate(true) as PflanzeEintrag
	kopie.id = neue_id
	return kopie
