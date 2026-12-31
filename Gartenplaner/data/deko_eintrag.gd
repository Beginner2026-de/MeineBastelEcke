class_name DekoEintrag
extends Resource
## Ein Deko-Objekt aus dem Katalog der Datenbank (Stuhl, Grill, Sandkasten, Insektenhotel, ...).
##
## Im Gartenplan steht davon eine Kopie der wichtigsten Werte (Größe, Farbe, Zeichenstil),
## damit gespeicherte Gärten auch dann noch richtig aussehen, wenn der Eintrag geändert wird.

enum Kategorie { SITZEN, ESSEN_GRILLEN, SPIELEN, WASSER, SCHATTEN, TIERHILFEN, NUTZEN, DEKO }

const KATEGORIE_TEXT: Array[String] = [
	"Sitzen & Liegen", "Essen & Grillen", "Spielen", "Wasser", "Schatten", "Tierhilfen", "Nutzen & Arbeit", "Deko & Licht",
]

## Zeichenstile, die DekoZeichner kennt. Eigene Einträge wählen einen davon.
const STILE: Array[String] = [
	"stuhl", "liegestuhl", "bank", "sessel", "sofa", "haengematte",
	"tisch_eckig", "tisch_rund", "bierzeltgarnitur", "grill_kugel", "grill_gas", "feuerschale", "pizzaofen",
	"sandkasten", "rutsche", "schaukel", "trampolin", "spielhaus", "klettergeruest", "wippe", "fussballtor",
	"teich", "pool", "vogeltraenke", "regentonne", "brunnen",
	"sonnenschirm", "pavillon", "pergola",
	"insektenhotel", "nistkasten", "igelhaus", "totholz", "laubhaufen", "steinhaufen", "sandflaeche",
	"kompost", "gewaechshaus", "fruehbeet", "waescheleine", "muelltonnen", "fahrradstaender",
	"kuebel", "laterne", "figur", "rankbogen",
]

const STIL_TEXT: Dictionary = {
	"stuhl": "Stuhl", "liegestuhl": "Liege", "bank": "Bank", "sessel": "Sessel", "sofa": "Lounge-Sofa",
	"haengematte": "Hängematte", "tisch_eckig": "Tisch eckig", "tisch_rund": "Tisch rund",
	"bierzeltgarnitur": "Tisch mit Bänken", "grill_kugel": "Kugelgrill", "grill_gas": "Gasgrill",
	"feuerschale": "Feuerschale", "pizzaofen": "Pizzaofen", "sandkasten": "Sandkasten", "rutsche": "Rutsche",
	"schaukel": "Schaukel", "trampolin": "Trampolin", "spielhaus": "Spielhaus", "klettergeruest": "Klettergerüst",
	"wippe": "Wippe", "fussballtor": "Fußballtor", "teich": "Teich", "pool": "Pool", "vogeltraenke": "Vogeltränke",
	"regentonne": "Regentonne", "brunnen": "Brunnen", "sonnenschirm": "Sonnenschirm", "pavillon": "Pavillon",
	"pergola": "Pergola", "insektenhotel": "Insektenhotel", "nistkasten": "Nistkasten", "igelhaus": "Igelhaus",
	"totholz": "Totholzhecke", "laubhaufen": "Laubhaufen", "steinhaufen": "Steinhaufen", "sandflaeche": "Sandfläche", "kompost": "Kompost",
	"gewaechshaus": "Gewächshaus", "fruehbeet": "Frühbeet", "waescheleine": "Wäschespinne",
	"muelltonnen": "Mülltonnen", "fahrradstaender": "Fahrradständer", "kuebel": "Pflanzkübel",
	"laterne": "Laterne", "figur": "Figur", "rankbogen": "Rankbogen",
}

@export var id: String = ""
@export var deko_name: String = ""
@export var kategorie: Kategorie = Kategorie.DEKO
## Einer der STILE: so wird das Objekt von oben gezeichnet.
@export var stil: String = "kuebel"
@export var farbe: Color = Color("#9b6f47")
## Standardgröße in der Draufsicht (beim Klicken ohne Ziehen).
@export var breite_cm: float = 60.0
@export var tiefe_cm: float = 60.0
## Nur zur Information (z. B. ob es Schatten wirft).
@export var hoehe_cm: float = 80.0
@export_multiline var beschreibung: String = ""
## Wie bei Pflanzen, z. B. ["igel"] beim Igelhaus.
@export var merkmale: Array[String] = []


## Punktfarbe der Kategorie in den Filter-Chips (wie die Art-Farben der Pflanzen).
const KATEGORIE_FARBE: Array[Color] = [
	Color("#c98a4b"), Color("#e0604a"), Color("#e8b43a"), Color("#4f9fd8"),
	Color("#7fa35a"), Color("#a7825a"), Color("#8c8f99"), Color("#c070e0"),
]


static func kategorie_farbe(k: int) -> Color:
	return KATEGORIE_FARBE[clampi(k, 0, KATEGORIE_FARBE.size() - 1)]


static func kategorie_text(k: int) -> String:
	return KATEGORIE_TEXT[clampi(k, 0, KATEGORIE_TEXT.size() - 1)]


static func stil_text(s: String) -> String:
	return String(STIL_TEXT.get(s, s))


func masse_text() -> String:
	return "%d × %d cm, %d cm hoch" % [int(roundf(breite_cm)), int(roundf(tiefe_cm)), int(roundf(hoehe_cm))]


func duplizieren_mit_id(neue_id: String) -> DekoEintrag:
	var kopie: DekoEintrag = duplicate(true) as DekoEintrag
	kopie.id = neue_id
	return kopie
