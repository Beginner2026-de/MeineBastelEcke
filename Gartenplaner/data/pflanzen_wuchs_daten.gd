class_name PflanzenWuchsDaten
extends RefCounted
## Wuchs- und Wurzeldaten der Standard-Pflanzen (Richtwerte für eine ausgewachsene Pflanze
## im Hausgarten, aus gängigen Anbauempfehlungen zusammengestellt).
##
##   hoehe:         Wuchshöhe in cm (bei Rankpflanzen mit Rankhilfe)
##   breite:        Durchmesser des Blattwerks in cm
##   wurzel_breite: Durchmesser des Hauptwurzelbereichs in cm (dort liegen die meisten Wurzeln;
##                  feine Einzelwurzeln reichen oft weiter)
##   wurzel_tiefe:  Tiefe der Hauptwurzeln in cm
##   keimrate:      Anteil, der keimt bzw. anwächst (Knollen, Zehen, Ableger: Anwachsrate)
##
## Daraus ergibt sich der Pflanzabstand (siehe PflanzeEintrag.mindestabstand_cm).
## Reihenkulturen wie Möhre oder Zwiebel stehen in der Reihe enger und zwischen den Reihen
## weiter; hier gilt ein runder Platz pro Pflanze, also etwa der Mittelwert aus beidem.

## id -> [hoehe, breite, wurzel_breite, wurzel_tiefe, keimrate]
const DATEN: Dictionary = {
	# Fruchtgemüse
	"tomate": [180.0, 60.0, 50.0, 100.0, 0.85],
	"paprika": [70.0, 45.0, 40.0, 50.0, 0.70],
	"aubergine": [80.0, 55.0, 45.0, 60.0, 0.65],
	"gurke": [200.0, 60.0, 50.0, 60.0, 0.85],
	"zucchini": [60.0, 100.0, 80.0, 90.0, 0.85],
	"kuerbis": [50.0, 150.0, 120.0, 90.0, 0.85],
	"mais": [200.0, 40.0, 35.0, 100.0, 0.85],
	# Hülsenfrüchte
	"buschbohne": [45.0, 35.0, 25.0, 60.0, 0.80],
	"stangenbohne": [250.0, 40.0, 30.0, 70.0, 0.80],
	"dicke_bohne": [100.0, 25.0, 18.0, 70.0, 0.85],
	"erbse": [120.0, 15.0, 8.0, 60.0, 0.85],
	# Kohl
	"kohl": [50.0, 60.0, 45.0, 80.0, 0.85],
	"brokkoli": [70.0, 55.0, 40.0, 60.0, 0.85],
	"blumenkohl": [50.0, 60.0, 45.0, 60.0, 0.85],
	"rosenkohl": [90.0, 60.0, 45.0, 80.0, 0.85],
	"gruenkohl": [80.0, 55.0, 40.0, 70.0, 0.85],
	"chinakohl": [40.0, 40.0, 30.0, 40.0, 0.85],
	"kohlrabi": [30.0, 30.0, 22.0, 40.0, 0.85],
	# Blatt- und Salatgemüse
	"salat": [20.0, 30.0, 20.0, 25.0, 0.85],
	"endivie": [25.0, 35.0, 25.0, 30.0, 0.80],
	"feldsalat": [10.0, 10.0, 6.0, 15.0, 0.70],
	"rucola": [30.0, 15.0, 10.0, 20.0, 0.85],
	"spinat": [25.0, 20.0, 12.0, 30.0, 0.75],
	"mangold": [50.0, 35.0, 25.0, 60.0, 0.75],
	# Wurzel- und Knollengemüse
	"karotte": [30.0, 12.0, 8.0, 50.0, 0.65],
	"radieschen": [15.0, 8.0, 5.0, 15.0, 0.90],
	"rettich": [30.0, 20.0, 12.0, 30.0, 0.85],
	"rote_bete": [35.0, 20.0, 12.0, 40.0, 0.75],
	"pastinake": [50.0, 18.0, 12.0, 60.0, 0.55],
	"schwarzwurzel": [60.0, 12.0, 8.0, 80.0, 0.60],
	"sellerie": [50.0, 40.0, 35.0, 30.0, 0.60],
	"kartoffel": [70.0, 45.0, 35.0, 60.0, 0.95],
	"meerrettich": [90.0, 60.0, 50.0, 100.0, 0.90],
	"fenchel": [60.0, 30.0, 25.0, 40.0, 0.70],
	# Zwiebelgewächse
	"zwiebel": [40.0, 12.0, 8.0, 30.0, 0.75],
	"knoblauch": [50.0, 12.0, 8.0, 30.0, 0.90],
	"porree": [60.0, 15.0, 12.0, 40.0, 0.75],
	"schnittlauch": [30.0, 20.0, 15.0, 20.0, 0.70],
	# Mehrjähriges Gemüse und Obst
	"erdbeere": [25.0, 35.0, 25.0, 30.0, 0.60],
	"rhabarber": [120.0, 120.0, 90.0, 120.0, 0.90],
	"spargel": [150.0, 45.0, 40.0, 100.0, 0.70],
	# Kräuter
	"basilikum": [40.0, 30.0, 20.0, 25.0, 0.75],
	"petersilie": [35.0, 25.0, 15.0, 40.0, 0.60],
	"dill": [90.0, 25.0, 15.0, 40.0, 0.70],
	"koriander": [50.0, 18.0, 10.0, 30.0, 0.70],
	"kerbel": [40.0, 18.0, 10.0, 25.0, 0.65],
	"bohnenkraut": [35.0, 25.0, 15.0, 30.0, 0.60],
	"thymian": [30.0, 30.0, 20.0, 30.0, 0.60],
	"oregano": [45.0, 35.0, 25.0, 30.0, 0.60],
	"salbei": [60.0, 50.0, 35.0, 50.0, 0.65],
	"melisse": [70.0, 50.0, 35.0, 40.0, 0.60],
	"minze": [60.0, 50.0, 45.0, 20.0, 0.60],
	"rosmarin": [100.0, 60.0, 45.0, 60.0, 0.40],
	"lavendel": [60.0, 50.0, 35.0, 60.0, 0.50],
	"liebstoeckel": [180.0, 70.0, 55.0, 60.0, 0.60],
	# Blumen und Begleitpflanzen
	"ringelblume": [50.0, 30.0, 20.0, 30.0, 0.80],
	"tagetes": [40.0, 30.0, 20.0, 25.0, 0.80],
	"borretsch": [70.0, 45.0, 30.0, 40.0, 0.80],
	"kapuzinerkresse": [30.0, 50.0, 30.0, 30.0, 0.80],
	"sonnenblume": [250.0, 50.0, 40.0, 120.0, 0.85],
}


static func hat_daten(pflanze_id: String) -> bool:
	return DATEN.has(pflanze_id)


## Überträgt die Werte auf den Eintrag. Gibt false zurück, wenn es für die ID keine Daten gibt.
static func wende_an(e: PflanzeEintrag) -> bool:
	if not DATEN.has(e.id):
		return false
	var werte: Array = DATEN[e.id]
	e.wuchs_hoehe_cm = float(werte[0])
	e.wuchs_breite_cm = float(werte[1])
	e.wurzel_breite_cm = float(werte[2])
	e.wurzel_tiefe_cm = float(werte[3])
	e.keimrate = float(werte[4])
	return true


## Für eigene Pflanzen ohne Daten: Werte so schätzen, dass der bisherige Pflanzabstand gleich bleibt.
static func schaetze_aus_abstand(e: PflanzeEintrag, abstand_cm: float) -> void:
	var abstand: float = maxf(abstand_cm, 5.0)
	e.wuchs_breite_cm = roundf(abstand / (1.0 - PflanzeEintrag.BLATT_UEBERLAPPUNG))
	e.wurzel_breite_cm = roundf(abstand * 0.75)
	e.wurzel_tiefe_cm = clampf(roundf(abstand * 0.8), 15.0, 100.0)
	e.wuchs_hoehe_cm = clampf(roundf(abstand * 1.2), 15.0, 200.0)
